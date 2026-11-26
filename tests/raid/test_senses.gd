extends TestCase


func when_you_stand_in_the_open_by_day_then_a_man_sees_you_as_far_as_his_eyes_go() -> void:
	expect_near(Senses.sight(36.0, 0.0, false, false), 36.0, 0.01)


func when_you_keep_low_then_you_are_seen_from_less_than_half_as_far() -> void:
	expect(Senses.sight(36.0, 0.0, true, false) < 18.0)


func when_the_light_goes_then_he_sees_less_far() -> void:
	expect(Senses.sight(36.0, 1.0, false, false) < Senses.sight(36.0, 0.0, false, false) * 0.6)


func when_a_man_is_fighting_then_he_sees_further_than_at_his_ease() -> void:
	expect(Senses.sight(36.0, 0.0, false, true) > 36.0)


func when_the_raid_has_just_begun_then_nobody_is_looking_your_way() -> void:
	expect(Senses.sight(36.0, 0.0, false, false, 5.0) < Senses.sight(36.0, 0.0, false, false, 60.0))


func when_you_come_up_behind_a_man_at_his_ease_then_he_does_not_see_you() -> void:
	expect_false(Senses.in_view("idle", Vector2(0, -1), Vector2(0, 6), false))
	expect(Senses.in_view("idle", Vector2(0, -1), Vector2(0.5, -6), false))


func when_a_man_is_fighting_then_he_sees_nearly_all_round() -> void:
	expect(Senses.in_view("fighting", Vector2(0, -1), Vector2(5, 2), false))
	expect_false(Senses.in_view("idle", Vector2(0, -1), Vector2(5, 2), false))


func when_you_are_at_his_elbow_then_he_knows_whichever_way_he_faces() -> void:
	expect(Senses.in_view("idle", Vector2(0, -1), Vector2(0, 0.8), false))


func when_you_are_near_then_he_grows_sure_quicker_than_at_the_edge_of_his_sight() -> void:
	expect(Senses.gain(5.0, 36.0, false) > Senses.gain(34.0, 36.0, false) * 2.0)


func when_you_keep_low_then_he_grows_sure_more_slowly() -> void:
	expect(Senses.gain(10.0, 36.0, true) < Senses.gain(10.0, 36.0, false))


func when_you_stand_at_half_his_sight_then_he_is_sure_of_you_within_a_second() -> void:
	var t := Senses.SURE / Senses.gain(18.0, 36.0, false)
	expect(t > 0.4 and t < 1.0, "%.2f s" % t)
