extends RefCounted
## Gives a still model (no skeleton) a copy of our rig's skeleton fitted to how it stands, and
## skins it to that copy: the arms and legs are turned to point where the model's do (an A-pose,
## feet apart) and every vertex is weighted to its nearest bones. Our clips then reach it through
## PoseCopy, which straightens the fitted pose back to our T-pose.
## The model must already stand where the skeleton will: feet on the ground, facing +Z, man-sized.

const SEGMENTS := [
	["pelvis", "spine_01"], ["spine_01", "spine_02"], ["spine_02", "spine_03"], ["spine_03", "neck_01"],
	["neck_01", "Head"], ["Head", ""],
	["clavicle_l", "upperarm_l"], ["upperarm_l", "lowerarm_l"], ["lowerarm_l", "hand_l"], ["hand_l", "middle_01_l"],
	["clavicle_r", "upperarm_r"], ["upperarm_r", "lowerarm_r"], ["lowerarm_r", "hand_r"], ["hand_r", "middle_01_r"],
	["thigh_l", "calf_l"], ["calf_l", "foot_l"], ["foot_l", "ball_l"], ["ball_l", "ball_leaf_l"],
	["thigh_r", "calf_r"], ["calf_r", "foot_r"], ["foot_r", "ball_r"], ["ball_r", "ball_leaf_r"],
]
const HEAD_LENGTH := 0.22
const NEAREST := 3
const ARM_BAND := Vector2(0.85, 1.15)   # heights where the forearms hang clear of the body
const FEET_BELOW := 0.15


## Builds the skeleton under 'body' (which stands where the model does) and moves the model's
## meshes onto it. Returns the skeleton; the model's own nodes can then be freed.
static func build(model: Node3D, ours: Skeleton3D, body: Node3D) -> Skeleton3D:
	var to_body := body.global_transform.affine_inverse()
	var pts := PackedVector3Array()
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var xf := to_body * mi.global_transform
		for s in mi.mesh.get_surface_count():
			for v in (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				pts.append(xf * v)
	var rests := {}
	for i in ours.get_bone_count():
		rests[i] = ours.get_bone_global_rest(i)
	_centre_in_torso(ours, rests, pts)
	for side in ["l", "r"]:
		var sign := 1.0 if side == "l" else -1.0
		var arm := _centroid(pts, func(p: Vector3) -> bool: return p.x * sign > 0.22 and p.y > ARM_BAND.x and p.y < ARM_BAND.y)
		var shoulder := ours.find_bone("upperarm_" + side)
		if arm != Vector3.INF:
			var from: Vector3 = (rests[shoulder] as Transform3D).origin
			_turn_limb(ours, rests, shoulder, (rests[ours.find_bone("hand_" + side)] as Transform3D).origin - from, arm - from)
		var feet := _centroid(pts, func(p: Vector3) -> bool: return p.x * sign > 0.02 and p.y < FEET_BELOW)
		var hip := ours.find_bone("thigh_" + side)
		if feet != Vector3.INF:
			var top: Vector3 = (rests[hip] as Transform3D).origin
			var foot: Vector3 = ((rests[ours.find_bone("foot_" + side)] as Transform3D).origin + (rests[ours.find_bone("ball_leaf_" + side)] as Transform3D).origin) * 0.5
			_turn_limb(ours, rests, hip, foot - top, feet - top)
	var skel := Skeleton3D.new()
	for i in ours.get_bone_count():
		skel.add_bone(ours.get_bone_name(i))
	for i in ours.get_bone_count():
		var p := ours.get_bone_parent(i)
		skel.set_bone_parent(i, p)
		skel.set_bone_rest(i, (rests[p] as Transform3D).affine_inverse() * rests[i] if p >= 0 else rests[i])
	skel.reset_bone_poses()
	body.add_child(skel)
	var segs := _segments(ours, rests)
	var skin := Skin.new()
	for i in ours.get_bone_count():
		skin.add_bind(i, (rests[i] as Transform3D).affine_inverse())
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var skinned := MeshInstance3D.new()
		skinned.name = mi.name
		skinned.mesh = _skinned_mesh(mi, to_body * mi.global_transform, segs)
		skinned.skin = skin
		skel.add_child(skinned)
		skinned.skeleton = NodePath("..")
	return skel


## Our rig's spine sits a little behind the middle of the model's bounds: move the skeleton so its
## chest is in the middle of the model's chest, front to back and side to side.
static func _centre_in_torso(ours: Skeleton3D, rests: Dictionary, pts: PackedVector3Array) -> void:
	var chest: Vector3 = (rests[ours.find_bone("spine_03")] as Transform3D).origin
	var c := _centroid(pts, func(p: Vector3) -> bool: return absf(p.y - chest.y) < 0.08 and absf(p.x) < 0.16)
	if c == Vector3.INF:
		return
	var shift := Vector3(c.x - chest.x, 0.0, c.z - chest.z)
	for i in rests:
		var t: Transform3D = rests[i]
		rests[i] = Transform3D(t.basis, t.origin + shift)


## Turns a limb about its top joint so the line from 'now' points along 'want'.
static func _turn_limb(ours: Skeleton3D, rests: Dictionary, top: int, now: Vector3, want: Vector3) -> void:
	if now.length() < 0.001 or want.length() < 0.001:
		return
	var q := Quaternion(now.normalized(), want.normalized())
	var pivot: Vector3 = (rests[top] as Transform3D).origin
	for i in _below(ours, top):
		var t: Transform3D = rests[i]
		rests[i] = Transform3D(Basis(q) * t.basis, pivot + q * (t.origin - pivot))


static func _below(skel: Skeleton3D, top: int) -> Array[int]:
	var out: Array[int] = [top]
	for c in skel.get_bone_children(top):
		out.append_array(_below(skel, c))
	return out


static func _centroid(pts: PackedVector3Array, keep: Callable) -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for p in pts:
		if keep.call(p):
			sum += p
			count += 1
	return sum / count if count > 50 else Vector3.INF


static func _segments(ours: Skeleton3D, rests: Dictionary) -> Array:
	var out := []
	var all := SEGMENTS.duplicate()
	for side in ["l", "r"]:
		for finger in ["thumb", "index", "middle", "ring", "pinky"]:
			for j in [["01", "02"], ["02", "03"], ["03", "04_leaf"]]:
				all.append(["%s_%s_%s" % [finger, j[0], side], "%s_%s_%s" % [finger, j[1], side]])
	for s in all:
		var a := ours.find_bone(s[0])
		if a < 0:
			continue
		var from: Vector3 = (rests[a] as Transform3D).origin
		var to: Vector3 = from + Vector3.UP * HEAD_LENGTH
		if s[1] != "":
			var b := ours.find_bone(s[1])
			if b < 0:
				continue
			to = (rests[b] as Transform3D).origin
		out.append([a, from, to])
	return out


## The mesh moved into the skeleton's space, each vertex weighted to its nearest bones (by the
## inverse fourth power of the distance to each bone's segment, so armour stays nearly rigid).
static func _skinned_mesh(mi: MeshInstance3D, xf: Transform3D, segs: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	var turn := xf.basis.orthonormalized()
	for s in mi.mesh.get_surface_count():
		var arrays := mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for k in verts.size():
			verts[k] = xf * verts[k]
		arrays[Mesh.ARRAY_VERTEX] = verts
		if arrays[Mesh.ARRAY_NORMAL] != null:
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for k in normals.size():
				normals[k] = (turn * normals[k]).normalized()
			arrays[Mesh.ARRAY_NORMAL] = normals
		if arrays[Mesh.ARRAY_TANGENT] != null:
			var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			for k in tangents.size() / 4:
				var t := (turn * Vector3(tangents[k * 4], tangents[k * 4 + 1], tangents[k * 4 + 2])).normalized()
				tangents[k * 4] = t.x
				tangents[k * 4 + 1] = t.y
				tangents[k * 4 + 2] = t.z
			arrays[Mesh.ARRAY_TANGENT] = tangents
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(verts.size() * 4)
		weights.resize(verts.size() * 4)
		for k in verts.size():
			_weigh(verts[k], segs, bones, weights, k * 4)
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(s, mi.get_active_material(s))
	return out


static func _weigh(p: Vector3, segs: Array, bones: PackedInt32Array, weights: PackedFloat32Array, at: int) -> void:
	var best_d := [INF, INF, INF]
	var best_b := [0, 0, 0]
	for seg in segs:
		var a: Vector3 = seg[1]
		var ab: Vector3 = seg[2] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
		var d := (a + ab * t).distance_squared_to(p)
		if d < best_d[NEAREST - 1]:
			var slot := NEAREST - 1
			while slot > 0 and d < best_d[slot - 1]:
				best_d[slot] = best_d[slot - 1]
				best_b[slot] = best_b[slot - 1]
				slot -= 1
			best_d[slot] = d
			best_b[slot] = seg[0]
	var total := 0.0
	var w := [0.0, 0.0, 0.0]
	for j in NEAREST:
		w[j] = 1.0 / pow(maxf(best_d[j], 0.0001), 2.0)
		total += w[j]
	for j in NEAREST:
		bones[at + j] = best_b[j]
		weights[at + j] = w[j] / total
	bones[at + 3] = 0
	weights[at + 3] = 0.0
