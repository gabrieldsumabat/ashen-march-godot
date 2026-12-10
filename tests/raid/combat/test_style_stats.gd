extends TestCase

const STYLE := {"heavy": 0.5, "feint": 0.3, "parry": 0.2, "pace": 1.1}


func _man(heavy := 0.2, feint := 0.0, parry := 0.3, pace := 1.0, skill := 0.5) -> FightNumbers:
	return FightNumbers.new(heavy, feint, parry, pace, skill)


func _as_list(n: FightNumbers) -> Array:
	return [n.heavy_chance, n.feint, n.parry_skill, n.pace, n.skill]


func when_a_style_favours_heavies_then_a_man_who_swings_them_swings_more_but_a_levy_still_has_none() -> void:
	expect_eq(StyleStats.styled(_man(0.2), STYLE, false).heavy_chance, 0.5, "the style lifts him to its share")
	expect_eq(StyleStats.styled(_man(0.0), STYLE, false).heavy_chance, 0.5, "a style gives even a levy its heavies")
	expect_eq(StyleStats.styled(_man(0.7), STYLE, false).heavy_chance, 0.7, "and never takes from him")


func when_a_man_is_not_cunning_then_a_style_gives_him_no_feints_or_parries() -> void:
	var out := StyleStats.styled(_man(), STYLE, false)
	expect_eq(out.feint, 0.0, "no feint for him")
	expect_eq(out.parry_skill, 0.3, "no parry for him")
	expect_near(out.pace, 1.1, 0.0001, "but he moves to its pace")


func when_a_cunning_man_takes_a_style_then_his_parry_is_capped() -> void:
	expect_eq(StyleStats.styled(_man(0.2, 0.0, 0.85), STYLE, true).parry_skill, FightNumbers.MOST_PARRY, "never past the cap")
	expect_eq(StyleStats.styled(_man(), STYLE, true).feint, 0.3, "he takes the style's feints")


func when_a_side_drills_its_men_then_their_guard_comes_up_more_often_to_a_cap() -> void:
	expect_near(float(StyleStats.drilled(_man(), 0.1, false).skill), 0.6, 0.0001, "a drilled guard")
	expect_eq(StyleStats.drilled(_man(), 0.9, false).skill, FightNumbers.MOST_SKILL, "never past the cap")


func when_a_side_has_no_drill_then_nothing_changes() -> void:
	expect_eq(_as_list(StyleStats.drilled(_man(), 0.0, true)), _as_list(_man()), "the numbers are as they were")


func when_a_cunning_man_is_drilled_then_he_parries_better_too() -> void:
	expect(float(StyleStats.drilled(_man(), 0.1, true).parry_skill) > 0.3, "a cunning man parries better")
	expect_eq(StyleStats.drilled(_man(), 0.1, false).parry_skill, 0.3, "another does not")


func when_skill_or_parry_is_added_to_then_it_never_passes_its_cap() -> void:
	expect_near(FightNumbers.skill_with(0.5, 0.1), 0.6, 0.0001)
	expect_eq(FightNumbers.skill_with(0.9, 0.2), FightNumbers.MOST_SKILL)
	expect_eq(FightNumbers.parry_with(0.8, 0.3), FightNumbers.MOST_PARRY)


func when_numbers_are_copied_then_changing_the_copy_leaves_them_as_they_were() -> void:
	var man := _man()
	var copy := man.copy()
	copy.skill = 0.9
	expect_eq(man.skill, 0.5)
	expect_eq(_as_list(man.copy()), _as_list(man))
