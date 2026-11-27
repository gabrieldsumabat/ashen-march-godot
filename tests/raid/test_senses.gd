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


func when_you_crouch_then_your_footfalls_carry_hardly_past_arms_length() -> void:
	expect(Senses.step_heard(true, false, 1.0) < 2.5)
	expect(Senses.step_heard(false, false, 1.0) > Senses.step_heard(true, false, 1.0) * 3.0)
	expect(Senses.step_heard(false, true, 1.0) > Senses.step_heard(false, false, 1.0) * 2.0)


func when_you_are_heavy_or_in_water_then_your_footfalls_carry_further() -> void:
	expect(Senses.step_heard(false, false, 0.6) > Senses.step_heard(false, false, 1.0))
	expect(Senses.step_heard(false, false, 1.0, true) > Senses.step_heard(false, false, 1.0))


func when_a_man_hears_you_walk_up_behind_him_then_a_few_steps_have_him_turn_to_look() -> void:
	var reach := Senses.step_heard(false, false, 1.0)
	var aware := 0.0
	var steps := 0
	while aware < Senses.SUSPECT and steps < 20:
		aware += Senses.hearing_gain(reach * 0.4, reach)
		steps += 1
	expect(steps <= 3, "%d steps" % steps)


func when_a_footfall_is_out_of_reach_then_he_hears_nothing() -> void:
	expect_eq(Senses.hearing_gain(8.0, Senses.step_heard(true, false, 1.0)), 0.0)


func when_he_only_hears_you_then_he_is_wary_but_not_sure() -> void:
	expect(Senses.HEARING_TOPS < Senses.SURE)


func when_you_move_upright_at_the_edge_of_his_sight_then_he_catches_you() -> void:
	var facing := Vector2(0, -1)
	var side := Vector2(6, -1)   # well round to his right, inside the edge but outside the cone
	expect_eq(Senses.view_band("idle", facing, side, false, true), "edge")
	expect_eq(Senses.view_band("idle", facing, side, false, false), "none", "standing still beats it")
	expect_eq(Senses.view_band("idle", facing, side, true, true), "none", "so does keeping low")


func when_you_are_at_the_edge_of_his_sight_then_he_makes_you_out_more_slowly() -> void:
	expect(Senses.gain(10.0, 36.0, false, true) < Senses.gain(10.0, 36.0, false) * 0.5)


func when_a_man_stands_at_his_ease_then_he_sees_wider_than_he_used_to() -> void:
	expect(Senses.in_view("idle", Vector2(0, -1), Vector2(4, -2.5), false), "about 58 degrees off")


func when_he_hears_your_footfalls_again_and_again_then_he_grows_nearly_sure_but_only_sight_makes_him_sure() -> void:
	expect(Senses.HEARING_TOPS >= 0.75)
	expect(Senses.HEARING_TOPS < Senses.SURE)


func when_a_running_man_passes_fifteen_metres_off_then_he_is_heard() -> void:
	expect(Senses.hearing_gain(15.0, Senses.step_heard(false, true, 1.0)) > 0.0)
	expect_eq(Senses.hearing_gain(15.0, Senses.step_heard(true, false, 1.0)), 0.0, "a crouched one is not")


func when_a_man_stands_at_his_ease_then_he_glances_behind_him_now_and_then() -> void:
	expect(Senses.GLANCE_TURN > PI * 0.75, "far enough round to see behind")
	expect(Senses.GLANCE_EVERY.y <= 12.0)


func when_a_comrade_lies_fresh_and_near_then_finding_him_alarms_a_man() -> void:
	expect(Senses.body_alarms(8.0, 20.0))
	expect_false(Senses.body_alarms(20.0, 20.0), "too far to make out")
	expect_false(Senses.body_alarms(8.0, 400.0), "long dead: nothing new")


func when_one_of_a_fighting_party_sees_you_then_all_of_it_knows_where_you_are() -> void:
	var you := 7
	expect(Senses.party_knows([[false, you], [true, you], [false, you]], you))


func when_none_of_the_party_sees_you_then_they_must_hunt_for_you() -> void:
	var you := 7
	expect_false(Senses.party_knows([[false, you], [false, you]], you))


func when_his_mate_sees_only_the_man_he_himself_fights_then_that_tells_him_nothing_of_you() -> void:
	expect_false(Senses.party_knows([[true, 9], [false, 7]], 7))
