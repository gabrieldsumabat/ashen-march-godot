extends SceneTree
## Bakes the moves made from scratch (MoveBook, solved by PoseRig) into an animation library the
## game plays as "fm/<name>", and reports how hard each move is on the wrists.
##
## Run: Godot_console --headless --path <proj> --script res://tools/forge_moves.gd
## Writes assets/anims/forged_lib.res

const OUT := "res://assets/anims/forged_lib.res"
const SKELETON := "Armature/Skeleton3D:"


func _initialize() -> void:
	var rig := PoseRig.new()
	var lib := AnimationLibrary.new()
	for move: String in MoveBook.names():
		lib.add_animation(move, _bake(rig, move))
	var err := ResourceSaver.save(lib, OUT, ResourceSaver.FLAG_COMPRESS)
	print("forged ", lib.get_animation_list().size(), " moves, save ", error_string(err))
	quit()


func _bake(rig: PoseRig, move: String) -> Animation:
	var anim := Animation.new()
	anim.length = MoveBook.length(move)
	anim.step = 1.0 / MoveBook.FPS
	anim.loop_mode = Animation.LOOP_LINEAR if MoveBook.move_of(move).get("loop", false) else Animation.LOOP_NONE
	var turn_track := {}
	for i in rig.names.size():
		if rig.parent[i] >= 0:
			turn_track[i] = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(turn_track[i], SKELETON + rig.names[i])
	var pelvis := rig.bone("pelvis")
	var place := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(place, SKELETON + "pelvis")
	var worst := {"bend_r": 0.0, "roll_r": 0.0, "bend_l": 0.0, "roll_l": 0.0, "miss": 0.0}
	var frames := int(round(anim.length * MoveBook.FPS))
	for f in frames + 1:
		var t := f / MoveBook.FPS
		var global := rig.solve(MoveBook.controls_at(move, t))
		var local := rig.local(global)
		for i: int in turn_track:
			anim.rotation_track_insert_key(turn_track[i], t, local[i].basis.get_rotation_quaternion())
		anim.position_track_insert_key(place, t, local[pelvis].origin)
		if float(MoveBook.controls_at(move, t).off_hand) != 0.0:
			worst.miss = maxf(worst.miss, rig.off_hand_miss(global))
		for side: String in ["r", "l"]:
			var strain := rig.wrist_strain(global, side)
			worst["bend_" + side] = maxf(worst["bend_" + side], strain.bend)
			worst["roll_" + side] = maxf(worst["roll_" + side], strain.roll)
	print("%-16s %.2fs  right wrist bends %2.0f rolls %2.0f   left bends %2.0f rolls %2.0f" % [move, anim.length, worst.bend_r, worst.roll_r, worst.bend_l, worst.roll_l])
	if worst.miss > 0.01:
		print("    the left hand is up to %.0f cm off the weapon" % (worst.miss * 100.0))
	if MoveBook.move_of(move).has("strike"):
		print("    while it can land, the edge is at most %2.0f degrees off the blade's travel" % MoveBook.edge_off(move))
	for key in MoveBook.full_keys(move):
		var solved := rig.solve(key)
		var strain := rig.wrist_strain(solved, "r")
		var blade := solved[rig.bone("hand_r")].basis * PoseRig.SEAT.y
		var off := rad_to_deg(blade.angle_to(PoseRig.weapon_frame(key).basis.y))
		print("    key %.2f  right wrist to thumb %3.0f  to palm %3.0f  rolls %2.0f   blade %2.0f degrees off what was asked" % [float(key.t), strain.to_thumb, strain.to_palm, strain.roll, off])
	return anim
