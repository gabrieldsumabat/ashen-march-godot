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
