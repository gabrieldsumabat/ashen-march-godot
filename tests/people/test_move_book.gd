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
		var m: Dictionary = MoveBook.move_of(move)
		if m.get("loop", false):
			continue   # a loop meets its own start instead (below)
		var want := MoveBook.stance(m.get("ends", m.stance))
		var last := MoveBook.controls_at(move, MoveBook.length(move))
		for control: String in ["hips", "grip", "point", "hand_l", "foot_l", "foot_r", "chest_turn"]:
			expect((last[control] as Vector3).distance_to(want[control]) < 0.01, "%s: %s" % [move, control])


func when_a_move_loops_then_its_end_meets_its_start() -> void:
	for move: String in MoveBook.names():
		if not MoveBook.move_of(move).get("loop", false):
			continue
		var first := MoveBook.controls_at(move, 0.0)
		var last := MoveBook.controls_at(move, MoveBook.length(move))
		for control: String in ["hips", "grip", "hand_l", "foot_l", "foot_r"]:
			expect((last[control] as Vector3).distance_to(first[control]) < 0.005, "%s: %s" % [move, control])


func when_a_blow_lands_then_its_strike_falls_inside_the_move() -> void:
	for move: String in MoveBook.names():
		var m: Dictionary = MoveBook.move_of(move)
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
			if float(controls.off_hand) != 0.0 and not str(MoveBook.move_of(move).get("ends", "")).begins_with("down"):   # a dying man lets go
				var miss := rig.off_hand_miss(rig.solve(controls))
				expect(miss < 0.04, "%s frame %d: %.0f cm off" % [move, f, miss * 100.0])


func when_a_man_goes_about_then_each_foot_is_planted_half_the_time_and_carried_back_under_him() -> void:
	var walk := MoveBook.move_of("long_walk")
	var planted_first := MoveBook.controls_at("long_walk", 0.0).foot_l as Vector3
	var planted_later := MoveBook.controls_at("long_walk", float(walk.length) * 0.25).foot_l as Vector3
	var swinging := MoveBook.controls_at("long_walk", float(walk.length) * 0.75).foot_l as Vector3
	expect_near(planted_first.y, 0.0, 0.001)
	expect(planted_later.z < planted_first.z, "the planted foot goes back under him")
	expect(swinging.y > 0.03, "the other half of the time it is off the ground")


func when_a_gait_plays_at_its_own_speed_then_its_pace_is_the_ground_it_covers() -> void:
	var run := MoveBook.move_of("sword_run")
	expect_near(MoveBook.pace("sword_run"), float(run.stride) / float(run.length), 0.001)
	expect(MoveBook.pace("sword_run") > MoveBook.pace("sword_walk"))


func when_a_man_walks_armed_then_he_holds_his_weapon_as_he_stands_with_it() -> void:
	for set_name: String in ["sword", "long", "pole"]:
		var walking := MoveBook.controls_at(set_name + "_walk", 0.3)
		expect_eq(walking.grip, MoveBook.stance(set_name).grip)
		expect_eq(walking.off_hand, MoveBook.stance(set_name).off_hand)


func when_a_blow_is_struck_then_the_blade_does_not_spin_in_the_hand() -> void:
	var rig := PoseRig.new()
	var hand := rig.bone("hand_r")
	for move: String in MoveBook.names():
		if not MoveBook.move_of(move).has("strike"):
			continue
		var before := Vector3.ZERO
		for f in int(MoveBook.length(move) * MoveBook.FPS) + 1:
			var now := rig.solve(MoveBook.controls_at(move, f / MoveBook.FPS))[hand].basis
			var blade := (now * PoseRig.SEAT.y).normalized()
			var edge := (now * PoseRig.SEAT.x).normalized()
			if f > 0:
				var was := (before - blade * before.dot(blade)).normalized()
				expect(rad_to_deg(was.angle_to(edge)) < 45.0, "%s frame %d: the blade rolls %.0f degrees" % [move, f, rad_to_deg(was.angle_to(edge))])
			before = edge


func when_a_man_falls_then_he_drops_faster_and_faster_until_he_lands() -> void:
	for move: String in ["sword_fall_back", "sword_fall_front"]:
		var drops: Array[float] = []
		var before := (MoveBook.controls_at(move, 0.0).hips as Vector3).y
		for f in range(1, int(0.55 * MoveBook.FPS) + 1):
			var now := (MoveBook.controls_at(move, f / MoveBook.FPS).hips as Vector3).y
			drops.append(before - now)
			before = now
		for i in range(1, drops.size()):
			expect(drops[i] > drops[i - 1] * 0.8, "%s frame %d: he drops %.1f cm after %.1f" % [move, i + 1, drops[i] * 100.0, drops[i - 1] * 100.0])
