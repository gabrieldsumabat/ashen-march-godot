extends TestCase


func when_you_start_then_both_sides_are_wary_of_you() -> void:
	var s := Standing.new()
	expect_eq(s.band("order"), "wary")
	expect_eq(s.band("mamluks"), "wary")


func when_you_do_one_side_a_good_turn_then_the_other_thinks_less_of_you() -> void:
	var s := Standing.new()
	s.deed("order", 20)
	expect_eq(int(s.score.order), 10)
	expect_eq(int(s.score.mamluks), -20, "half as much against the other")


func when_your_standing_climbs_then_they_let_you_be_and_at_last_fight_beside_you() -> void:
	var s := Standing.new()
	s.score.order = 25
	expect(s.lets_be("order"))
	expect_eq(s.band("order"), "friendly")
	s.score.order = 70
	expect_eq(s.band("order"), "sworn")
	s.score.order = -40
	expect_eq(s.band("order"), "hostile")


func when_you_kill_their_men_then_they_turn_on_you_and_the_other_side_warms_to_you() -> void:
	var s := Standing.new()
	s.killed("mamluks", 2)
	expect(int(s.score.mamluks) < -30, str(s.score))
	expect(int(s.score.order) > Standing.START, str(s.score))


func when_you_kill_enough_of_the_other_side_then_the_errand_is_done() -> void:
	var s := Standing.new()
	var lines := s.killed("mamluks", Standing.ERRAND_KILLS)
	expect(lines.size() == 1, "Anselm brings word")
	expect_eq(int(s.errand_kills.order), 0, "and a new errand begins")


func when_you_take_the_casket_from_under_their_eyes_then_it_can_never_be_made_good() -> void:
	var s := Standing.new()
	s.score.order = 70
	s.lifted_under_guard("order")
	expect_eq(int(s.score.order), -100)


func when_the_casket_goes_to_one_side_then_the_other_turns_on_you() -> void:
	var s := Standing.new()
	s.casket_given("mamluks")
	expect(s.lets_be("mamluks"))
	expect_eq(s.band("order"), "hostile")


func when_standing_is_saved_then_it_loads_the_same() -> void:
	var s := Standing.new()
	s.deed("mamluks", 33)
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
	expect(c.send_relic(cross, "order"))
	expect_eq(c.owned("gold_cross"), 0)
	expect(int(c.standing.score.order) > Standing.START)


func when_anselm_is_given_something_that_is_no_relic_then_he_will_not_send_it() -> void:
	var c := Campaign.new_game(1)
	var ring := Item.make("silver_ring")
	c.stash.add(ring)
	expect_false(c.send_relic(ring, "order"))
	expect_eq(c.owned("silver_ring"), 1)


func when_anselm_sees_the_casket_to_the_sultans_men_then_their_errand_is_done() -> void:
	var c := Campaign.new_game(1)
	c.stash.add(Item.make("gilded_casket"))
	expect(c.give_casket("mamluks"))
	expect_eq(c.world.church.casket_with, "mamluks")
	expect_eq(c.owned("gilded_casket"), 0)
	expect_false(c.casket_in_play("abbey"), "it lies in no church any more")


func when_a_raid_saw_you_take_the_casket_then_that_side_is_your_enemy_for_good() -> void:
	var c := Campaign.new_game(1)
	c.standing.score.order = 40
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.outcome = "extracted"
	r.chronicle = [{"kind": "casket", "from": "order"}]
	c.apply_raid_result(r)
	expect_eq(int(c.standing.score.order), -100)
