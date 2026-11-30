extends TestCase


func when_a_grip_is_asked_for_then_the_fist_closes_on_it() -> void:
	var rig := PoseRig.new()
	var controls := MoveBook.controls_at("sword_guard", 0.0)
	var hand := rig.solve(controls)[rig.bone("hand_r")]
	expect((hand * PoseRig.SEAT_AT).distance_to(controls.grip) < 0.005, str(hand * PoseRig.SEAT_AT))


func when_the_wrist_can_take_it_then_the_blade_points_where_asked() -> void:
	var rig := PoseRig.new()
	var controls := MoveBook.full_keys("sword_cut_high")[4]   # following through: well inside what the wrist does
	var hand := rig.solve(controls)[rig.bone("hand_r")]
	var blade := hand.basis * PoseRig.SEAT.y
	expect(rad_to_deg(blade.angle_to(controls.point)) < 1.0, str(blade))


func when_a_pose_asks_more_than_a_wrist_bends_then_the_hand_gives() -> void:
	var rig := PoseRig.new()
	var straight_out := {"grip": Vector3(-0.25, 1.4, 0.6), "point": Vector3(0, 0, 1), "edge": Vector3(0, -1, 0)}
	expect(_within(rig.wrist_strain(rig.solve(straight_out), "r")), str(rig.wrist_strain(rig.solve(straight_out), "r")))


func when_any_forged_move_is_played_then_no_wrist_goes_past_its_limits() -> void:
	var rig := PoseRig.new()
	for move: String in MoveBook.names():
		var frames := int(MoveBook.length(move) * MoveBook.FPS)
		for f in frames + 1:
			var pose := rig.solve(MoveBook.controls_at(move, f / MoveBook.FPS))
			for side: String in ["l", "r"]:
				var strain := rig.wrist_strain(pose, side)
				expect(_within(strain), "%s frame %d %s wrist %s" % [move, f, side, str(strain)])
				expect(strain.roll <= PoseRig.WRIST_ROLL_MOST, "%s frame %d %s wrist rolls %.0f" % [move, f, side, strain.roll])


func when_a_foot_is_planted_then_its_ankle_stands_over_that_spot() -> void:
	var rig := PoseRig.new()
	var pose := rig.solve({"hips": Vector3(0, -0.1, 0), "foot_l": Vector3(0.2, 0, 0.3)})
	var ankle := pose[rig.bone("foot_l")].origin
	expect_near(ankle.x, 0.2, 0.005)
	expect_near(ankle.z, 0.3 + rig.rest[rig.bone("foot_l")].origin.z, 0.005)
	expect_near(ankle.y, rig.rest[rig.bone("foot_l")].origin.y, 0.005)


func when_a_limb_is_solved_then_its_bones_keep_their_length() -> void:
	var rig := PoseRig.new()
	var pose := rig.solve(MoveBook.controls_at("sword_cut_high", 0.56))
	for pair: Array in [["upperarm_r", "lowerarm_r"], ["lowerarm_r", "hand_r"], ["thigh_l", "calf_l"], ["calf_l", "foot_l"]]:
		var a := rig.bone(pair[0])
		var b := rig.bone(pair[1])
		expect_near(pose[a].origin.distance_to(pose[b].origin), rig.rest[a].origin.distance_to(rig.rest[b].origin), 0.003, pair[0])


func when_nothing_is_asked_of_the_spine_then_it_stands_as_at_rest() -> void:
	var rig := PoseRig.new()
	var pose := rig.solve({})
	for bone_name: String in ["pelvis", "spine_02", "Head"]:
		var i := rig.bone(bone_name)
		expect(pose[i].is_equal_approx(rig.rest[i]), bone_name)


func when_the_blade_may_roll_then_the_edge_settles_where_the_wrist_is_easier() -> void:
	var rig := PoseRig.new()
	var landing := MoveBook.MOVES.sword_cut_high["keys"][3] as Dictionary
	var asked: Dictionary = PoseRig.DEFAULTS.merged(MoveBook.STANCES.sword, true).merged(landing, true)
	var strict := asked.merged({"edge_free": 0.0}, true)
	var eased := asked.merged({"edge": rig.eased_edge(asked), "edge_free": 0.0}, true)
	var before := rig.wrist_strain(rig.solve(strict), "r")
	var after := rig.wrist_strain(rig.solve(eased), "r")
	expect(absf(after.to_palm) < absf(before.to_palm), "%s then %s" % [str(before), str(after)])


func _within(strain: Dictionary) -> bool:
	var most := PoseRig.WRIST_MOST
	return strain.to_thumb <= most.thumb + 0.5 and strain.to_thumb >= -most.little - 0.5 and strain.to_palm <= most.palm + 0.5 and strain.to_palm >= -most.back - 0.5
