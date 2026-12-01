extends TestCase


func when_you_stand_past_the_tip_of_his_sword_then_his_blow_does_not_land() -> void:
	expect_false(BlowReach.lands(1.65, 1.15, 1.65), "the tip came 1.15 m out; you are 1.65 m off")
	expect(BlowReach.lands(1.45, 1.15, 1.65), "the tip came to your body")


func when_his_weapon_goes_further_than_his_kind_reaches_then_his_kinds_reach_holds() -> void:
	expect_near(BlowReach.seen(1.6, 1.65), 1.65, 0.001)
	expect_false(BlowReach.lands(1.8, 1.6, 1.65))


func when_he_carries_a_knife_then_his_reach_is_guessed_shorter_than_a_swords() -> void:
	expect(BlowReach.guess(0.35, 1.65) < BlowReach.guess(0.85, 1.65))


func when_a_blow_falls_then_he_steps_inside_his_reach_and_winds_up_a_hand_inside_it() -> void:
	var reach := BlowReach.guess(0.85, 1.75)
	expect(BlowReach.step_to(reach) < BlowReach.creep_to(reach))
	expect(BlowReach.creep_to(reach) < reach)


func when_his_reach_is_very_short_then_he_steps_no_nearer_than_two_men_can_stand() -> void:
	expect_near(BlowReach.step_to(0.9), BlowReach.CLOSEST, 0.001)


func when_a_cut_comes_from_above_then_its_reach_is_guessed_shorter_than_a_level_cuts() -> void:
	expect(BlowReach.guess(0.85, 1.75, true) < BlowReach.guess(0.85, 1.75))


func when_a_cut_reaches_less_than_he_knew_then_he_believes_it_at_once() -> void:
	expect_near(BlowReach.remembered(1.55, 1.3), 1.3, 0.001)


func when_a_cut_reaches_more_than_he_knew_then_he_believes_only_a_little_of_it() -> void:
	var now := BlowReach.remembered(1.3, 1.6)
	expect(now > 1.3 and now < 1.45, "%.2f" % now)


func when_he_has_never_seen_a_blow_land_then_the_first_seen_reach_is_what_he_knows() -> void:
	expect_near(BlowReach.remembered(0.0, 1.5), 1.5, 0.001)

