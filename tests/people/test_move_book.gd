extends TestCase


func when_a_key_leaves_a_control_unnamed_then_it_passes_through_on_its_way() -> void:
	var lifting := MoveBook.controls_at("sword_thrust", 0.32)   # a key that names only the front foot
	var before := MoveBook.controls_at("sword_thrust", 0.26)
	var after := MoveBook.controls_at("sword_thrust", 0.4)
	expect((lifting.foot_l as Vector3).y > 0.03, "the foot is off the ground")
	expect((lifting.grip as Vector3).z > (before.grip as Vector3).z and (lifting.grip as Vector3).z < (after.grip as Vector3).z, "the hand is on its way")


func when_a_stance_is_built_on_another_then_it_keeps_what_it_does_not_change() -> void:
	var parry := MoveBook.stance("sword_parry")
	var guard := MoveBook.stance("sword")
	expect_eq(parry.foot_l, guard.foot_l)
	expect_ne(parry.grip, guard.grip)
	for control: String in PoseRig.DEFAULTS:
		expect(parry.has(control), control)


func when_a_move_ends_then_it_is_in_the_stance_it_says_it_ends_in() -> void:
	for move: String in MoveBook.names():
		var m: Dictionary = MoveBook.MOVES[move]
		if m.get("loop", false):
			continue   # a loop meets its own start instead (below)
		var want := MoveBook.stance(m.get("ends", m.stance))
		var last := MoveBook.controls_at(move, MoveBook.length(move))
		for control: String in ["hips", "grip", "point", "hand_l", "foot_l", "foot_r", "chest_turn"]:
			expect((last[control] as Vector3).distance_to(want[control]) < 0.01, "%s: %s" % [move, control])


func when_a_move_loops_then_its_end_meets_its_start() -> void:
	for move: String in MoveBook.names():
		if not MoveBook.MOVES[move].get("loop", false):
			continue
		var first := MoveBook.controls_at(move, 0.0)
		var last := MoveBook.controls_at(move, MoveBook.length(move))
		for control: String in ["hips", "grip", "hand_l", "foot_l", "foot_r"]:
			expect((last[control] as Vector3).distance_to(first[control]) < 0.005, "%s: %s" % [move, control])


func when_a_blow_lands_then_its_strike_falls_inside_the_move() -> void:
	for move: String in MoveBook.names():
		var m: Dictionary = MoveBook.MOVES[move]
		if m.has("strike"):
			expect(float(m.strike[0]) > 0.0 and float(m.strike[1]) > float(m.strike[0]) and float(m.strike[1]) < float(m.length), move)


func when_a_key_eases_in_then_the_body_gathers_speed_into_it() -> void:
	expect(MoveBook.eased(0.5, "in") < 0.5)
	expect(MoveBook.eased(0.5, "out") > 0.5)
	expect_near(MoveBook.eased(0.5, "inout"), 0.5, 0.001)
	expect_near(MoveBook.eased(1.0, "in"), 1.0, 0.001)


func when_a_cut_can_land_then_its_true_edge_leads_the_blade() -> void:
	for move: String in MoveBook.names():
		expect(MoveBook.edge_off(move) <= MoveBook.EDGE_OFF_MOST, "%s: the edge is %.0f degrees off its travel" % [move, MoveBook.edge_off(move)])


func when_a_weapon_is_held_in_both_hands_then_the_left_stays_on_it() -> void:
	var rig := PoseRig.new()
	for move: String in MoveBook.names():
		var frames := int(MoveBook.length(move) * MoveBook.FPS)
		for f in frames + 1:
			var controls := MoveBook.controls_at(move, f / MoveBook.FPS)
			if float(controls.off_hand) != 0.0:
				var miss := rig.off_hand_miss(rig.solve(controls))
				expect(miss < 0.04, "%s frame %d: %.0f cm off" % [move, f, miss * 100.0])
