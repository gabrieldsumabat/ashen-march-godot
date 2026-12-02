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
