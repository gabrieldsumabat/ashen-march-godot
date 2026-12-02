extends TestCase

const AHEAD := Vector3(0, 0, -1)
const UNITS: Array[String] = ["levy", "thrall", "marauder", "raider", "halberdier", "knight"]


## A flat direction so many degrees round from straight ahead: to the right, or the left if negative.
func _round(degrees: float) -> Vector3:
	return AHEAD.rotated(Vector3.UP, -deg_to_rad(degrees))


## What an ordinary blow of a kind of man costs a guard that guards so well, from a side. An
## elite's every blow lands on a guard as a heavy does (Raider).
func _ordinary_blow(unit: String, guard: float, from_side: float) -> float:
	var kg := float(ItemDb.def(UnitKits.main_weapon(unit)).weight)
	return GuardRules.guard_damage(kg, str(Raider.TYPES[unit].pool) == "elite", guard, from_side)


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


func when_a_blow_comes_from_the_quarter_before_you_then_it_costs_half_a_block() -> void:
	for degrees: float in [0.0, 30.0, 44.0, -44.0]:
		expect_eq(GuardRules.side_of(AHEAD, _round(degrees), {}), GuardRules.FRONT, "%d degrees round" % degrees)
	expect_near(GuardRules.side_cost(GuardRules.FRONT, true), 0.5, 0.001)


func when_a_blow_comes_from_either_flank_then_it_costs_what_a_block_costs() -> void:
	for degrees: float in [46.0, 90.0, 134.0, -46.0, -90.0, -134.0]:
		expect_eq(GuardRules.side_of(AHEAD, _round(degrees), {}), GuardRules.FLANK, "%d degrees round" % degrees)
	expect_near(GuardRules.side_cost(GuardRules.FLANK, true), 1.0, 0.001)


func when_a_blow_comes_from_the_quarter_behind_you_then_it_costs_twice_a_block() -> void:
	for degrees: float in [136.0, 180.0, -136.0]:
		expect_eq(GuardRules.side_of(AHEAD, _round(degrees), {}), GuardRules.BACK, "%d degrees round" % degrees)
	expect_near(GuardRules.side_cost(GuardRules.BACK, true), 2.0, 0.001)


func when_you_turn_then_the_sides_of_your_guard_turn_with_you() -> void:
	var facing := _round(90.0)
	expect_eq(GuardRules.side_of(facing, _round(100.0), {}), GuardRules.FRONT)
	expect_eq(GuardRules.side_of(facing, AHEAD, {}), GuardRules.FLANK)
	expect_eq(GuardRules.side_of(facing, _round(-90.0), {}), GuardRules.BACK)


func when_a_blow_meets_your_guard_then_its_side_tells_in_the_breath_it_takes() -> void:
	var block := GuardRules.guard_damage(1.2, false, 1.0)
	expect_near(GuardRules.guard_damage(1.2, false, 1.0, GuardRules.side_cost(GuardRules.FRONT, true)), block * 0.5, 0.001)
	expect_near(GuardRules.guard_damage(1.2, false, 1.0, GuardRules.side_cost(GuardRules.FLANK, true)), block, 0.001)
	expect_near(GuardRules.guard_damage(1.2, false, 1.0, GuardRules.side_cost(GuardRules.BACK, true)), block * 2.0, 0.001)


func when_a_blow_meets_an_enemys_guard_from_his_front_then_it_costs_him_the_whole_block() -> void:
	expect_near(GuardRules.side_cost(GuardRules.FRONT, false), 1.0, 0.001)
	expect_near(GuardRules.side_cost(GuardRules.FLANK, false), 1.0, 0.001)
	expect_near(GuardRules.side_cost(GuardRules.BACK, false), 2.0, 0.001)


func when_a_kite_is_carried_then_a_blow_on_the_left_flank_costs_as_one_from_the_front() -> void:
	var kite := ItemDb.def("kite_shield")
	expect_eq(GuardRules.side_of(AHEAD, _round(-90.0), kite), GuardRules.FRONT)
	expect_eq(GuardRules.side_of(AHEAD, _round(90.0), kite), GuardRules.FLANK, "not the right")
	expect_eq(GuardRules.side_of(AHEAD, _round(-150.0), kite), GuardRules.BACK, "nor behind")
	expect_eq(GuardRules.side_of(AHEAD, _round(-90.0), ItemDb.def("round_shield")), GuardRules.FLANK, "nor any other shield")


func when_your_guard_is_beaten_down_then_none_of_the_blow_gets_through() -> void:
	expect_near(GuardRules.through_beaten(true), 0.0, 0.001)


func when_an_enemys_guard_is_beaten_down_then_half_the_blow_gets_through() -> void:
	expect_near(GuardRules.through_beaten(false), 0.5, 0.001)


func when_your_breath_is_full_then_your_guard_holds_any_mans_ordinary_blow_from_the_front() -> void:
	var front := GuardRules.side_cost(GuardRules.FRONT, true)
	for unit in UNITS:
		for id: String in ItemDb.ITEMS:
			# an unwieldy weapon (a halberd) is clumsy to block with: a heavy man's blow beats it
			if ItemDb.category(id) == "weapon" and float(ItemDb.def(id).get("windup", 1.0)) <= 1.0:
				var cost := _ordinary_blow(unit, float(ItemDb.def(id).guard), front)
				expect(cost <= GuardRules.BREATH, "a %s's blow on a %s costs %d of %d" % [unit, id, cost, GuardRules.BREATH])
		for rig: String in Weapons.ALL:
			var cost := _ordinary_blow(unit, float(Weapons.ALL[rig].block_cost), front)
			expect(cost <= GuardRules.BREATH, "a %s's blow on the test %s costs %d of %d" % [unit, rig, cost, GuardRules.BREATH])


func when_you_guard_a_levy_from_the_front_then_a_full_breath_holds_many_of_his_blows() -> void:
	var cost := _ordinary_blow("levy", float(ItemDb.def("arming_sword").guard), GuardRules.side_cost(GuardRules.FRONT, true))
	expect(GuardRules.BREATH / cost >= 8.0, "%d blows" % int(GuardRules.BREATH / cost))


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


func when_a_buckler_is_raised_then_its_parry_window_is_the_longest() -> void:
	var buckler := GuardRules.parry_window(ItemDb.def("buckler"))
	for id in ["round_shield", "kite_shield", "heater_shield"]:
		expect(buckler > GuardRules.parry_window(ItemDb.def(id)), id)
		expect(GuardRules.parry_window(ItemDb.def(id)) > GuardRules.PARRY_WINDOW, "%s still opens it" % id)


func when_a_big_shield_takes_a_blow_then_it_costs_less_breath_than_a_small_one() -> void:
	var sword := float(ItemDb.def("arming_sword").guard)
	var costs := []
	for id in ["buckler", "round_shield", "kite_shield", "heater_shield"]:
		costs.append(GuardRules.guard_of(sword, ItemDb.def(id)))
	expect(costs[0] < sword, "even a buckler guards better than a sword")
	for i in range(1, costs.size()):
		expect(costs[i] < costs[i - 1], str(costs))


func when_there_is_no_shield_then_the_weapon_guards_and_the_window_is_the_usual() -> void:
	expect_near(GuardRules.guard_of(0.75, {}), 0.75, 0.001)
	expect_near(GuardRules.parry_window({}), GuardRules.PARRY_WINDOW, 0.001)


func when_a_man_carries_a_shield_then_he_blocks_and_parries_more_often() -> void:
	expect(GuardRules.block_chance(0.4, 0.0, true) > GuardRules.block_chance(0.4, 0.0))
	expect(GuardRules.parry_odds(0.2, ItemDb.def("buckler")) > GuardRules.parry_odds(0.2, ItemDb.def("heater_shield")))
	expect(GuardRules.parry_odds(0.2, ItemDb.def("heater_shield")) > GuardRules.parry_odds(0.2, {}))


func when_a_kite_is_carried_then_a_blow_that_lands_from_the_left_counts_as_from_the_front() -> void:
	var left := Vector3(-1, 0, 0)
	expect(GuardRules.from_front(AHEAD, left, ItemDb.def("kite_shield")))
	expect_false(GuardRules.from_front(AHEAD, left, ItemDb.def("round_shield")))
	expect_false(GuardRules.from_front(AHEAD, Vector3(1, 0, 0), ItemDb.def("kite_shield")), "not the right")


func when_a_shield_stops_a_blow_then_it_wears_by_the_blow() -> void:
	expect(GuardRules.shield_wear(40.0) > GuardRules.shield_wear(20.0))
	expect(GuardRules.shield_wear(20.0) > 0.0)


func when_a_flared_heavy_meets_a_shield_then_only_the_big_ones_hold_it() -> void:
	expect_false(ItemDb.def("buckler").get("holds", false), "a buckler parries it or nothing")
	for id in ["round_shield", "kite_shield", "heater_shield"]:
		expect(ItemDb.def(id).get("holds", false), id)
		var held := GuardRules.guard_damage(1.2, true, float(ItemDb.def(id).block)) * GuardRules.CRUSH_ON_SHIELD
		expect(held < GuardRules.BREATH * 0.7, "%s holds it at %d of %d breath" % [id, held, GuardRules.BREATH])


func when_a_heavy_is_under_way_then_you_can_hardly_turn() -> void:
	expect(GuardRules.turn_rate("heavy", "strike", 2.2) < 1.5, "a heavy carries you round with it")
	expect(GuardRules.turn_rate("heavy", "strike", 2.2) < GuardRules.turn_rate("light", "strike", 2.2) * 0.4)


func when_a_light_blow_is_under_way_then_you_turn_a_little_less_freely() -> void:
	var light := GuardRules.turn_rate("light", "strike", 2.2)
	expect(light < INF)
	expect(light > 3.0, "still quick enough to follow a man who steps aside")


func when_you_are_not_swinging_then_you_turn_as_you_like() -> void:
	expect_eq(GuardRules.turn_rate("", "", 2.2), INF)


func when_your_weapon_is_long_then_it_turns_slower_in_a_swing() -> void:
	expect(GuardRules.turn_rate("light", "strike", 2.8) < GuardRules.turn_rate("light", "strike", 2.2))


func when_a_man_has_less_breath_than_a_blow_costs_then_he_cannot_begin_it() -> void:
	var cost := GuardRules.swing_cost(11.0, false)
	expect(GuardRules.can_swing(cost, cost))
	expect_false(GuardRules.can_swing(cost - 0.1, cost))
	expect(GuardRules.swing_cost(11.0, true) > cost, "a heavy wants more")


func when_you_run_your_breath_out_holding_shift_then_you_do_not_run_again_until_you_let_go() -> void:
	expect(Player.runs(true, false, false), "fresh: you run")
	expect_false(Player.runs(true, true, true), "winded: you walk")
	expect_false(Player.runs(true, false, true), "breath back but Shift still held since: still walking")
	expect(Player.runs(true, false, false), "let go and pressed again: you run")
