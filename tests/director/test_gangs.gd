extends TestCase


func _gangs(seed_value := 3) -> Gangs:
	return Gangs.fresh(Dice.new(seed_value))


func _tom(g: Gangs) -> Gang:
	return g.hall_holder()


func _other(g: Gangs, not_this: Gang) -> Gang:
	for x in g.list:
		if x != not_this:
			return x
	return null


func _death(gang: Gang, rank: String, name: String, by: String) -> Dictionary:
	return {"kind": "death", "faction": FactionDb.BANDITS, "who": gang.who(), "unit": "raider", "rank": rank, "name": name, "by": by}


func when_the_hills_are_set_up_then_four_gangs_of_different_styles_and_black_tom_holds_the_hall() -> void:
	var g := _gangs()
	expect_eq(g.list.size(), Gangs.COUNT)
	var styles := {}
	for x in g.list:
		styles[x.style] = true
		expect(x.boss != "" and not x.lieutenants.is_empty(), x.name)
	expect_eq(styles.size(), Gangs.COUNT, "each gang fights its own way")
	expect_eq(_tom(g).boss, Gangs.BLACK_TOM)


func when_a_party_gets_off_the_map_then_its_gang_grows() -> void:
	var g := _gangs()
	var gang := g.list[1]
	var before := gang.renown
	g.apply([{"kind": "left", "faction": FactionDb.BANDITS, "who": gang.who(), "haul": 0, "breaking": false}], Dice.new(1))
	expect_eq(gang.renown, before + 1)
	g.apply([{"kind": "left", "faction": FactionDb.BANDITS, "who": gang.who(), "haul": 4, "breaking": false}], Dice.new(1))
	expect_eq(gang.renown, before + 3, "more with a haul")


func when_you_kill_a_boss_then_his_lieutenant_leads_and_wants_your_blood() -> void:
	var g := _gangs()
	var tom := _tom(g)
	var heir := tom.lieutenants[0]
	var lines := g.apply([_death(tom, LeaderRank.BOSS, Gangs.BLACK_TOM, "player")], Dice.new(1))
	expect_eq(tom.boss, heir)
	expect(tom.has_grudge("player"))
	expect(" ".join(lines).contains("wants your blood"), str(lines))


func when_another_gang_kills_a_boss_then_the_new_boss_swears_to_pay_them_back() -> void:
	var g := _gangs()
	var tom := _tom(g)
	var rival := _other(g, tom)
	g.apply([_death(tom, LeaderRank.BOSS, Gangs.BLACK_TOM, rival.who())], Dice.new(1))
	expect(tom.has_grudge(rival.who()))
	expect_false(tom.has_grudge("player"))


func when_the_host_kills_a_boss_then_nobody_is_owed_a_grudge() -> void:
	var g := _gangs()
	var tom := _tom(g)
	g.apply([_death(tom, LeaderRank.BOSS, Gangs.BLACK_TOM, FactionDb.HOST)], Dice.new(1))
	expect(tom.grudges.is_empty())


func when_a_boss_with_no_lieutenant_falls_to_another_gang_then_his_gang_is_swallowed() -> void:
	var g := _gangs()
	var tom := _tom(g)
	var rival := _other(g, tom)
	tom.lieutenants.clear()
	var renown := rival.renown
	var lines := g.apply([_death(tom, LeaderRank.BOSS, Gangs.BLACK_TOM, rival.who())], Dice.new(1))
	expect_false(tom in g.list)
	expect(rival.renown > renown, "the swallower grows")
	expect(rival.holds_hall, "and takes the hall")
	expect(" ".join(lines).contains("swallowed"), str(lines))


func when_you_break_a_gang_then_it_scatters_and_a_new_one_comes_down_overnight() -> void:
	var g := _gangs()
	var gang := g.list[2]
	gang.lieutenants.clear()
	g.apply([_death(gang, LeaderRank.BOSS, gang.boss, "player")], Dice.new(1))
	expect_eq(g.list.size(), Gangs.COUNT - 1)
	var news := g.advance_day(Dice.new(2))
	expect_eq(g.list.size(), Gangs.COUNT)
	expect(" ".join(news).contains("new gang"), str(news))


func when_two_gangs_hold_a_grudge_then_some_night_they_fight_and_a_boss_falls() -> void:
	var g := _gangs()
	var a := g.list[1]
	var b := g.list[2]
	a.grudges.append(b.who())
	var bosses := [a.boss, b.boss]
	for night in 30:
		g.advance_day(Dice.new(night))
		if a.boss != bosses[0] or b.boss != bosses[1] or not (a in g.list and b in g.list):
			return
	expect(false, "no clash in thirty nights")


func when_a_lieutenant_is_killed_then_he_is_gone() -> void:
	var g := _gangs()
	var tom := _tom(g)
	var lt := tom.lieutenants[0]
	g.apply([_death(tom, LeaderRank.LIEUTENANT, lt, "player")], Dice.new(1))
	expect_false(tom.lieutenants.has(lt))
	expect_eq(tom.boss, Gangs.BLACK_TOM)


func when_the_gangs_are_saved_and_loaded_then_they_come_back_the_same() -> void:
	var g := _gangs()
	g.list[1].grudges.append("player")
	var copy := Gangs.new()
	copy.load_from(JSON.parse_string(JSON.stringify(g.to_dict())), Dice.new(9))
	expect_eq(JSON.stringify(copy.to_dict(), "", true), JSON.stringify(g.to_dict(), "", true))


func when_an_old_save_has_no_gangs_then_it_gets_a_fresh_set() -> void:
	var copy := Gangs.new()
	copy.load_from({}, Dice.new(9))
	expect_eq(copy.list.size(), Gangs.COUNT)


func when_a_gang_grows_then_its_parties_are_bigger_and_its_boss_tougher() -> void:
	var gang := _gangs().list[1]
	gang.style = "rabble"   # a gang whose parties can grow (the fenmen are always three)
	var small := 0
	var big := 0
	for i in 40:
		gang.renown = 0
		small += gang.party_units(Dice.new(i)).size()
		gang.renown = 9
		big += gang.party_units(Dice.new(i)).size()
	expect(big > small)
	gang.renown = 0
	var weak := gang.boss_size()
	gang.renown = 9
	expect(gang.boss_size() > weak)


func when_a_brute_is_armed_then_he_carries_an_axe() -> void:
	for i in 10:
		var kit := UnitKits.roll("bandit_marauder", Dice.new(i), GangStyles.kit_for("brutes", "bandit_marauder"))
		expect_has(["bearded_axe", "hatchet"], (kit.weapon as Item).id)
		var knife := UnitKits.roll("bandit_levy", Dice.new(i), GangStyles.kit_for("knifemen", "bandit_levy"))
		expect_false(knife.has("head"), "the knifemen go bareheaded")


func when_gangs_are_made_then_no_name_is_used_twice() -> void:
	for s in 30:
		var g := _gangs(s)
		var names := {}
		for x in g.list:
			for n in [x.boss] + x.lieutenants:
				expect_false(names.has(n), "%s twice (seed %d)" % [n, s])
				names[n] = true


func when_a_gang_is_new_then_its_boss_has_a_bosss_body_and_at_most_it_grows_by_three_fifths() -> void:
	var gang: Gang = Gang.new()
	gang.renown = 0
	expect_near(gang.boss_size(), 1.0, 0.001)
	gang.renown = 999
	expect_near(gang.boss_size(), 1.6, 0.001)


func when_a_gang_save_has_a_junk_value_then_the_rest_still_loads() -> void:
	var gangs := Gangs.new()
	gangs.load_from({"list": [{"id": 4, "name": "The Reeves", "lieutenants": 5, "grudges": "x", "renown": [1]}], "next": "x", "used": 5}, Dice.new(9))
	expect_eq(gangs.list.size(), 1, "the gang loaded")
	expect_eq(gangs.list[0].name, "The Reeves", "its name")
	expect_eq(gangs.next_id, 5, "the next id follows the gang's")
	gangs.load_from({"list": 5}, Dice.new(9))
	expect(not gangs.list.is_empty(), "a junk list is as an old save: fresh gangs")
