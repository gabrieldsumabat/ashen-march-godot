extends TestCase


func when_a_key_names_one_control_then_the_rest_carry_on_from_before() -> void:
	var keys := MoveBook.full_keys("sword_guard")
	expect_eq(keys[1].foot_l, keys[0].foot_l)
	expect_ne(keys[1].hips, keys[0].hips)
	for control: String in PoseRig.DEFAULTS:
		expect(keys[1].has(control), control)


func when_a_move_ends_then_it_is_back_in_the_stance_it_began_in() -> void:
	for move: String in MoveBook.names():
		var first := MoveBook.controls_at(move, 0.0)
		var last := MoveBook.controls_at(move, MoveBook.length(move))
		for control: String in PoseRig.DEFAULTS:
			expect(first[control] == last[control] or is_equal_approx(_size(first[control]), _size(last[control])), "%s: %s" % [move, control])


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


func _size(v: Variant) -> float:
	return (v as Vector3).length() if v is Vector3 else float(v)
