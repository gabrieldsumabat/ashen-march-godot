extends TestCase


func _foe(dist: float, extra := {}) -> Dictionary:
	var c := {"dist": dist, "at_me": false, "marks": 0, "back_to_me": false, "current": false}
	c.merge(extra, true)
	return c


func when_his_foe_walks_off_and_another_cuts_at_him_then_he_turns_on_the_one_at_his_throat() -> void:
	var walking_off := _foe(6.0, {"current": true})
	var at_him := _foe(1.5, {"at_me": true})
	expect_eq(FoeChoice.pick([walking_off, at_him], FoeChoice.SPREAD), 1)


func when_two_foes_are_about_as_near_then_he_keeps_the_one_he_has() -> void:
	expect_eq(FoeChoice.pick([_foe(3.0, {"current": true}), _foe(2.5)], FoeChoice.SPREAD), 0)


func when_his_fellows_are_all_on_one_foe_then_he_takes_another() -> void:
	expect_eq(FoeChoice.pick([_foe(2.0, {"marks": 2}), _foe(3.5)], FoeChoice.SPREAD), 1)


func when_he_is_one_of_the_rabble_then_he_runs_at_whoever_is_nearest() -> void:
	expect_eq(FoeChoice.pick([_foe(2.0, {"marks": 3}), _foe(3.5, {"at_me": true})], FoeChoice.NEAREST), 0)


func when_he_is_a_knifeman_then_he_goes_for_the_man_with_his_back_turned() -> void:
	expect_eq(FoeChoice.pick([_foe(2.0), _foe(4.5, {"back_to_me": true})], FoeChoice.BACKS), 1)


func when_nobody_is_near_then_there_is_no_choice() -> void:
	expect_eq(FoeChoice.pick([], FoeChoice.SPREAD), -1)


func when_a_party_fights_its_way_then_its_men_choose_by_it() -> void:
	expect_eq(FoeChoice.intent_of(StrategyBook.MOB), FoeChoice.NEAREST)
	expect_eq(FoeChoice.intent_of(StrategyBook.STALK), FoeChoice.BACKS)
	expect_eq(FoeChoice.intent_of(StrategyBook.LINE), FoeChoice.SPREAD)


func when_he_chases_one_foe_and_another_cuts_at_him_then_he_turns_on_the_one_cutting() -> void:
	var chased := _foe(4.0, {"current": true, "at_me": true})
	var cutting := _foe(1.5, {"struck_me": true, "in_reach": true})
	for intent in [FoeChoice.SPREAD, FoeChoice.TEAM, FoeChoice.PAIR, FoeChoice.BACKS, FoeChoice.NEAREST]:
		expect_eq(FoeChoice.pick([chased, cutting], intent), 1, intent)


func when_a_foe_is_in_his_reach_then_he_strikes_him_before_chasing_another() -> void:
	var walking_off := _foe(3.5, {"current": true})
	var beside := _foe(2.0, {"in_reach": true})
	expect_eq(FoeChoice.pick([walking_off, beside], FoeChoice.SPREAD), 1)


func when_a_royal_mamluk_duels_then_he_sees_it_through_whoever_cuts_at_him() -> void:
	var his_man := _foe(3.0, {"current": true, "strength": 3.0})
	var cutting := _foe(1.0, {"struck_me": true, "in_reach": true, "strength": 2.0})
	expect_eq(FoeChoice.pick([his_man, cutting], FoeChoice.DUEL), 0)


func when_nobody_is_in_his_reach_then_he_takes_a_foe_in_his_formations_range_before_a_nearer_straggler() -> void:
	var straggler := _foe(3.0)
	var at_the_line := _foe(4.5, {"in_formation": true})
	expect_eq(FoeChoice.pick([straggler, at_the_line], FoeChoice.SPREAD), 1)


func when_a_foe_is_in_reach_then_he_comes_before_any_in_formation_range() -> void:
	var at_the_line := _foe(2.5, {"in_formation": true, "at_me": true})
	var in_reach := _foe(2.0, {"in_reach": true})
	expect_eq(FoeChoice.pick([at_the_line, in_reach], FoeChoice.SPREAD), 1)


func when_a_halberdier_has_a_free_foe_in_his_reach_then_he_strikes_him_rather_than_crowd_a_fellow() -> void:
	var fellows_foe := _foe(1.8, {"in_reach": true, "marks": 1})
	var free := _foe(2.2, {"in_reach": true})
	expect_eq(FoeChoice.pick([fellows_foe, free], FoeChoice.TEAM), 1)


func when_no_foe_is_in_a_halberdiers_reach_then_he_goes_to_one_a_fellow_is_on() -> void:
	var free := _foe(4.0)
	var fellows_foe := _foe(6.0, {"marks": 1})
	expect_eq(FoeChoice.pick([free, fellows_foe], FoeChoice.TEAM), 1)
