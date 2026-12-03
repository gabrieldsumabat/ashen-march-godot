extends TestCase

const UNITS: Array[String] = ["levy", "thrall", "marauder", "raider", "halberdier", "knight"]


func when_even_the_least_skilled_man_sees_a_blow_coming_then_he_sometimes_gets_his_guard_up() -> void:
	expect(DefenceOdds.block_chance(float(FactionDb.UNITS.levy.skill), 0.0) > 0.15)


func when_a_man_is_badly_hurt_then_he_fights_harder_to_save_his_life() -> void:
	var skill := float(FactionDb.UNITS.marauder.skill)
	expect(DefenceOdds.block_chance(skill, 0.8) > DefenceOdds.block_chance(skill, 0.0) + 0.3)
	expect(DefenceOdds.step_back_chance(skill, 0.8) > DefenceOdds.step_back_chance(skill, 0.0))
	expect(DefenceOdds.give_ground_chance(0.8) > DefenceOdds.give_ground_chance(0.1))
	expect(DefenceOdds.patience(0.8) > DefenceOdds.patience(0.1))


func when_any_man_blocks_then_he_never_blocks_every_blow() -> void:
	expect(DefenceOdds.block_chance(1.0, 1.0) <= DefenceOdds.MOST_BLOCK)


func when_a_rank_3_man_sees_a_blow_coming_then_he_blocks_about_two_in_three() -> void:
	expect_near(DefenceOdds.block_chance(float(CombatRank.numbers(3).skill), 0.0), 0.65, 0.01)


func when_a_rank_5_man_sees_a_blow_coming_then_he_blocks_about_six_in_seven() -> void:
	expect_near(DefenceOdds.block_chance(float(CombatRank.numbers(5).skill), 0.0), 0.85, 0.01)


func when_a_rank_5_man_has_the_breath_then_he_can_dodge_and_lower_ranks_cannot() -> void:
	expect(DefenceOdds.can_dodge(float(CombatRank.numbers(5).dodge), 50.0, 10.0, 0.0))
	for n in range(1, CombatRank.MOST):
		expect_false(DefenceOdds.can_dodge(float(CombatRank.numbers(n).dodge), 50.0, 10.0, 0.0), "rank %d" % n)


func when_a_rank_5_man_is_short_of_breath_or_has_just_dodged_then_he_cannot_dodge() -> void:
	var dodge := float(CombatRank.numbers(5).dodge)
	expect_false(DefenceOdds.can_dodge(dodge, PlayerMovement.DODGE_BREATH * PlayerMovement.BREATH_NEEDED - 0.1, 10.0, 0.0), "short of breath")
	expect_false(DefenceOdds.can_dodge(dodge, 50.0, 10.0, 10.2), "just dodged")
