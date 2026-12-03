extends TestCase

const STYLE := {"heavy": 0.5, "feint": 0.3, "parry": 0.2, "pace": 1.1}


func _man(heavy := 0.2, feint := 0.0, parry := 0.3, pace := 1.0, skill := 0.5) -> Dictionary:
	return {"heavy_chance": heavy, "feint": feint, "parry_skill": parry, "pace": pace, "skill": skill}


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
	expect_eq(StyleStats.styled(_man(0.2, 0.0, 0.85), STYLE, true).parry_skill, StyleStats.MOST_PARRY, "never past the cap")
	expect_eq(StyleStats.styled(_man(), STYLE, true).feint, 0.3, "he takes the style's feints")


func when_a_side_drills_its_men_then_their_guard_comes_up_more_often_to_a_cap() -> void:
	expect_near(float(StyleStats.drilled(_man(), 0.1, false).skill), 0.6, 0.0001, "a drilled guard")
	expect_eq(StyleStats.drilled(_man(), 0.9, false).skill, StyleStats.MOST_SKILL, "never past the cap")


func when_a_side_has_no_drill_then_nothing_changes() -> void:
	expect_eq(StyleStats.drilled(_man(), 0.0, true), _man(), "the numbers are as they were")


func when_a_cunning_man_is_drilled_then_he_parries_better_too() -> void:
	expect(float(StyleStats.drilled(_man(), 0.1, true).parry_skill) > 0.3, "a cunning man parries better")
	expect_eq(StyleStats.drilled(_man(), 0.1, false).parry_skill, 0.3, "another does not")
