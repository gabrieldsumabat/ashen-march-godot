extends TestCase

const FAR_AWAY: Array[Vector2] = [Vector2(69, 69)]


func _director(seed_value: int, players: int) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "day": 4, "start_id": "south_ford"})
	var d := RaidDirector.new(raid, MapDb.get_map("dunmere").presence, Dice.new(seed_value), players)
	d.populate()
	return d


func when_one_plays_then_no_party_grows() -> void:
	expect(PartyScale.extra_men(["levy", "levy"], 1).is_empty())


func when_two_play_then_a_party_takes_its_own_make_up_again_elites_and_all() -> void:
	expect_eq(PartyScale.extra_men(["halberdier", "raider"], 2), ["halberdier", "raider"] as Array[String])


func when_three_play_then_a_party_takes_its_make_up_twice_more() -> void:
	expect_eq(PartyScale.extra_men(["marauder", "levy"], 3), ["marauder", "levy", "marauder", "levy"] as Array[String])


func when_a_led_party_grows_then_a_plain_man_of_its_leader_s_kind_comes_too() -> void:
	var d := _director(5, 2)
	var led: Array = d.bands.filter(func(x: Warband) -> bool: return x.leader_rank != "" and x.units.size() > 1)
	expect(not led.is_empty(), "the hall has its boss")
	var b: Warband = led[0]
	var half := b.units.size() / 2
	expect_eq(b.units[half], b.units[0], "the copy starts with a man of the leader's kind")
	expect_eq(b.rank_of(half), "", "and he is nobody's leader")


func when_a_lone_captain_comes_with_a_party_of_four_then_three_more_of_his_kind_come_with_him() -> void:
	expect_eq(PartyScale.extra_men(["knight"], 4), ["knight", "knight", "knight"] as Array[String])


func when_four_play_then_a_party_stops_at_the_most_men() -> void:
	var units := ["levy", "levy", "levy", "levy", "levy"]
	expect_eq(units.size() + PartyScale.extra_men(units, 4).size(), PartyScale.MOST_MEN)


func when_a_named_man_dies_then_he_weighs_whole_and_any_other_his_share() -> void:
	expect_eq(PartyScale.death_share(LeaderRank.BOSS, 4), 1.0)
	expect_eq(PartyScale.death_share("", 4), 0.25)
	expect_eq(PartyScale.death_share("", 1), 1.0)


func when_more_play_then_more_of_a_party_may_fight_at_once() -> void:
	var units := ["levy", "levy", "levy", "levy", "levy", "levy", "levy", "levy"]
	var order := [0, 1, 2, 3, 4, 5, 6, 7]
	var alone := StrategyBook.roles_in_order(StrategyBook.FLANK, units, order)
	var two := StrategyBook.roles_in_order(StrategyBook.FLANK, units, order, -1, PartyScale.most_in_a_fight(2))
	expect_eq(alone.count("wait"), 4)
	expect_eq(two.count("wait"), 0)


func when_more_play_then_the_same_parties_come_each_its_own_make_up_again() -> void:
	var solo := _director(5, 1)
	var trio := _director(5, 3)
	expect_eq(trio.bands.size(), solo.bands.size(), "bigger parties, not more of them")
	for i in solo.bands.size():
		var a: Warband = solo.bands[i]
		var b: Warband = trio.bands[i]
		expect_eq(b.units.slice(0, a.units.size()), a.units, "the party itself is the same")
		expect_eq(b.units.slice(a.units.size()), PartyScale.extra_men(a.units, 3) as Array)


func when_two_play_then_they_meet_about_twice_the_men() -> void:
	var solo := 0
	var duo := 0
	for s in 10:
		for b in _director(20 + s, 1).bands:
			solo += b.units.size()
		for b in _director(20 + s, 2).bands:
			duo += b.units.size()
	expect(duo >= solo * 1.8 and duo <= solo * 2.0, "solo %d, duo %d" % [solo, duo])


func when_a_guest_drops_in_then_a_party_of_reinforcements_comes_sized_for_them() -> void:
	var d := _director(6, 1)
	var before := d.bands.size()
	d.party_joined()
	expect_eq(d.party_size, 2)
	for i in 31:
		d.raid.advance(1.0)
		d.tick(1.0, FAR_AWAY)
	var come := d.drain_new_bands()
	expect_eq(d.bands.size(), before + 1)
	expect_eq(come.size(), 1)


func when_a_co_op_party_kills_then_each_death_weighs_its_share_in_the_chronicle() -> void:
	var d := _director(4, 2)
	var b: Warband = d.bands.filter(func(x: Warband) -> bool: return x.title == "" and x.leader_rank == "")[0]
	d.report_death(b.id, b.units.size() - 1, true, b.pos)
	expect_eq(d.chronicle[d.chronicle.size() - 1].share, 0.5)


func when_a_gang_loses_men_to_a_co_op_party_then_it_loses_renown_by_their_share() -> void:
	var gangs := Gangs.fresh(Dice.new(3))
	var g: Gang = gangs.list[0]
	g.renown = 3
	var deaths := []
	for i in 6:
		deaths.append({"kind": "death", "who": g.who(), "faction": FactionDb.BANDITS, "unit": "levy", "rank": "", "by": "player", "share": 0.5})
	gangs.apply(deaths, Dice.new(1))
	expect_eq(g.renown, 2, "six men at half a share are three men's worth: one renown")


func when_the_host_loses_men_to_a_co_op_party_then_it_learns_of_you_by_their_share() -> void:
	var alone := HostNotice.new()
	var four := HostNotice.new()
	alone.after_raid([{"unit": "levy", "rank": ""}], 0, false)
	four.after_raid([{"unit": "levy", "rank": "", "share": 0.25}, {"unit": "levy", "rank": "", "share": 0.25},
		{"unit": "levy", "rank": "", "share": 0.25}, {"unit": "levy", "rank": "", "share": 0.25}], 0, false)
	expect_near(four.level, alone.level, 0.001)


func when_a_party_of_six_comes_then_none_is_cut() -> void:
	var b := Warband.of(FactionDb.MAMLUKS, ["royal_mamluk", "halqa", "halqa", "halqa", "halqa", "halqa"])
	PartyScale.trim(b)
	expect_eq(b.units.size(), 6)


func when_a_party_of_more_than_six_comes_then_it_is_cut_to_six_and_its_leader_stays() -> void:
	var b := Warband.of(FactionDb.HOST, ["knight", "raider", "marauder", "marauder", "raider", "halberdier", "levy", "levy"])
	PartyScale.trim(b)
	expect_eq(b.units.size(), PartyScale.MOST_EACH)
	expect_eq(b.alive.size(), PartyScale.MOST_EACH)
	expect_eq(b.saw_you.size(), PartyScale.MOST_EACH, "who saw you is cut alike")
	expect_eq(b.prices.size(), PartyScale.MOST_EACH, "and what each cost")
	expect_eq(b.units[0], "knight")
