extends TestCase

const AHEAD := Vector3(0, 0, -1)


func when_a_buckler_is_raised_then_its_parry_window_is_the_longest() -> void:
	var buckler := ShieldRules.parry_window(ItemDb.def("buckler"))
	for id in ["round_shield", "kite_shield", "heater_shield"]:
		expect(buckler > ShieldRules.parry_window(ItemDb.def(id)), id)
		expect(ShieldRules.parry_window(ItemDb.def(id)) > ShieldRules.PARRY_WINDOW, "%s still opens it" % id)


func when_a_big_shield_takes_a_blow_then_it_costs_less_breath_than_a_small_one() -> void:
	var sword := float(ItemDb.def("arming_sword").guard)
	var costs := []
	for id in ["buckler", "round_shield", "kite_shield", "heater_shield"]:
		costs.append(ShieldRules.guard_of(sword, ItemDb.def(id)))
	expect(costs[0] < sword, "even a buckler guards better than a sword")
	for i in range(1, costs.size()):
		expect(costs[i] < costs[i - 1], str(costs))


func when_there_is_no_shield_then_the_weapon_guards_and_the_window_is_the_usual() -> void:
	expect_near(ShieldRules.guard_of(0.75, {}), 0.75, 0.001)
	expect_near(ShieldRules.parry_window({}), ShieldRules.PARRY_WINDOW, 0.001)


func when_a_man_carries_a_shield_then_he_blocks_and_parries_more_often() -> void:
	expect(DefenceOdds.block_chance(0.4, 0.0, true) > DefenceOdds.block_chance(0.4, 0.0))
	expect(ShieldRules.parry_odds(0.2, ItemDb.def("buckler")) > ShieldRules.parry_odds(0.2, ItemDb.def("heater_shield")))
	expect(ShieldRules.parry_odds(0.2, ItemDb.def("heater_shield")) > ShieldRules.parry_odds(0.2, {}))


func when_a_kite_is_carried_then_a_blow_that_lands_from_the_left_counts_as_from_the_front() -> void:
	var left := Vector3(-1, 0, 0)
	expect(ShieldRules.from_front(AHEAD, left, ItemDb.def("kite_shield")))
	expect_false(ShieldRules.from_front(AHEAD, left, ItemDb.def("round_shield")))
	expect_false(ShieldRules.from_front(AHEAD, Vector3(1, 0, 0), ItemDb.def("kite_shield")), "not the right")


func when_a_shield_stops_a_blow_then_it_wears_by_the_blow() -> void:
	expect(ShieldRules.shield_wear(40.0) > ShieldRules.shield_wear(20.0))
	expect(ShieldRules.shield_wear(20.0) > 0.0)
