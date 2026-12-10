extends TestCase


func _a_cut() -> PlayerStrike:
	var s := PlayerStrike.new()
	s.kind = "right"
	s.dmg = 20.0
	s.windup = 0.3
	return s


func when_two_swings_are_made_just_alike_then_a_man_reading_them_knows_them_apart() -> void:
	expect(_a_cut().id != _a_cut().id, "each swing is answered for itself, however like the last")


func when_a_swing_is_filled_in_after_it_is_made_then_it_is_still_the_same_swing() -> void:
	var s := PlayerStrike.new()
	var id := s.id
	s.dmg = 31.0
	s.windup = 0.4
	expect_eq(s.id, id)
