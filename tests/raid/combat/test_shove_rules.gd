extends TestCase


func when_you_shove_a_much_lighter_man_then_he_goes_down() -> void:
	expect_eq(ShoveRules.shove(20.0, UnitKits.expected_load("levy")), "down", "in mail against a levy")


func when_you_shove_a_man_about_your_weight_then_he_is_knocked_back() -> void:
	expect_eq(ShoveRules.shove(6.0, UnitKits.expected_load("levy")), "away", "light against a levy")


func when_you_shove_a_heavier_man_then_he_gives_a_step_at_most() -> void:
	var knight := UnitKits.expected_load("knight")
	expect(ShoveRules.shove(4.0, knight) in ["step", "unmoved"], ShoveRules.shove(4.0, knight))
	expect_eq(ShoveRules.shove(0.0, 60.0), "unmoved")


func when_a_shove_is_taken_on_a_raised_guard_then_it_braces_him_one_step() -> void:
	expect_eq(ShoveRules.shove(20.0, 2.0), "down")
	expect_eq(ShoveRules.shove(20.0, 2.0, true), "away")


func when_a_heavier_man_shoves_a_guard_then_it_costs_more_breath() -> void:
	expect(ShoveRules.shove_breath(25.0, 2.0) > ShoveRules.shove_breath(2.0, 25.0))
	expect_near(ShoveRules.shove_breath(5.0, 5.0), ShoveRules.SHOVE_BREATH, 0.001)


func when_a_shove_lands_then_a_harder_one_staggers_for_longer() -> void:
	expect(float(ShoveRules.SHOVE_STAGGER["down"]) > float(ShoveRules.SHOVE_STAGGER["away"]), "knocked down reels longer than knocked back")
	expect(float(ShoveRules.SHOVE_STAGGER["away"]) > float(ShoveRules.SHOVE_STAGGER["step"]), "and a step the shortest")
