extends TestCase


func when_you_carry_a_light_load_then_your_pace_is_your_own() -> void:
	expect_near(Burden.pace(6.0), 1.0, 0.001)
	expect_false(Burden.burdened(6.0))


func when_you_carry_twenty_five_kilos_then_your_pace_is_still_your_own() -> void:
	expect_near(Burden.pace(25.0), 1.0, 0.001)
	expect_false(Burden.burdened(25.0))


func when_you_carry_ten_kilos_past_twenty_five_then_you_go_a_good_deal_slower() -> void:
	var p := Burden.pace(35.0)
	expect(p > 0.7 and p < 0.85, "%.2f" % p)
	expect(Burden.burdened(35.0))


func when_you_carry_a_hundred_kilos_then_you_go_no_slower_than_six_tenths() -> void:
	expect_near(Burden.pace(100.0), Burden.SLOWEST, 0.001)


func when_you_carry_a_heavy_load_then_you_are_slower_to_get_going_and_to_stop() -> void:
	expect(Burden.accel(70.0) < Burden.accel(0.0))
	expect(Burden.decel(70.0) < Burden.decel(0.0))
	expect_near(Burden.accel(Burden.NIMBLE_KG), Burden.accel(0.0), 0.001, "a load under 15 kg has no momentum to speak of")


func when_you_carry_nothing_then_you_reach_a_walk_in_about_a_third_of_a_second() -> void:
	var t := 3.0 / Burden.accel(0.0)
	expect(t > 0.2 and t < 0.45, "%.2f s" % t)


func when_you_run_under_a_load_then_it_costs_more_breath() -> void:
	expect(Burden.breath(70.0) > Burden.breath(5.0))
	expect_near(Burden.breath(5.0), 1.0, 0.001)


func when_the_kinds_of_men_are_weighed_then_a_knight_carries_most_and_a_levy_least() -> void:
	var levy := UnitKits.expected_load("levy")
	var halberdier := UnitKits.expected_load("halberdier")
	var knight := UnitKits.expected_load("knight")
	expect(levy < 4.0, "levy %.1f kg" % levy)
	expect(halberdier > 12.0 and halberdier < knight, "halberdier %.1f kg" % halberdier)
	expect(Burden.pace(knight, Burden.MAN_FREE_KG) < 0.8, "a knight is slowed")
	expect_near(Burden.pace(levy, Burden.MAN_FREE_KG), 1.0, 0.001, "a levy is not")


func when_a_man_flees_at_your_load_then_you_are_a_touch_faster_and_catch_him() -> void:
	expect(Burden.top_speed(Player.RUN, 1.0, 4.0) < Player.RUN * Burden.pace(4.0))


func when_you_are_loaded_past_what_is_nothing_and_he_is_light_then_he_gets_away() -> void:
	expect(Burden.top_speed(Player.RUN, 1.0, 4.0) > Player.RUN * Burden.pace(45.0))


func when_you_are_in_mail_with_an_empty_pack_then_a_light_man_does_not_get_away() -> void:
	expect(Burden.top_speed(Player.RUN, 1.0, 4.0) < Player.RUN * Burden.pace(22.0))


func when_he_is_in_mail_and_you_are_light_then_you_run_him_down() -> void:
	expect(Burden.top_speed(Player.RUN, 1.0, 22.0) < Player.RUN * Burden.pace(4.0) * 0.85)


func when_his_kind_is_nimble_then_he_is_no_fleeter_than_you() -> void:
	expect_near(Burden.top_speed(Player.RUN, 1.15, 0.0), Burden.top_speed(Player.RUN, 1.0, 0.0), 0.001)


func when_a_man_fights_in_a_gambeson_with_a_shield_then_his_footwork_is_slower_than_your_walk() -> void:
	expect(Burden.fight_speed(3.0, 1.08, 9.0) < 3.0)
	expect(Burden.fight_speed(3.0, 1.08, 9.0) < Burden.fight_speed(3.0, 1.08, 2.0), "and slower than a man's in his shirt")


func when_a_nimble_man_fights_in_his_shirt_then_his_footwork_is_barely_brisker_than_your_walk() -> void:
	expect(Burden.fight_speed(3.0, 1.3, 0.0) <= 3.0 * Burden.FIGHT_BRISK + 0.001)
