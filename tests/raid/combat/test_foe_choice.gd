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
