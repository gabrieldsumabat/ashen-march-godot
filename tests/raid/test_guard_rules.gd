extends TestCase


func when_an_arming_sword_is_blocked_then_the_blocker_is_stunned_about_half_a_second() -> void:
	expect_near(GuardRules.stun(1.0, 1.0, false), 0.4, 0.01)
	expect_near(GuardRules.stun(1.0, 1.0, true), 0.55, 0.01)


func when_any_blow_is_blocked_then_the_blocker_is_shoved_back() -> void:
	expect(GuardRules.push(0.6, 1.6, false) > 1.0, "even a knife's light blow pushes")
	expect(GuardRules.stun(0.6, 1.6, false) > 0.2, "and stuns")


func when_a_heavy_is_blocked_then_it_shoves_harder_than_a_light_blow() -> void:
	expect(GuardRules.push(1.0, 1.0, true) > GuardRules.push(1.0, 1.0, false) * 1.5)


func when_a_heavier_weapon_is_blocked_then_it_rocks_the_guard_more() -> void:
	expect(GuardRules.stun(1.6, 1.0, false) > GuardRules.stun(1.0, 1.0, false))
	expect(GuardRules.push(1.6, 1.0, false) > GuardRules.push(1.0, 1.0, false))


func when_the_blocker_holds_a_heavier_weapon_then_it_braces_the_guard() -> void:
	expect(GuardRules.stun(1.0, 1.6, true) < GuardRules.stun(1.0, 1.0, true))


func when_a_blow_is_blocked_from_behind_then_it_rocks_the_guard_more() -> void:
	expect(GuardRules.stun(1.0, 1.0, false, true) > GuardRules.stun(1.0, 1.0, false))


func when_even_the_least_skilled_man_sees_a_blow_coming_then_he_sometimes_gets_his_guard_up() -> void:
	expect(GuardRules.block_chance(float(FactionDb.UNITS.levy.skill), 0.0) > 0.15)


func when_a_man_is_badly_hurt_then_he_fights_harder_to_save_his_life() -> void:
	var skill := float(FactionDb.UNITS.marauder.skill)
	expect(GuardRules.block_chance(skill, 0.8) > GuardRules.block_chance(skill, 0.0) + 0.3)
	expect(GuardRules.step_back_chance(skill, 0.8) > GuardRules.step_back_chance(skill, 0.0))
	expect(GuardRules.give_ground_chance(0.8) > GuardRules.give_ground_chance(0.1))
	expect(GuardRules.patience(0.8) > GuardRules.patience(0.1))


func when_any_man_blocks_then_he_never_blocks_every_blow() -> void:
	expect(GuardRules.block_chance(1.0, 1.0) <= GuardRules.MOST_BLOCK)


func when_a_heavy_is_swung_then_it_costs_more_than_twice_a_light() -> void:
	expect(GuardRules.swing_cost(11.0, true) > GuardRules.swing_cost(11.0, false) * 2.0)


func when_a_heavier_weapon_is_swung_then_it_costs_more_breath() -> void:
	var sword := float(ItemDb.def("arming_sword").stam)
	var great := float(ItemDb.def("greatsword").stam)
	expect(GuardRules.swing_cost(great, false) > GuardRules.swing_cost(sword, false))


func when_a_heavy_is_blocked_then_it_takes_more_than_twice_the_breath_of_a_light() -> void:
	expect(GuardRules.guard_damage(1.2, true, 1.0) > GuardRules.guard_damage(1.2, false, 1.0) * 2.0)


func when_a_heavier_weapon_is_blocked_then_it_takes_more_breath() -> void:
	var sword := float(ItemDb.def("arming_sword").weight)
	var great := float(ItemDb.def("greatsword").weight)
	expect(GuardRules.guard_damage(great, false, 1.0) > GuardRules.guard_damage(sword, false, 1.0) * 2.0)


func when_a_weapon_guards_well_then_blocking_with_it_costs_less() -> void:
	var longsword := float(ItemDb.def("longsword").guard)
	var hatchet := float(ItemDb.def("hatchet").guard)
	expect(GuardRules.guard_damage(1.2, false, longsword) < GuardRules.guard_damage(1.2, false, hatchet))


func when_a_blow_is_blocked_from_behind_then_it_takes_twice_the_breath() -> void:
	expect_near(GuardRules.guard_damage(1.2, false, 1.0, true), GuardRules.guard_damage(1.2, false, 1.0) * 2.0, 0.001)


func when_each_kind_of_man_is_armed_then_his_weapon_is_a_real_one() -> void:
	for unit in ["levy", "thrall", "marauder", "raider", "halberdier", "knight"]:
		expect(ItemDb.has(UnitKits.main_weapon(unit)), unit)
	expect_eq(UnitKits.main_weapon("knight"), "greatsword")


func when_you_shove_a_much_lighter_man_then_he_goes_down() -> void:
	expect_eq(GuardRules.shove(20.0, UnitKits.expected_load("levy")), "down", "in mail against a levy")


func when_you_shove_a_man_about_your_weight_then_he_is_knocked_back() -> void:
	expect_eq(GuardRules.shove(6.0, UnitKits.expected_load("levy")), "away", "light against a levy")


func when_you_shove_a_heavier_man_then_he_gives_a_step_at_most() -> void:
	var knight := UnitKits.expected_load("knight")
	expect(GuardRules.shove(4.0, knight) in ["step", "unmoved"], GuardRules.shove(4.0, knight))
	expect_eq(GuardRules.shove(0.0, 60.0), "unmoved")


func when_a_shove_is_taken_on_a_raised_guard_then_it_braces_him_one_step() -> void:
	expect_eq(GuardRules.shove(20.0, 2.0), "down")
	expect_eq(GuardRules.shove(20.0, 2.0, true), "away")


func when_a_heavier_man_shoves_a_guard_then_it_costs_more_breath() -> void:
	expect(GuardRules.shove_breath(25.0, 2.0) > GuardRules.shove_breath(2.0, 25.0))
	expect_near(GuardRules.shove_breath(5.0, 5.0), GuardRules.SHOVE_BREATH, 0.001)


func when_the_guard_is_up_then_breath_comes_back_slower() -> void:
	expect(GuardRules.breath_back(true, 1.0, 1.0) < GuardRules.breath_back(false, 1.0, 1.0))
	expect_near(GuardRules.breath_back(false, 0.5, 1.0), GuardRules.BREATH_BACK * 0.5, 0.001)


func when_blows_keep_coming_on_a_guard_then_it_gets_no_breath_back() -> void:
	var back := 0.0
	var wait := 0.0
	var next_blow := 0.0
	var t := 0.0
	while t < 12.0:
		if t >= next_blow:
			wait = GuardRules.BATTERED_WAIT
			next_blow += 1.2
		if wait > 0.0:
			wait -= 0.05
		else:
			back += GuardRules.breath_back(true, 1.0, 0.05)
		t += 0.05
	expect_near(back, 0.0, 0.001)


func when_blows_stop_coming_then_breath_returns_sooner_than_after_a_break() -> void:
	expect(GuardRules.SPENT_WAIT < GuardRules.BATTERED_WAIT)
	expect(GuardRules.BATTERED_WAIT < GuardRules.BROKEN_WAIT)


func when_you_swing_then_your_feet_slow_and_a_heavy_slows_them_most() -> void:
	expect_eq(GuardRules.footwork("", 1.2, false), 1.0)
	expect(GuardRules.footwork("heavy", 1.2, false) < GuardRules.footwork("light", 1.2, false))
	expect(GuardRules.footwork("light", 1.2, false) < GuardRules.footwork("recover", 1.2, false))


func when_you_back_away_while_swinging_then_you_go_at_half_the_pace() -> void:
	expect_near(GuardRules.footwork("light", 1.2, true), GuardRules.footwork("light", 1.2, false) * 0.5, 0.001)


func when_the_weapon_is_heavier_then_a_swing_slows_you_more() -> void:
	expect(GuardRules.footwork("light", 3.0, false) < GuardRules.footwork("light", 1.2, false))
