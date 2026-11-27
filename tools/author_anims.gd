extends SceneTree
## Bake the hand-authored moves in game/fighters/authored_moves.gd into an AnimationLibrary.
##   Godot_console.exe --headless --path <project> --script res://tools/author_anims.gd
## Each key's rotations are in the character's own axes and are applied on top of the base
## stance, down the hierarchy, so a turned chest carries the arm with it.

const OUT := "res://assets/anims/authored_lib.res"
const FPS := 30.0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var built := CharacterModel.build("Male_Ranger")
	var troot: Node3D = built[0]
	var skel: Skeleton3D = built[1]
	var ap: AnimationPlayer = built[2]
	root.add_child(troot)
	await process_frame
	# the skeleton's space can be turned inside the model: convert character axes into it
	var A: Basis = (troot.global_transform.basis.inverse() * skel.global_transform.basis).orthonormalized()
	var A_q := A.get_rotation_quaternion()
	print("skeleton space relative to character: ", A.get_euler() * 57.2958)
	var lib := AnimationLibrary.new()
	var spins := {}
	var grip0 := Quaternion(Vector3.RIGHT, PI * 0.5)
	for name in AuthoredMoves.MOVES:
		var mv: Dictionary = AuthoredMoves.MOVES[name]
		# base stance: a frozen frame of a baked clip
		ap.play(mv.base[0])
		ap.seek(float(mv.base[1]), true)
		ap.pause()
		await process_frame
		ap.seek(float(mv.base[1]), true)
		var base_local := {}
		var base_pos := {}
		var pelvis := skel.find_bone("pelvis")
		var base_hips := skel.get_bone_pose_position(pelvis)
		var first_child := {}
		for i in skel.get_bone_count():
			base_local[i] = skel.get_bone_pose_rotation(i)
			base_pos[i] = skel.get_bone_pose_position(i)
			var par := skel.get_bone_parent(i)
			if par >= 0 and not first_child.has(par):
				first_child[par] = i
		# the arm chains aim at their natural child (not a finger or a twist bone)
		for pair in [["upperarm_r", "lowerarm_r"], ["lowerarm_r", "hand_r"], ["upperarm_l", "lowerarm_l"], ["lowerarm_l", "hand_l"],
				["thigh_r", "calf_r"], ["calf_r", "foot_r"], ["thigh_l", "calf_l"], ["calf_l", "foot_l"]]:
			first_child[skel.find_bone(pair[0])] = skel.find_bone(pair[1])
		var pelvis_parent_rot := Quaternion.IDENTITY
		var pp := skel.get_bone_parent(pelvis)
		while pp >= 0:
			pelvis_parent_rot = (base_local[pp] as Quaternion) * pelvis_parent_rot
			pp = skel.get_bone_parent(pp)
		# the weapon's fixed angle in the hand for this stance: the spin about its shaft that faces
		# its edge forward (the game applies the same spin, so baker and game agree)
		var bg := {}
		for i in skel.get_bone_count():
			var par2 := skel.get_bone_parent(i)
			bg[i] = ((bg[par2] if par2 >= 0 else Quaternion.IDENTITY) as Quaternion) * (base_local[i] as Quaternion)
		var wq: Quaternion = (bg[skel.find_bone("hand_r")] as Quaternion) * grip0
		var shaft0: Vector3 = wq * Vector3.UP
		var edge0: Vector3 = wq * Vector3.RIGHT
		var fwd0: Vector3 = A.inverse() * Vector3(0, 0, 1)
		var want0 := (fwd0 - shaft0 * fwd0.dot(shaft0)).normalized()
		var s0 := edge0.signed_angle_to(want0, shaft0)
		spins[mv.base[0]] = s0
		var grip_eff := grip0 * Quaternion(Vector3.UP, s0)
		# blade directions per key, to tell which way each cut is travelling (the edge leads)
		var blades: Array = []
		for k2 in mv.keys:
			var hp: Dictionary = (k2.pose as Dictionary).get("hand_r", {})
			blades.append(hp.get("blade", null))
		var keyed := {}   # bones that get tracks: every bone the base clip animates
		var base_anim := ap.get_animation(mv.base[0])
		for tr in base_anim.get_track_count():
			var path := String(base_anim.track_get_path(tr))
			if base_anim.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
				var bi := skel.find_bone(path.get_slice(":", 1))
				if bi >= 0:
					keyed[bi] = true
		var anim := Animation.new()
		anim.length = float(mv.length)
		anim.loop_mode = Animation.LOOP_NONE
		var tracks := {}
		for bi in keyed:
			var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr, "Armature/Skeleton3D:" + skel.get_bone_name(bi))
			anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
			tracks[bi] = tr
		var hips_tr := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(hips_tr, "Armature/Skeleton3D:pelvis")
		anim.track_set_interpolation_type(hips_tr, Animation.INTERPOLATION_CUBIC)
		for ki in mv.keys.size():
			var key: Dictionary = mv.keys[ki]
			var pose: Dictionary = key.pose
			# travel of the blade around this key: from the previous blade direction to the next
			var prev_b = null
			var next_b = null
			for j in range(ki - 1, -1, -1):
				if blades[j] != null:
					prev_b = blades[j]
					break
			for j in range(ki + 1, blades.size()):
				if blades[j] != null:
					next_b = blades[j]
					break
			var travel := Vector3.ZERO
			if blades[ki] != null:
				var here: Vector3 = blades[ki]
				travel = ((next_b as Vector3) if next_b != null else here) - ((prev_b as Vector3) if prev_b != null else here)
			var g := {}
			for i in skel.get_bone_count():
				var parent := skel.get_bone_parent(i)
				var pg: Quaternion = g[parent] if parent >= 0 else Quaternion.IDENTITY
				var gi: Quaternion = pg * (base_local[i] as Quaternion)
				var bname := skel.get_bone_name(i)
				if pose.has(bname):
					var v = pose[bname]
					var rot: Quaternion
					if v is Dictionary and v.has("blade"):
						# turn the wrist so the weapon (at its fixed grip) points this way...
						var blade_now: Vector3 = (gi * grip_eff) * Vector3.UP
						var want_b: Vector3 = (A.inverse() * (v.blade as Vector3)).normalized()
						rot = Quaternion(blade_now.normalized(), want_b)
						# ...and roll the wrist so the edge leads the way the cut is travelling
						var t_dir: Vector3 = A.inverse() * travel
						var want_e := t_dir - want_b * t_dir.dot(want_b)
						if want_e.length() > 0.05:
							var edge_now: Vector3 = ((rot * gi) * grip_eff) * Vector3.RIGHT
							rot = Quaternion(want_b, edge_now.signed_angle_to(want_e.normalized(), want_b)) * rot
					elif v is Dictionary and v.has("aim"):
						# point the bone toward a direction around the body (x left, y up, z forward)
						var cur: Vector3 = gi * (base_pos[first_child[i]] as Vector3)
						var want: Vector3 = A.inverse() * (v.aim as Vector3)
						rot = Quaternion(cur.normalized(), want.normalized())
					else:
						var e: Vector3 = v
						var rot_char := Basis.from_euler(Vector3(deg_to_rad(e.x), deg_to_rad(e.y), deg_to_rad(e.z))).get_rotation_quaternion()
						rot = A_q.inverse() * rot_char * A_q
					gi = (rot * gi).normalized()
				g[i] = gi
				if tracks.has(i):
					var local: Quaternion = (pg.inverse() * gi).normalized()
					anim.rotation_track_insert_key(tracks[i], float(key.t), local)
			var hip_off: Vector3 = key.get("hips", Vector3.ZERO)
			anim.position_track_insert_key(hips_tr, float(key.t), base_hips + pelvis_parent_rot.inverse() * (A.inverse() * hip_off))
		lib.add_animation(name, anim)
		print("authored ", name, " ", anim.length, "s, ", mv.keys.size(), " keys")
	var err := ResourceSaver.save(lib, OUT)
	print("saved ", OUT, " err=", err)
	# the fixed weapon spin per stance clip, for the game (GripRig.spins)
	for extra in ["mx/axe_idle", "mx/idle"]:
		if not spins.has(extra):
			print("note: no move uses stance ", extra)
	var fa := FileAccess.open(GripRig.SPIN_FILE, FileAccess.WRITE)
	fa.store_string(JSON.stringify(spins))
	fa.close()
	print("grip spins ", spins)
	quit()
