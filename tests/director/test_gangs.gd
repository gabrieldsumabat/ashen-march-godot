extends TestCase


func _gangs(seed_value := 3) -> Gangs:
	return Gangs.fresh(Dice.new(seed_value))


func _other(g: Gangs, not_this: Gang) -> Gang:
	for x in g.list:
		if x != not_this:
			return x
	return null


func _death(gang: Gang, rank: String, name: String, by: String) -> Dictionary:
	return {"kind": "death", "faction": FactionDb.BANDITS, "who": gang.who(), "unit": "raider", "rank": rank, "name": name, "by": by}


func _tom_dies() -> Dictionary:
	return {"kind": "death", "faction": FactionDb.BANDITS, "who": FactionDb.BANDITS, "unit": "bandit_boss", "rank": LeaderRank.BOSS, "name": "Black Tom", "by": "player"}


func when_the_hills_are_set_up_then_each_hold_has_a_band_of_its_own_style_and_black_tom_is_none_of_them() -> void:
	var g := _gangs()
	expect_eq(g.list.size(), Gangs.HOLDS.size())
	var styles := {}
	for hold: String in Gangs.HOLDS:
		var x := g.at_hold(hold)
		expect(x != null, hold)
		styles[x.style] = true
		expect(x.boss != "" and not x.lieutenants.is_empty(), x.name)
		expect_false(HallBosses.is_named(x.boss), hold)
	expect_eq(styles.size(), Gangs.HOLDS.size(), "each band fights its own way")


func when_a_party_gets_off_the_map_then_its_gang_grows() -> void:
	var g := _gangs()
	var gang := g.list[1]
	var before := gang.renown
	g.apply([{"kind": "left", "faction": FactionDb.BANDITS, "who": gang.who(), "haul": 0, "breaking": false}], Dice.new(1))
	expect_eq(gang.renown, before + 1)
	g.apply([{"kind": "left", "faction": FactionDb.BANDITS, "who": gang.who(), "haul": 4, "breaking": false}], Dice.new(1))
	expect_eq(gang.renown, before + 3, "more with a haul")


func when_you_kill_a_bands_leader_then_the_band_is_destroyed_and_a_new_one_rises_in_its_hold_at_once() -> void:
	var g := _gangs()
	var gang := g.list[2]
	var hold := gang.hold
	var lines := g.apply([_death(gang, LeaderRank.BOSS, gang.boss, "player")], Dice.new(1))
	expect_false(gang in g.list)
	var risen := g.at_hold(hold)
	expect(risen != null and risen != gang, "a new band at " + hold)
	expect_eq(g.list.size(), Gangs.HOLDS.size())
	expect(risen.boss != gang.boss and risen.name != gang.name, "%s under %s" % [risen.name, risen.boss])
	expect(" ".join(lines).contains("you did it") and " ".join(lines).contains("A new band has taken"), str(lines))


func when_a_new_band_rises_then_it_starts_with_a_new_gangs_bank_and_a_lieutenant_for_its_gate() -> void:
	var g := _gangs()
	var gang := g.list[2]
	gang.bank = 99999.0
	g.apply([_death(gang, LeaderRank.BOSS, gang.boss, "player")], Dice.new(1))
	var risen := g.at_hold(gang.hold)
	expect_near(risen.bank, GangBank.start(risen.style), 0.01)
	expect_false(risen.lieutenants.is_empty())


func when_a_band_has_lost_its_lieutenants_then_it_finds_one_overnight() -> void:
	var g := _gangs()
	var gang := g.list[0]
	gang.lieutenants.clear()
	g.advance_day(Dice.new(4))
	expect_eq(gang.lieutenants.size(), 1)


func when_another_band_kills_a_leader_then_it_grows() -> void:
	var g := _gangs()
	var gang := g.list[0]
	var rival := _other(g, gang)
	var renown := rival.renown
	g.apply([_death(gang, LeaderRank.BOSS, gang.boss, rival.who())], Dice.new(1))
	expect_false(gang in g.list)
	expect(rival.renown > renown, "the band that did it grows")


func when_a_band_is_broken_then_nobody_keeps_a_grudge_against_it() -> void:
	var g := _gangs()
	var gang := g.list[0]
	var rival := _other(g, gang)
	rival.grudges.append(gang.who())
	g.apply([_death(gang, LeaderRank.BOSS, gang.boss, FactionDb.HOST)], Dice.new(1))
	expect_false(rival.has_grudge(gang.who()))


func when_black_tom_is_killed_then_no_band_is_touched_for_he_was_none_of_theirs() -> void:
	var g := _gangs()
	var before := JSON.stringify(g.to_dict())
	var lines := g.apply([_tom_dies()], Dice.new(1))
	expect_eq(JSON.stringify(g.to_dict()), before)
	expect(lines.is_empty(), str(lines))


func when_two_gangs_hold_a_grudge_then_some_night_they_fight_and_a_band_is_broken() -> void:
	var g := _gangs()
	var a := g.list[1]
	var b := g.list[2]
	a.grudges.append(b.who())
	for night in 30:
		g.advance_day(Dice.new(night))
		if not (a in g.list and b in g.list):
			return
	expect(false, "no clash in thirty nights")


func when_a_lieutenant_is_killed_by_another_band_then_he_is_gone_and_his_band_wants_them_paid_back() -> void:
	var g := _gangs()
	var gang := g.list[0]
	var rival := _other(g, gang)
	var lt := gang.lieutenants[0]
	var boss := gang.boss
	g.apply([_death(gang, LeaderRank.LIEUTENANT, lt, rival.who())], Dice.new(1))
	expect_false(gang.lieutenants.has(lt))
	expect_eq(gang.boss, boss)
	expect(gang in g.list)
	expect(gang.has_grudge(rival.who()))


func when_the_gangs_are_saved_and_loaded_then_they_come_back_the_same() -> void:
	var g := _gangs()
	g.list[1].grudges.append("player")
	g.apply([_death(g.list[2], LeaderRank.BOSS, g.list[2].boss, "player")], Dice.new(1))
	var copy := Gangs.new()
	copy.load_from(JSON.parse_string(JSON.stringify(g.to_dict())), Dice.new(9))
	expect_eq(JSON.stringify(copy.to_dict(), "", true), JSON.stringify(g.to_dict(), "", true))


func when_an_old_save_has_no_gangs_then_it_gets_a_fresh_set() -> void:
	var copy := Gangs.new()
	copy.load_from({}, Dice.new(9))
	expect_eq(copy.list.size(), Gangs.HOLDS.size())


func when_a_save_from_before_the_holds_is_loaded_then_black_toms_gang_goes_the_rest_take_the_holds_and_new_bands_the_others() -> void:
	var copy := Gangs.new()
	copy.load_from({"list": [
		{"id": 1, "name": "Tom's Lot", "boss": "Black Tom", "style": "rabble"},
		{"id": 2, "name": "The Reeves", "boss": "Hugh Fenn", "style": "brutes"},
		{"id": 3, "name": "The Knives", "boss": "Wat Long", "style": "knifemen"},
	]}, Dice.new(9))
	expect_eq(copy.list.size(), Gangs.HOLDS.size())
	expect_eq(copy.list[0].hold, Gangs.HOLDS[0])
	expect_eq(copy.list[0].boss, "Hugh Fenn")
	expect_eq(copy.list[1].hold, Gangs.HOLDS[1])
	for g in copy.list:
		expect_false(HallBosses.is_named(g.boss), g.boss)


func when_a_save_left_a_hold_empty_then_a_new_band_keeps_it() -> void:
	var g := _gangs()
	var saved: Dictionary = g.to_dict()
	(saved.list as Array).remove_at(1)
	var copy := Gangs.new()
	copy.load_from(JSON.parse_string(JSON.stringify(saved)), Dice.new(9))
	for hold: String in Gangs.HOLDS:
		expect(copy.at_hold(hold) != null, hold)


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
	expect_eq(gangs.list.size(), Gangs.HOLDS.size(), "the gang loaded, and new bands keep the other holds")
	expect_eq(gangs.list[0].name, "The Reeves", "its name")
	expect_eq(gangs.list[0].hold, Gangs.HOLDS[0], "a band without a hold takes the first free one")
	expect(gangs.list.all(func(g: Gang) -> bool: return g == gangs.list[0] or g.id > 4), "the next ids follow the gang's")
	gangs.load_from({"list": 5}, Dice.new(9))
	expect(not gangs.list.is_empty(), "a junk list is as an old save: fresh gangs")


func when_the_abbey_is_opened_as_a_hold_then_a_band_takes_it_under_the_bandit_king() -> void:
	var gangs := Gangs.fresh(Dice.new(4))
	expect(gangs.at_hold(Gangs.KINGS_HOLD) == null, "it is no band's while the holy war lasts")
	gangs.open_hold(Gangs.KINGS_HOLD)
	gangs.open_hold(Gangs.KINGS_HOLD)
	expect_eq(gangs.holds().size(), Gangs.HOLDS.size() + 1)
	var news := gangs.advance_day(Dice.new(5))
	var kings := gangs.at_hold(Gangs.KINGS_HOLD)
	expect(kings != null)
	if kings:
		expect_eq(kings.boss, Gangs.KING)
	expect(news.any(func(l: String) -> bool: return l.contains("Bandit King")), str(news))
	var back := Gangs.new()
	back.load_from(JSON.parse_string(JSON.stringify(gangs.to_dict())), Dice.new(1))
	expect(back.at_hold(Gangs.KINGS_HOLD) != null, "and keeps it through a save")
	expect_eq(back.holds().size(), Gangs.HOLDS.size() + 1)


func when_the_abbeys_hold_is_read_off_the_map_then_it_is_richer_than_the_four_and_its_leader_sits_in_the_church() -> void:
	var map := MapDb.get_map("dunmere")
	var abbey := MapDb.hold_in(map, Gangs.KINGS_HOLD)
	expect_eq(int(abbey.income), 600)
	for hold: Dictionary in map.holds:
		if str(hold.id) != Gangs.KINGS_HOLD:
			expect(int(hold.income) < int(abbey.income), str(hold.id))
	expect((abbey.house as Vector2).distance_to(MapDb.zone_in(map, "abbey_church").pos) < 16.0)
