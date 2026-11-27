extends TestCase

const FAR_AWAY: Array[Vector2] = [Vector2(69, 69)]


func _raid(seed_value := 3, minutes := 18.0) -> RaidState:
	return RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "day": 1, "start_id": "south_ford", "minutes": minutes})


func _director(seed_value := 3, party := 1, presence := {}) -> RaidDirector:
	var p := presence if not presence.is_empty() else (MapDb.get_map("dunmere").presence as Dictionary)
	var d := RaidDirector.new(_raid(seed_value), p, Dice.new(seed_value), party)
	d.populate()
	return d


func when_populated_then_the_boss_holds_his_hall() -> void:
	var d := _director()
	var boss := d.bands.filter(func(b: Warband) -> bool: return b.boss_id == "black_tom")
	expect_eq(boss.size(), 1)
	expect_eq(boss[0].objective_kind(), "guard")
	expect_eq(boss[0].aggression, 3)


func when_populated_twice_from_one_seed_then_the_parties_match() -> void:
	var a := _director(8)
	var b := _director(8)
	expect_eq(a.bands.map(_shape), b.bands.map(_shape))


func when_a_faction_has_no_presence_then_none_of_its_parties_appear() -> void:
	var d := _director(4, 1, {"host": 1.0, "bandits": 0.0, "order": 0.0, "beasts": 0.0})
	for b in d.bands:
		if b.boss_id == "":
			expect_eq(b.faction, "host")


func when_more_players_join_then_there_are_more_and_bigger_parties() -> void:
	var solo := _director(5, 1)
	var trio := _director(5, 3)
	expect(trio.bands.size() > solo.bands.size())
	var solo_units := 0
	var trio_units := 0
	for b in solo.bands:
		solo_units += b.units.size()
	for b in trio.bands:
		trio_units += b.units.size()
	expect(trio_units > solo_units + 2)


func when_the_scene_cannot_build_a_unit_then_no_party_uses_it() -> void:
	var raid := _raid()
	var d := RaidDirector.new(raid, {"beasts": 1.0, "host": 0.5}, Dice.new(1), 1, ["levy", "marauder", "raider", "halberdier", "knight", "thrall"])
	d.populate()
	for b in d.bands:
		expect_lacks(b.units, "wolf")


func when_a_guard_party_is_set_up_then_it_stands_on_a_post() -> void:
	var d := _director(6)
	for b in d.bands:
		if b.objective_kind() == "guard":
			expect_eq(b.pos, b.post)


## The Host learns of a kill only by a horn: from one who saw you, or found the body (HostNotice).
func when_a_player_kills_one_of_the_host_unseen_then_nobody_comes() -> void:
	var d := _director(7, 1, {"host": 1.0, "bandits": 0.0, "order": 0.0, "beasts": 0.0})
	var victim := _first(d, func(b: Warband) -> bool: return b.faction == "host" and b.boss_id == "")
	var at := Vector2(10, 10)
	d.report_death(victim.id, victim.units.size() - 1, true, at)
	for i in 30:
		d.tick(1.0, FAR_AWAY)
	expect(d.bands.filter(func(b: Warband) -> bool: return b.hunt_point == at).is_empty())


func when_bandits_are_killed_then_nobody_comes_looking() -> void:
	var d := _director(7, 1, {"host": 0.0, "bandits": 1.0, "order": 0.0, "beasts": 0.0})
	var victim := _first(d, func(b: Warband) -> bool: return b.faction == "bandits" and b.boss_id == "")
	d.report_death(victim.id, 0, true, Vector2(10, 10))
	for i in 30:
		d.tick(1.0, FAR_AWAY)
	expect(d.bands.filter(func(b: Warband) -> bool: return b.objective_kind() == "hunt").is_empty())


func when_an_elite_falls_in_a_skirmishing_party_then_the_fodder_usually_break() -> void:
	var broke := 0
	for s in 20:
		var d := RaidDirector.new(_raid(s), {"bandits": 1.0}, Dice.new(s))
		var b := d.make_band("bandits", "bravos")
		b.tactic = "skirmish"
		d.add(b)
		d.report_death(b.id, 0, true, Vector2.ZERO)
		if b.breaking:
			broke += 1
	expect(broke >= 10, "skirmishers break easily (%d/20)" % broke)


func when_a_party_is_breaking_then_it_makes_for_a_way_out() -> void:
	var d := _director(9)
	var b := _first(d, func(x: Warband) -> bool: return x.boss_id == "")
	b.breaking = true
	d.step()
	expect_eq(b.objective_kind(), "leave")


func when_dusk_falls_then_every_party_grows_bolder() -> void:
	var d := _director(10)
	var before := d.bands.map(func(b: Warband) -> int: return b.aggression)
	d.raid.advance(d.raid.dusk_at())
	d.step()
	for i in d.bands.size():
		expect_eq(d.bands[i].aggression, mini(3, before[i] + 1))
	expect(d.drain_events().any(func(e: Dictionary) -> bool: return str(e.text).contains("bolder")))


func when_the_clock_runs_then_new_parties_arrive_by_the_roads() -> void:
	var d := _director(11)
	var before := d.bands.size()
	for i in 400:
		d.tick(1.0, FAR_AWAY)
		d.raid.advance(1.0)
	expect(d.bands.size() > before, "arrivals over %d s" % 400)
	expect_false(d.drain_new_bands().is_empty())


func when_little_time_is_left_then_no_more_parties_arrive() -> void:
	var d := _director(12, 1)
	d.raid.advance(d.raid.duration - RaidDirector.ARRIVALS_STOP + 1.0)
	d._next_arrival = 0.0
	var before := d.bands.size()
	d.step()
	expect_eq(d.bands.size(), before)


func when_two_hostile_parties_meet_far_from_players_then_one_is_destroyed() -> void:
	var d := RaidDirector.new(_raid(), {"host": 1.0}, Dice.new(2))
	var a := d.make_band("host", "household")
	var b := d.make_band("bandits", "pickers")
	a.set_objective("guard")
	b.set_objective("guard")
	a.pos = Vector2(-50, 50)
	a.post = a.pos
	b.pos = Vector2(-48, 50)
	b.post = b.pos
	d.add(a)
	d.add(b)
	d.raid.advance(RaidDirector.INFIGHT_AFTER)
	for i in 60:
		d.tick(1.0, [Vector2(60, -60)] as Array[Vector2])
	expect(a.is_gone() != b.is_gone(), "exactly one party survives")


func when_the_raid_has_just_begun_then_parties_do_not_fight_yet() -> void:
	var d := RaidDirector.new(_raid(), {"host": 1.0}, Dice.new(2))
	var a := d.make_band("host", "household")
	var b := d.make_band("bandits", "pickers")
	a.set_objective("guard")
	b.set_objective("guard")
	a.pos = Vector2(-50, 50)
	a.post = a.pos
	b.pos = Vector2(-48, 50)
	b.post = b.pos
	d.add(a)
	d.add(b)
	for i in 30:
		d.tick(1.0, [Vector2(60, -60)] as Array[Vector2])
		d.raid.advance(1.0)
	expect_false(a.is_gone() or b.is_gone())


func when_populated_then_hostile_parties_start_apart() -> void:
	for s in 10:
		var d := _director(s)
		for a in d.bands:
			for b in d.bands:
				if a != b and a.objective_kind() != "guard" and b.objective_kind() != "guard" and FactionDb.are_hostile(a.faction, b.faction, a.band_no, b.band_no):
					expect(a.pos.distance_to(b.pos) >= RaidDirector.INFIGHT_RANGE, "seed %d: %s and %s start %.1fm apart" % [s, a.faction, b.faction, a.pos.distance_to(b.pos)])


func when_hostile_parties_meet_near_a_player_then_the_director_leaves_the_fight_to_the_scene() -> void:
	var d := RaidDirector.new(_raid(), {"host": 1.0}, Dice.new(2))
	var a := d.make_band("host", "picket")
	var b := d.make_band("bandits", "pickers")
	a.set_objective("guard")
	b.set_objective("guard")
	a.pos = Vector2(0, 0)
	a.post = a.pos
	b.pos = Vector2(2, 0)
	b.post = b.pos
	d.add(a)
	d.add(b)
	d.tick(1.0, [Vector2(5, 0)] as Array[Vector2])
	expect_false(a.is_gone() or b.is_gone())


func when_two_parties_of_one_bandit_band_meet_then_they_do_not_fight() -> void:
	expect_false(FactionDb.are_hostile("bandits", "bandits", 1, 1))
	expect(FactionDb.are_hostile("bandits", "bandits", 1, 2))
	expect_false(FactionDb.are_hostile("host", "host", 1, 2))


func when_a_party_is_engaged_then_its_objective_waits() -> void:
	var d := _director(13)
	var b := _first(d, func(x: Warband) -> bool: return x.objective_kind() == "patrol")
	if b == null:
		return
	b.pos = Vector2(0, 0)
	b.has_dest = false
	d.report_engaged(b.id, true)
	d.step()
	expect_false(b.has_dest)


func when_parties_carry_bandits_then_parties_of_one_band_share_what_they_want() -> void:
	var d := RaidDirector.new(_raid(), {"bandits": 1.0}, Dice.new(4))
	var a := d.make_band("bandits")
	expect_ne(a.want, "")
	expect_has(FactionDb.FACTIONS.bandits.wants, a.want)


func _first(d: RaidDirector, pred: Callable) -> Warband:
	for b in d.bands:
		if pred.call(b):
			return b
	return null


func _shape(b: Warband) -> String:
	return "%s %s %s %s" % [b.faction, ",".join(b.units), b.strategy, str(b.pos)]


## A fresh party of a faction, added to the map at its heart.
func _party_of(d: RaidDirector, faction: String) -> Warband:
	var b := d.make_band(faction)
	b.pos = d.hub()
	d.add(b)
	return b


func when_one_party_kills_a_man_of_another_then_the_chronicle_names_who_did_it() -> void:
	var d := _director(4, 1, {"host": 1.0, "bandits": 1.0, "order": 0.0, "beasts": 0.0})
	var host := _party_of(d, "host")
	var bandits := _party_of(d, "bandits")
	d.report_death(host.id, 0, false, host.pos, bandits.id)
	var e: Dictionary = d.chronicle[d.chronicle.size() - 1]
	expect_eq(e.kind, "death")
	expect_eq(e.faction, "host")
	expect_eq(e.by, bandits.who())
	d.report_death(bandits.id, 0, true, bandits.pos)
	expect_eq(d.chronicle[d.chronicle.size() - 1].by, "player")


func when_two_parties_fight_it_out_off_map_then_every_death_is_chronicled() -> void:
	var d := _director(4, 1, {"host": 1.0, "bandits": 1.0, "order": 0.0, "beasts": 0.0})
	var a := _party_of(d, "host")
	var b := _party_of(d, "bandits")
	var winner := d.resolve_fight(a, b)
	var loser := b if winner == a else a
	var losers := d.chronicle.filter(func(e: Dictionary) -> bool: return e.who == loser.who() and e.by == winner.who())
	expect_eq(losers.size(), loser.units.size() - loser.alive_count(), "every man who fell, and only them")
	expect(loser.alive_count() <= 1, "at most its leader gets away")


func when_a_party_walks_off_the_map_then_the_chronicle_says_what_it_took() -> void:
	var d := _director(4, 1, {"host": 0.0, "bandits": 1.0, "order": 0.0, "beasts": 0.0})
	var b := _party_of(d, "bandits")
	b.haul = 3
	b.set_objective("leave")
	for i in 200:
		b.objective.step(b, d)
		b.pos = b.pos.move_toward(b.dest, 5.0)
		if b.left:
			break
	expect(b.left)
	var e: Dictionary = d.chronicle[d.chronicle.size() - 1]
	expect_eq([e.kind, e.who, e.haul], ["left", b.who(), 3])


func when_bandits_come_up_then_each_party_belongs_to_a_gang_and_never_fights_its_own() -> void:
	var d := _director(6, 1, {"host": 0.0, "bandits": 1.0, "order": 0.0, "beasts": 0.0})
	for b in d.bands:
		expect(b.gang_id >= 0, "every bandit party is a gang's")
		expect_eq(b.band_no, b.gang_id)
		expect(d.bandits.gangs.gang(b.gang_id) != null)
	var same := d.bandits.make_gang_band(d.bandits.gangs.list[0])
	var other := d.bandits.make_gang_band(d.bandits.gangs.list[0])
	expect_false(FactionDb.are_hostile(same.faction, other.faction, same.band_no, other.band_no))


func when_black_tom_is_dead_then_his_successor_holds_the_hall() -> void:
	var raid := _raid(3)
	var gangs := Gangs.fresh(Dice.new(3))
	var tom := gangs.hall_holder()
	gangs.apply([{"kind": "death", "faction": "bandits", "who": tom.who(), "unit": "raider", "rank": "boss", "name": Gangs.BLACK_TOM, "by": "player"}], Dice.new(1))
	var d := RaidDirector.new(raid, MapDb.get_map("dunmere").presence, Dice.new(3))
	d.bandits.gangs = gangs
	d.populate()
	var hall := d.bands.filter(func(b: Warband) -> bool: return b.objective_kind() == "guard" and b.leader_rank == "boss")
	expect_eq(hall.size(), 1)
	expect_eq(hall[0].title, tom.boss)
	expect_eq(hall[0].boss_id, tom.who())


func when_a_gang_wants_your_blood_then_its_parties_are_savage() -> void:
	var d := _director(6, 1, {"host": 0.0, "bandits": 1.0, "order": 0.0, "beasts": 0.0})
	var g := d.bandits.gangs.list[1]
	g.grudges.append("player")
	for i in 6:
		expect_eq(d.bandits.make_gang_band(g).aggression, 3)


func when_two_gangs_feud_then_their_parties_seek_each_other_out() -> void:
	var d := _director(6, 1, {"host": 0.0, "bandits": 1.0, "order": 0.0, "beasts": 0.0})
	var a := d.bandits.make_gang_band(d.bandits.gangs.list[1])
	var b := d.bandits.make_gang_band(d.bandits.gangs.list[2])
	d.bandits.gangs.list[1].grudges.append(d.bandits.gangs.list[2].who())
	a.pos = d.hub()
	b.pos = d.hub() + Vector2(40, 0)
	d.bands.append(a)
	d.bands.append(b)
	d.raid.elapsed = RaidDirector.INFIGHT_AFTER + 1.0
	expect_eq(d.bandits.nearest_rival(a), b)
	expect(d.bandits.feuding(a, b) and d.bandits.feuding(b, a))
	d.step()
	expect(a.objective_kind() == "feud" or a.is_gone(), a.objective_kind())


func when_a_party_sees_you_then_its_mood_says_whether_it_fights_warns_or_backs_off() -> void:
	var b := Warband.of("bandits", ["thrall"])
	b.aggression = 2
	expect_eq(b.stance(false, []), 0, "bold: it fights")
	b.aggression = 1
	expect_eq(b.stance(false, []), 1, "wary: it warns you off")
	expect_eq(b.stance(true, []), 0, "given cause, it fights")
	b.aggression = 0
	expect_eq(b.stance(false, []), 2, "timid: it backs off")
	b.faction = "order"
	expect_eq(b.stance(false, ["order"]), 0, "a side hostile to you sets on you")


func when_a_party_commits_then_the_log_says_how_it_comes_on() -> void:
	expect_eq(StrategyBook.says("line"), "close up and come on in a line")
	expect_eq(StrategyBook.says("harry"), "come on", "a tactic with no words of its own")
