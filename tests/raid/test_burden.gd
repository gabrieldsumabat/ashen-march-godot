extends TestCase


func when_you_carry_a_light_load_then_your_pace_is_your_own() -> void:
	expect_near(Burden.pace(6.0), 1.0, 0.001)
	expect_false(Burden.burdened(6.0))


func when_you_wear_mail_and_carry_some_loot_then_you_go_a_good_deal_slower() -> void:
	var p := Burden.pace(20.0)
	expect(p > 0.7 and p < 0.85, "%.2f" % p)
	expect(Burden.burdened(20.0))


func when_you_wear_full_plate_with_a_full_pack_then_you_go_no_slower_than_six_tenths() -> void:
	expect_near(Burden.pace(60.0), Burden.SLOWEST, 0.001)


func when_you_carry_more_then_you_are_slower_to_get_going_and_to_stop() -> void:
	expect(Burden.accel(30.0) < Burden.accel(0.0))
	expect(Burden.decel(30.0) < Burden.decel(0.0))


func when_you_carry_nothing_then_you_reach_a_walk_in_about_a_third_of_a_second() -> void:
	var t := 3.0 / Burden.accel(0.0)
	expect(t > 0.2 and t < 0.45, "%.2f s" % t)


func when_you_run_under_a_load_then_it_costs_more_breath() -> void:
	expect(Burden.breath(30.0) > Burden.breath(5.0))
	expect_near(Burden.breath(5.0), 1.0, 0.001)
