extends TestCase


func when_a_quest_is_taken_then_its_kills_and_deeds_count_from_nothing() -> void:
	var c := WarChain.new()
	c.kills = 3
	c.did(WarChain.burning("sultan_stores"))
	c.take()
	expect(c.in_hand)
	expect_eq(c.kills, 0)
	expect(c.deeds.is_empty())


func when_a_quest_is_handed_in_then_the_next_is_offered() -> void:
	var c := WarChain.new()
	c.take()
	c.did(WarChain.killing("emir_captain"))
	c.hand_in()
	expect_eq(c.at, 1)
	expect_false(c.in_hand)
	expect(c.deeds.is_empty())


func when_a_deed_is_done_twice_then_it_is_kept_once() -> void:
	var c := WarChain.new()
	c.did(WarChain.killing("emir_captain"))
	c.did(WarChain.killing("emir_captain"))
	expect_eq(c.deeds, ["boss:emir_captain"] as Array[String])


func when_the_war_is_saved_then_each_side_s_chain_is_kept_as_four_maps_as_before() -> void:
	var w := HolyWar.new()
	w.skip_to(FactionDb.MAMLUKS, 2)
	w.chain(FactionDb.MAMLUKS).kills = 2
	var d := w.to_dict()
	expect_eq(d.next, {FactionDb.THE_ORDER: 0, FactionDb.MAMLUKS: 2})
	expect_eq(d.taken, {FactionDb.THE_ORDER: false, FactionDb.MAMLUKS: true})
	expect_eq(d.kills, {FactionDb.THE_ORDER: 0, FactionDb.MAMLUKS: 2})
	var back := HolyWar.new()
	back.load_from(JSON.parse_string(JSON.stringify(d)))
	expect_eq(back.chain(FactionDb.MAMLUKS).at, 2)
	expect(back.chain(FactionDb.MAMLUKS).in_hand)
	expect_eq(back.chain(FactionDb.MAMLUKS).kills, 2)
