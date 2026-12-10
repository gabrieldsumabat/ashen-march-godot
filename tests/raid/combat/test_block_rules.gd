extends TestCase

const AHEAD := Vector3(0, 0, -1)


## What an ordinary blow of a kind of man costs a guard that guards so well, from a side. An
## elite's every blow lands on a guard as a heavy does (Raider).
func _ordinary_blow(unit: String, guard: float, from_side: float) -> float:
	var kg := float(ItemDb.def(UnitKits.main_weapon(unit)).weight)
	return BreathRules.guard_damage(kg, str(RaiderRoster.TYPES[unit].pool) == "elite", guard, from_side)


## A flat direction so many degrees round from straight ahead: to the right, or the left if negative.
func _round(degrees: float) -> Vector3:
	return AHEAD.rotated(Vector3.UP, -deg_to_rad(degrees))


func when_an_arming_sword_is_blocked_then_the_blocker_is_stunned_about_half_a_second() -> void:
	expect_near(BlockRules.stun(1.0, 1.0, false), 0.4, 0.01)
	expect_near(BlockRules.stun(1.0, 1.0, true), 0.55, 0.01)


func when_any_blow_is_blocked_then_the_blocker_is_shoved_back() -> void:
	expect(BlockRules.push(0.6, 1.6, false) > 1.0, "even a knife's light blow pushes")
	expect(BlockRules.stun(0.6, 1.6, false) > 0.2, "and stuns")


func when_a_heavy_is_blocked_then_it_shoves_harder_than_a_light_blow() -> void:
	expect(BlockRules.push(1.0, 1.0, true) > BlockRules.push(1.0, 1.0, false) * 1.5)


func when_a_heavier_weapon_is_blocked_then_it_rocks_the_guard_more() -> void:
	expect(BlockRules.stun(1.6, 1.0, false) > BlockRules.stun(1.0, 1.0, false))
	expect(BlockRules.push(1.6, 1.0, false) > BlockRules.push(1.0, 1.0, false))


func when_the_blocker_holds_a_heavier_weapon_then_it_braces_the_guard() -> void:
	expect(BlockRules.stun(1.0, 1.6, true) < BlockRules.stun(1.0, 1.0, true))


func when_a_blow_is_blocked_from_behind_then_it_rocks_the_guard_more() -> void:
	expect(BlockRules.stun(1.0, 1.0, false, true) > BlockRules.stun(1.0, 1.0, false))


func when_a_blow_comes_from_the_quarter_before_you_then_it_costs_half_a_block() -> void:
	for degrees: float in [0.0, 30.0, 44.0, -44.0]:
		expect_eq(BlockRules.side_of(AHEAD, _round(degrees), {}), BlockRules.FRONT, "%d degrees round" % degrees)
	expect_near(BlockRules.side_cost(BlockRules.FRONT, true), 0.5, 0.001)


func when_a_blow_comes_from_either_flank_then_it_costs_what_a_block_costs() -> void:
	for degrees: float in [46.0, 90.0, 134.0, -46.0, -90.0, -134.0]:
		expect_eq(BlockRules.side_of(AHEAD, _round(degrees), {}), BlockRules.FLANK, "%d degrees round" % degrees)
	expect_near(BlockRules.side_cost(BlockRules.FLANK, true), 1.0, 0.001)


func when_a_blow_comes_from_the_quarter_behind_you_then_it_costs_twice_a_block() -> void:
	for degrees: float in [136.0, 180.0, -136.0]:
		expect_eq(BlockRules.side_of(AHEAD, _round(degrees), {}), BlockRules.BACK, "%d degrees round" % degrees)
	expect_near(BlockRules.side_cost(BlockRules.BACK, true), 2.0, 0.001)


func when_you_turn_then_the_sides_of_your_guard_turn_with_you() -> void:
	var facing := _round(90.0)
	expect_eq(BlockRules.side_of(facing, _round(100.0), {}), BlockRules.FRONT)
	expect_eq(BlockRules.side_of(facing, AHEAD, {}), BlockRules.FLANK)
	expect_eq(BlockRules.side_of(facing, _round(-90.0), {}), BlockRules.BACK)


func when_a_blow_meets_your_guard_then_its_side_tells_in_the_breath_it_takes() -> void:
	var block := BreathRules.guard_damage(1.2, false, 1.0)
	expect_near(BreathRules.guard_damage(1.2, false, 1.0, BlockRules.side_cost(BlockRules.FRONT, true)), block * 0.5, 0.001)
	expect_near(BreathRules.guard_damage(1.2, false, 1.0, BlockRules.side_cost(BlockRules.FLANK, true)), block, 0.001)
	expect_near(BreathRules.guard_damage(1.2, false, 1.0, BlockRules.side_cost(BlockRules.BACK, true)), block * 2.0, 0.001)


func when_a_blow_meets_an_enemys_guard_from_his_front_then_it_costs_him_the_whole_block() -> void:
	expect_near(BlockRules.side_cost(BlockRules.FRONT, false), 1.0, 0.001)
	expect_near(BlockRules.side_cost(BlockRules.FLANK, false), 1.0, 0.001)
	expect_near(BlockRules.side_cost(BlockRules.BACK, false), 2.0, 0.001)


func when_a_kite_is_carried_then_a_blow_on_the_left_flank_costs_as_one_from_the_front() -> void:
	var kite := ItemDb.def("kite_shield")
	expect_eq(BlockRules.side_of(AHEAD, _round(-90.0), kite), BlockRules.FRONT)
	expect_eq(BlockRules.side_of(AHEAD, _round(90.0), kite), BlockRules.FLANK, "not the right")
	expect_eq(BlockRules.side_of(AHEAD, _round(-150.0), kite), BlockRules.BACK, "nor behind")
	expect_eq(BlockRules.side_of(AHEAD, _round(-90.0), ItemDb.def("round_shield")), BlockRules.FLANK, "nor any other shield")


func when_your_guard_is_beaten_down_then_none_of_the_blow_gets_through() -> void:
	expect_near(BlockRules.through_beaten(true), 0.0, 0.001)


func when_an_enemys_guard_is_beaten_down_then_half_the_blow_gets_through() -> void:
	expect_near(BlockRules.through_beaten(false), 0.5, 0.001)


func when_you_guard_a_levy_from_the_front_then_a_full_breath_holds_many_of_his_blows() -> void:
	var cost := _ordinary_blow("levy", float(ItemDb.def("arming_sword").guard), BlockRules.side_cost(BlockRules.FRONT, true))
	expect(BreathRules.BREATH / cost >= 8.0, "%d blows" % int(BreathRules.BREATH / cost))


func when_each_kind_of_man_is_armed_then_his_weapon_is_a_real_one() -> void:
	for unit in ["levy", "thrall", "marauder", "raider", "halberdier", "knight"]:
		expect(ItemDb.has(UnitKits.main_weapon(unit)), unit)
	expect_eq(UnitKits.main_weapon("knight"), "greatsword")


func when_you_run_your_breath_out_holding_shift_then_you_do_not_run_again_until_you_let_go() -> void:
	expect(PlayerMovement.runs(true, false, false), "fresh: you run")
	expect_false(PlayerMovement.runs(true, true, true), "winded: you walk")
	expect_false(PlayerMovement.runs(true, false, true), "breath back but Shift still held since: still walking")
	expect(PlayerMovement.runs(true, false, false), "let go and pressed again: you run")
