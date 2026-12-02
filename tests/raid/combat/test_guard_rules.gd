extends TestCase

const NO_SHIELD := {}
const ROUND := {"holds": true}


func _meet(facing_dot := 1.0, guard_age := 1.0, crushing := false, crush := false, shield := NO_SHIELD, stamina := 100.0, cost := 10.0) -> String:
	return GuardRules.verdict(facing_dot, guard_age, 0.2, crushing, crush, shield, stamina, cost)


func when_the_guard_just_went_up_facing_the_attacker_then_the_blow_is_parried() -> void:
	expect_eq(_meet(1.0, 0.1), GuardRules.PARRIED, "a guard raised in time, facing him")


func when_the_guard_went_up_too_long_ago_then_the_blow_is_held_not_parried() -> void:
	expect_eq(_meet(1.0, 0.5), GuardRules.HELD, "past the window it is a plain block")


func when_the_guard_is_raised_in_time_but_turned_away_then_the_blow_is_not_parried() -> void:
	expect_eq(_meet(0.2, 0.1), GuardRules.HELD, "a parry needs him facing the attacker")


func when_a_flared_heavy_meets_a_weapons_guard_then_the_guard_is_smashed() -> void:
	expect_eq(_meet(1.0, 1.0, true), GuardRules.SMASHED, "only a big shield holds it")


func when_a_flared_heavy_meets_a_big_shield_then_the_shield_holds_it() -> void:
	expect_eq(_meet(1.0, 1.0, true, false, ROUND), GuardRules.HELD, "at a price in breath")


func when_a_mace_meets_a_guard_with_no_shield_then_it_crushes_through() -> void:
	expect_eq(_meet(1.0, 1.0, false, true), GuardRules.CRUSHED, "a mace beats a weapon's guard down")


func when_a_mace_meets_a_shield_then_the_shield_holds_it() -> void:
	expect_eq(_meet(1.0, 1.0, false, true, ROUND), GuardRules.HELD, "a shield holds a mace")


func when_there_is_less_breath_than_the_block_costs_then_the_guard_is_beaten_down() -> void:
	expect_eq(_meet(1.0, 1.0, false, false, NO_SHIELD, 5.0, 10.0), GuardRules.BEATEN, "too little breath")
	expect_eq(_meet(1.0, 1.0, false, false, NO_SHIELD, 10.0, 10.0), GuardRules.HELD, "exactly enough holds")


func when_a_big_shield_holds_a_flared_heavy_then_it_costs_more_than_a_plain_block() -> void:
	expect_eq(GuardRules.block_cost(10.0, false), 10.0, "a plain block costs the base")
	expect_near(GuardRules.block_cost(10.0, true), 10.0 * ShieldRules.CRUSH_ON_SHIELD, 0.001)
