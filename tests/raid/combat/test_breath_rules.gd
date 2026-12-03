extends TestCase

const UNITS: Array[String] = ["levy", "thrall", "marauder", "raider", "halberdier", "knight"]


## What an ordinary blow of a kind of man costs a guard that guards so well, from a side. An
## elite's every blow lands on a guard as a heavy does (Raider).
func _ordinary_blow(unit: String, guard: float, from_side: float) -> float:
	var kg := float(ItemDb.def(UnitKits.main_weapon(unit)).weight)
	return BreathRules.guard_damage(kg, str(RaiderRoster.TYPES[unit].pool) == "elite", guard, from_side)


func when_a_heavy_is_swung_then_it_costs_more_than_twice_a_light() -> void:
	expect(BreathRules.swing_cost(11.0, true) > BreathRules.swing_cost(11.0, false) * 2.0)


func when_a_heavier_weapon_is_swung_then_it_costs_more_breath() -> void:
	var sword := float(ItemDb.def("arming_sword").stam)
	var great := float(ItemDb.def("greatsword").stam)
	expect(BreathRules.swing_cost(great, false) > BreathRules.swing_cost(sword, false))


func when_a_heavy_is_blocked_then_it_takes_more_than_twice_the_breath_of_a_light() -> void:
	expect(BreathRules.guard_damage(1.2, true, 1.0) > BreathRules.guard_damage(1.2, false, 1.0) * 2.0)


func when_a_heavier_weapon_is_blocked_then_it_takes_more_breath() -> void:
	var sword := float(ItemDb.def("arming_sword").weight)
	var great := float(ItemDb.def("greatsword").weight)
	expect(BreathRules.guard_damage(great, false, 1.0) > BreathRules.guard_damage(sword, false, 1.0) * 2.0)


func when_a_weapon_guards_well_then_blocking_with_it_costs_less() -> void:
	var longsword := float(ItemDb.def("longsword").guard)
	var hatchet := float(ItemDb.def("hatchet").guard)
	expect(BreathRules.guard_damage(1.2, false, longsword) < BreathRules.guard_damage(1.2, false, hatchet))


func when_your_breath_is_full_then_your_guard_holds_any_mans_ordinary_blow_from_the_front() -> void:
	var front := BlockRules.side_cost(BlockRules.FRONT, true)
	for unit in UNITS:
		for id: String in ItemDb.ITEMS:
			# an unwieldy weapon (a halberd) is clumsy to block with: a heavy man's blow beats it
			if ItemDb.category(id) == "weapon" and float(ItemDb.def(id).get("windup", 1.0)) <= 1.0:
				var cost := _ordinary_blow(unit, float(ItemDb.def(id).guard), front)
				expect(cost <= BreathRules.BREATH, "a %s's blow on a %s costs %d of %d" % [unit, id, cost, BreathRules.BREATH])
		for rig: String in Weapons.ALL:
			var cost := _ordinary_blow(unit, float(Weapons.ALL[rig].block_cost), front)
			expect(cost <= BreathRules.BREATH, "a %s's blow on the test %s costs %d of %d" % [unit, rig, cost, BreathRules.BREATH])


func when_the_guard_is_up_then_breath_comes_back_slower() -> void:
	expect(BreathRules.breath_back(true, 1.0, 1.0) < BreathRules.breath_back(false, 1.0, 1.0))
	expect_near(BreathRules.breath_back(false, 0.5, 1.0), BreathRules.BREATH_BACK * 0.5, 0.001)


func when_blows_keep_coming_on_a_guard_then_it_gets_no_breath_back() -> void:
	var back := 0.0
	var wait := 0.0
	var next_blow := 0.0
	var t := 0.0
	while t < 12.0:
		if t >= next_blow:
			wait = BreathRules.BATTERED_WAIT
			next_blow += 1.2
		if wait > 0.0:
			wait -= 0.05
		else:
			back += BreathRules.breath_back(true, 1.0, 0.05)
		t += 0.05
	expect_near(back, 0.0, 0.001)


func when_blows_stop_coming_then_breath_returns_sooner_than_after_a_break() -> void:
	expect(BreathRules.SPENT_WAIT < BreathRules.BATTERED_WAIT)
	expect(BreathRules.BATTERED_WAIT < BreathRules.BROKEN_WAIT)


func when_a_flared_heavy_meets_a_shield_then_only_the_big_ones_hold_it() -> void:
	expect_false(ItemDb.def("buckler").get("holds", false), "a buckler parries it or nothing")
	for id in ["round_shield", "kite_shield", "heater_shield"]:
		expect(ItemDb.def(id).get("holds", false), id)
		var held := BreathRules.guard_damage(1.2, true, float(ItemDb.def(id).block)) * ShieldRules.CRUSH_ON_SHIELD
		expect(held < BreathRules.BREATH * 0.7, "%s holds it at %d of %d breath" % [id, held, BreathRules.BREATH])


func when_a_man_has_less_breath_than_a_blow_costs_then_he_cannot_begin_it() -> void:
	var cost := BreathRules.swing_cost(11.0, false)
	expect(BreathRules.can_swing(cost, cost))
	expect_false(BreathRules.can_swing(cost - 0.1, cost))
	expect(BreathRules.swing_cost(11.0, true) > cost, "a heavy wants more")


func when_an_enemy_would_swing_into_the_breath_he_needs_to_block_a_blow_then_he_holds_it() -> void:
	expect(BreathRules.keeps_reserve(50.0, 50.0, 8.0, 12.0), "a full bar swings and keeps 12 back")
	expect_false(BreathRules.keeps_reserve(19.0, 50.0, 8.0, 12.0), "11 left is short of the 12 he keeps")


func when_a_blow_would_take_more_than_a_quarter_of_his_bar_to_block_then_he_keeps_back_only_a_quarter() -> void:
	expect(BreathRules.keeps_reserve(22.5, 50.0, 10.0, 60.0), "12.5 kept, a quarter of 50")
	expect_false(BreathRules.keeps_reserve(22.0, 50.0, 10.0, 60.0))


func when_his_bar_is_small_then_a_full_one_still_pays_for_a_blow() -> void:
	expect(BreathRules.keeps_reserve(20.0, 20.0, 14.0, 60.0), "a man of 20 breath with a heavy weapon still swings")
	expect_false(BreathRules.keeps_reserve(13.0, 20.0, 14.0, 0.0), "never a blow he cannot pay for")
