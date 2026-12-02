extends TestCase


func when_you_start_then_both_sides_are_wary_of_you() -> void:
	var s := Standing.new()
	expect_eq(s.band(FactionDb.THE_ORDER), "wary")
	expect_eq(s.band(FactionDb.MAMLUKS), "wary")


func when_you_do_one_side_a_good_turn_then_the_other_thinks_less_of_you() -> void:
	var s := Standing.new()
	s.deed(FactionDb.THE_ORDER, 20)
	expect_eq(int(s.score.order), 10)
	expect_eq(int(s.score.mamluks), -20, "half as much against the other")


func when_your_standing_climbs_then_they_let_you_be_and_at_last_fight_beside_you() -> void:
	var s := Standing.new()
	s.score.order = 25
	expect(s.lets_be(FactionDb.THE_ORDER))
	expect_eq(s.band(FactionDb.THE_ORDER), "friendly")
	s.score.order = 70
	expect_eq(s.band(FactionDb.THE_ORDER), "sworn")
	s.score.order = -40
	expect_eq(s.band(FactionDb.THE_ORDER), "hostile")


func when_you_kill_their_men_then_they_turn_on_you_and_the_other_side_warms_to_you() -> void:
	var s := Standing.new()
	s.killed(FactionDb.MAMLUKS, 2)
	expect(int(s.score.mamluks) < -30, str(s.score))
	expect(int(s.score.order) > Standing.START, str(s.score))


func when_you_kill_enough_of_the_other_side_then_the_errand_is_done() -> void:
	var s := Standing.new()
	var lines := s.killed(FactionDb.MAMLUKS, Standing.ERRAND_KILLS)
	expect(lines.size() == 1, "Anselm brings word")
	expect_eq(int(s.errand_kills.order), 0, "and a new errand begins")


func when_you_take_the_casket_from_under_their_eyes_then_it_can_never_be_made_good() -> void:
	var s := Standing.new()
	s.score.order = 70
	s.lifted_under_guard(FactionDb.THE_ORDER)
	expect_eq(int(s.score.order), -100)


func when_the_casket_goes_to_one_side_then_the_other_turns_on_you() -> void:
	var s := Standing.new()
	s.casket_given(FactionDb.MAMLUKS)
	expect(s.lets_be(FactionDb.MAMLUKS))
	expect_eq(s.band(FactionDb.THE_ORDER), "hostile")


func when_standing_is_saved_then_it_loads_the_same() -> void:
	var s := Standing.new()
	s.deed(FactionDb.MAMLUKS, 33)
	s.errand_kills.order = 2
	var back := Standing.new()
	back.load_from(JSON.parse_string(JSON.stringify(s.to_dict())))
	expect_eq(int(back.score.mamluks), int(s.score.mamluks))
	expect_eq(int(back.errand_kills.order), 2)


# ------------------------------------------------------------------ through Brother Anselm

func when_anselm_sends_a_relic_then_it_is_gone_and_that_side_thinks_better_of_you() -> void:
	var c := Campaign.new_game(1)
	var cross := Item.make("gold_cross")
	c.stash.add(cross)
	expect(c.send_relic(cross, FactionDb.THE_ORDER))
	expect_eq(c.owned("gold_cross"), 0)
	expect(int(c.standing.score.order) > Standing.START)


func when_anselm_is_given_something_that_is_no_relic_then_he_will_not_send_it() -> void:
	var c := Campaign.new_game(1)
	var ring := Item.make("silver_ring")
	c.stash.add(ring)
	expect_false(c.send_relic(ring, FactionDb.THE_ORDER))
	expect_eq(c.owned("silver_ring"), 1)


func when_anselm_sees_the_casket_to_the_sultans_men_then_their_errand_is_done() -> void:
	var c := Campaign.new_game(1)
	c.stash.add(Item.make("gilded_casket"))
	expect(c.give_casket(FactionDb.MAMLUKS))
	expect_eq(c.world.church.casket_with, FactionDb.MAMLUKS)
	expect_eq(c.owned("gilded_casket"), 0)
	expect_false(c.casket_loose(), "it lies in no church any more")


func when_a_raid_saw_you_take_the_casket_then_that_side_is_your_enemy_for_good() -> void:
	var c := Campaign.new_game(1)
	c.standing.score.order = 40
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.outcome = RaidOutcome.EXTRACTED
	r.chronicle = [{"kind": "casket", "from": FactionDb.THE_ORDER}]
	c.apply_raid_result(r)
	expect_eq(int(c.standing.score.order), -100)


func when_a_standing_save_has_a_junk_value_then_the_other_value_still_loads() -> void:
	var s := Standing.new()
	s.load_from({"score": 5, "errand_kills": {FactionDb.THE_ORDER: 3}})
	expect_eq(s.errand_kills[FactionDb.THE_ORDER], 3, "errand kills after a junk score")
	s.load_from({"score": {FactionDb.THE_ORDER: 40}, "errand_kills": "x"})
	expect_eq(s.score[FactionDb.THE_ORDER], 40, "score after junk errand kills")
	s.load_from({"score": {FactionDb.THE_ORDER: [1]}})
	expect_eq(s.score[FactionDb.THE_ORDER], Standing.START, "a score of the wrong type falls back to the start")
