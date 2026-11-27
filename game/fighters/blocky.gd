class_name Blocky
extends RefCounted
## The block art style: every body segment is a solid box hung on the skeleton's bone, sized from
## the skeleton itself, so all the animations (motion-captured and hand-authored), ragdolls,
## armour and hit zones keep working. No skin to deform: nothing can twist or look broken.
##
## A look is a palette: {"skin", "shirt", "sleeve", "pants", "boots", "hair", "belt"} colours,
## and two flags: "helmet" (no hair; headgear goes on instead) and "no_eyes" (no default eyes).

const LOOKS := {
	"levy": {"skin": Color(0.78, 0.6, 0.47), "shirt": Color(0.55, 0.47, 0.34), "sleeve": Color(0.5, 0.43, 0.31),
		"pants": Color(0.3, 0.24, 0.18), "boots": Color(0.2, 0.15, 0.11), "hair": Color(0.3, 0.2, 0.12), "belt": Color(0.22, 0.16, 0.1)},
	"marauder": {"skin": Color(0.72, 0.55, 0.42), "shirt": Color(0.42, 0.13, 0.1), "sleeve": Color(0.36, 0.11, 0.09),
		"pants": Color(0.18, 0.17, 0.17), "boots": Color(0.14, 0.11, 0.09), "hair": Color(0.12, 0.1, 0.09), "belt": Color(0.3, 0.22, 0.14)},
	"halberdier": {"skin": Color(0.8, 0.63, 0.5), "shirt": Color(0.3, 0.36, 0.26), "sleeve": Color(0.27, 0.32, 0.23),
		"pants": Color(0.26, 0.26, 0.27), "boots": Color(0.16, 0.12, 0.09), "hair": Color(0.42, 0.3, 0.18), "belt": Color(0.24, 0.17, 0.11)},
	"knight": {"skin": Color(0.76, 0.6, 0.48), "shirt": Color(0.14, 0.13, 0.13), "sleeve": Color(0.17, 0.16, 0.16),
		"pants": Color(0.17, 0.16, 0.16), "boots": Color(0.1, 0.09, 0.09), "hair": Color(0.15, 0.12, 0.1), "belt": Color(0.36, 0.11, 0.09)},
	"raider": {"skin": Color(0.74, 0.57, 0.45), "shirt": Color(0.24, 0.3, 0.38), "sleeve": Color(0.21, 0.26, 0.33),
		"pants": Color(0.22, 0.2, 0.18), "boots": Color(0.15, 0.11, 0.08), "hair": Color(0.55, 0.42, 0.25), "belt": Color(0.25, 0.18, 0.11)},
	"thrall": {"skin": Color(0.66, 0.58, 0.52), "shirt": Color(0.4, 0.38, 0.34), "sleeve": Color(0.66, 0.58, 0.52),
		"pants": Color(0.32, 0.3, 0.27), "boots": Color(0.66, 0.58, 0.52), "hair": Color(0.2, 0.18, 0.16), "belt": Color(0.2, 0.15, 0.1)},
	"player": {"skin": Color(0.8, 0.62, 0.48), "shirt": Color(0.24, 0.3, 0.2), "sleeve": Color(0.22, 0.28, 0.18),
		"pants": Color(0.25, 0.22, 0.18), "boots": Color(0.16, 0.12, 0.09), "hair": Color(0.3, 0.2, 0.12), "belt": Color(0.26, 0.18, 0.11),
		"glove": Color(0.32, 0.22, 0.14)},
}

# [bone, bone it reaches toward, width, depth, colour key]; widths and depths in metres
const SEGMENTS := [
	["spine_01", "spine_03", 0.34, 0.22, "shirt"],
	["spine_03", "neck_01", 0.4, 0.24, "shirt"],
	["neck_01", "Head", 0.12, 0.12, "skin"],
	["upperarm_l", "lowerarm_l", 0.13, 0.13, "shirt"],
	["upperarm_r", "lowerarm_r", 0.13, 0.13, "shirt"],
	["lowerarm_l", "hand_l", 0.11, 0.11, "sleeve"],
	["lowerarm_r", "hand_r", 0.11, 0.11, "sleeve"],
	["thigh_l", "calf_l", 0.16, 0.16, "pants"],
	["thigh_r", "calf_r", 0.16, 0.16, "pants"],
	["calf_l", "foot_l", 0.13, 0.13, "pants"],
	["calf_r", "foot_r", 0.13, 0.13, "pants"],
]

static var _mats := {}


## Hang a block body on the skeleton. 'only' limits it to segments whose bone names contain one of
## the given strings (the first-person arms use just the arms). Returns the meshes it made.
static func body(skel: Skeleton3D, look: Dictionary, only: Array = []) -> Array[MeshInstance3D]:
	var made: Array[MeshInstance3D] = []
	var front := _front(skel)
	for s in SEGMENTS:
		if not _wanted(String(s[0]), only):
			continue
		var m := _segment(skel, s[0], s[1], s[2], s[3], _mat(look, s[4]), front)
		if m:
			made.append(m)
	# hips and belt
	if _wanted("pelvis", only):
		made.append_array(_block(skel, "pelvis", Vector3(0.36, 0.2, 0.24), _mat(look, "pants"), Vector3(0, 0.02, 0), front))
		made.append_array(_block(skel, "pelvis", Vector3(0.38, 0.06, 0.26), _mat(look, "belt"), Vector3(0, 0.11, 0), front))
	# head: a big cube, hair on top and at the back, two dark eyes
	if _wanted("Head", only):
		made.append_array(_block(skel, "Head", Vector3(0.24, 0.26, 0.24), _mat(look, "skin"), Vector3(0, 0.11, 0), front))
		if not look.get("helmet", false):   # a helmet goes on instead (Armour)
			made.append_array(_block(skel, "Head", Vector3(0.26, 0.06, 0.26), _mat(look, "hair"), Vector3(0, 0.25, -0.01), front))
			made.append_array(_block(skel, "Head", Vector3(0.26, 0.16, 0.06), _mat(look, "hair"), Vector3(0, 0.17, -0.11), front))
		if not look.get("no_eyes", false):   # a Portrait builds its own eyes, to move them
			for side in [-1.0, 1.0]:
				made.append_array(_block(skel, "Head", Vector3(0.04, 0.035, 0.02), _dark(), Vector3(0.055 * side, 0.13, 0.12), front))
	# fists and feet
	for side in ["l", "r"]:
		if _wanted("hand_" + side, only):
			made.append_array(_fist(skel, side, _mat(look, "glove" if look.has("glove") else "skin")))
		if _wanted("foot_" + side, only):
			made.append_array(_block(skel, "foot_" + side, Vector3(0.13, 0.1, 0.26), _mat(look, "boots"), Vector3(0, 0.0, 0.06), front))
	return made


## A box on a bone, placed in body terms (x: the body's right, y: up, z: forward, at rest), for
## armour and other gear in the block style.
static func box_on(skel: Skeleton3D, bone: String, size: Vector3, mat: Material, offset: Vector3) -> Array[MeshInstance3D]:
	return _block(skel, bone, size, mat, offset, _front(skel))


## Hide the skinned meshes an imported character came with (the block body replaces them).
static func hide_skins(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).skin != null:
			(mi as MeshInstance3D).visible = false


static func _wanted(bone: String, only: Array) -> bool:
	if only.is_empty():
		return true
	for o in only:
		if bone.contains(String(o)):
			return true
	return false


## The body's front in skeleton space (heel to toe).
static func _front(skel: Skeleton3D) -> Vector3:
	var foot := skel.find_bone("foot_r")
	var ball := skel.find_bone("ball_r")
	if foot >= 0 and ball >= 0:
		var f := skel.get_bone_global_rest(ball).origin - skel.get_bone_global_rest(foot).origin
		f.y = 0.0
		if f.length() > 0.001:
			return f.normalized()
	return Vector3(0, 0, 1)


static func _segment(skel: Skeleton3D, bone: String, toward: String, w: float, dpt: float, mat: Material, front: Vector3) -> MeshInstance3D:
	var bi := skel.find_bone(bone)
	var ci := skel.find_bone(toward)
	if bi < 0 or ci < 0:
		return null
	var g := skel.get_bone_global_rest(bi)
	var along: Vector3 = g.basis.orthonormalized().inverse() * (skel.get_bone_global_rest(ci).origin - g.origin)
	var length := along.length()
	var box := BoxMesh.new()
	box.size = Vector3(w, length, dpt)
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = mat
	var y := along.normalized()
	var fz: Vector3 = g.basis.orthonormalized().inverse() * front
	var z := (fz - y * fz.dot(y))
	z = z.normalized() if z.length() > 0.01 else y.cross(Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(y.cross(z), y, z), along * 0.5)
	_attach(skel, bone).add_child(mi)
	return mi


## A box on a bone, laid out in body terms: x across, y up, z forward (at rest).
static func _block(skel: Skeleton3D, bone: String, size: Vector3, mat: Material, offset: Vector3, front: Vector3) -> Array[MeshInstance3D]:
	var bi := skel.find_bone(bone)
	if bi < 0:
		return []
	var inv := skel.get_bone_global_rest(bi).basis.orthonormalized().inverse()
	var side := Vector3.UP.cross(front).normalized()   # the body's left
	var body_basis := Basis(-side, Vector3.UP, front)   # x: the body's right
	var box := BoxMesh.new()
	box.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = mat
	mi.transform = Transform3D(inv * body_basis, inv * (body_basis * offset))
	_attach(skel, bone).add_child(mi)
	return [mi]


## A chunky mitten fist round the palm, a wrist between it and the sleeve (seen end-on, a bare
## wrist reads as a hand cut off the arm), and a thumb block on top.
static func _fist(skel: Skeleton3D, side: String, mat: Material) -> Array[MeshInstance3D]:
	var hi := skel.find_bone("hand_" + side)
	var mi_ := skel.find_bone("middle_01_" + side)
	var ii := skel.find_bone("index_01_" + side)
	var pi_ := skel.find_bone("pinky_01_" + side)
	if hi < 0 or mi_ < 0:
		return []
	var g := skel.get_bone_global_rest(hi)
	var inv := g.basis.orthonormalized().inverse()
	var fingers: Vector3 = inv * (skel.get_bone_global_rest(mi_).origin - g.origin)
	var across: Vector3 = inv * (skel.get_bone_global_rest(pi_).origin - skel.get_bone_global_rest(ii).origin) if ii >= 0 and pi_ >= 0 else fingers.cross(Vector3.UP)
	var y := fingers.normalized()
	var x := (across - y * across.dot(y)).normalized()
	var z := x.cross(y)
	var made: Array[MeshInstance3D] = []
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.11, 0.1)
	var fist := MeshInstance3D.new()
	fist.mesh = box
	fist.material_override = mat
	fist.transform = Transform3D(Basis(x, y, z), fingers * 1.05)
	_attach(skel, "hand_" + side).add_child(fist)
	made.append(fist)
	var wb := BoxMesh.new()
	wb.size = Vector3(0.085, fingers.length() * 0.75, 0.085)
	var wrist := MeshInstance3D.new()
	wrist.mesh = wb
	wrist.material_override = mat
	wrist.transform = Transform3D(Basis(x, y, z), fingers * 0.35)
	_attach(skel, "hand_" + side).add_child(wrist)
	made.append(wrist)
	var tb := BoxMesh.new()
	tb.size = Vector3(0.035, 0.06, 0.035)
	var thumb := MeshInstance3D.new()
	thumb.mesh = tb
	thumb.material_override = mat
	thumb.transform = Transform3D(Basis(x, y, z), fingers * 0.75 - x * 0.06)
	_attach(skel, "hand_" + side).add_child(thumb)
	made.append(thumb)
	return made


static func _attach(skel: Skeleton3D, bone: String) -> BoneAttachment3D:
	var name := "Blk_" + bone
	var att := skel.get_node_or_null(name) as BoneAttachment3D
	if att == null:
		att = BoneAttachment3D.new()
		att.name = name
		att.bone_name = bone
		skel.add_child(att)
	return att


static func _mat(look: Dictionary, key: String) -> Material:
	var col: Color = look.get(key, Color(0.5, 0.5, 0.5))
	var id := col.to_html()
	if not _mats.has(id):
		_mats[id] = Sword.crunchy(col, 16, 0.8, 1.0)
	return _mats[id]


static func _dark() -> Material:
	if not _mats.has("dark"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.03, 0.03, 0.03)
		_mats["dark"] = m
	return _mats["dark"]
