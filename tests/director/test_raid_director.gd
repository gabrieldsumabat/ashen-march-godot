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
	expect_eq(boss[0].objective_kind(), GuardObjective.KIND)
	expect_eq(boss[0].aggression, Aggression.SAVAGE)


func when_populated_twice_from_one_seed_then_the_parties_match() -> void:
	var a := _director(8)
	var b := _director(8)
	expect_eq(a.bands.map(_shape), b.bands.map(_shape))


func when_a_faction_has_no_presence_then_none_of_its_parties_appear() -> void:
	var d := _director(4, 1, {FactionDb.HOST: 1.0, FactionDb.BANDITS: 0.0, FactionDb.THE_ORDER: 0.0})
	for b in d.bands:
		if b.boss_id == "":
			expect_eq(b.faction, FactionDb.HOST)


func when_the_scene_cannot_build_a_unit_then_no_party_uses_it() -> void:
	var raid := _raid()
	var d := RaidDirector.new(raid, {FactionDb.BANDITS: 1.0, FactionDb.HOST: 0.5}, Dice.new(1), 1, ["levy", "marauder", "raider", "halberdier", "knight"])
	d.populate()
	for b in d.bands:
		expect_lacks(b.units, "thrall")


func when_a_guard_party_is_set_up_then_it_stands_on_a_post() -> void:
	var d := _director(6)
	for b in d.bands:
		if b.objective_kind() == GuardObjective.KIND:
			expect_eq(b.pos, b.post)


## The Host learns of a kill only by a horn: from one who saw you, or found the body (HostNotice).
func when_a_player_kills_one_of_the_host_unseen_then_nobody_comes() -> void:
	var d := _director(7, 1, {FactionDb.HOST: 1.0, FactionDb.BANDITS: 0.0, FactionDb.THE_ORDER: 0.0})
	var victim := _first(d, func(b: Warband) -> bool: return b.faction == FactionDb.HOST and b.boss_id == "")
	var at := Vector2(10, 10)
	d.report_death(victim.id, victim.units.size() - 1, true, at)
	for i in 30:
		d.tick(1.0, FAR_AWAY)
	expect(d.bands.filter(func(b: Warband) -> bool: return b.hunt_point == at).is_empty())


func when_bandits_are_killed_then_nobody_comes_looking() -> void:
	var d := _director(7, 1, {FactionDb.HOST: 0.0, FactionDb.BANDITS: 1.0, FactionDb.THE_ORDER: 0.0})
	var victim := _first(d, func(b: Warband) -> bool: return b.faction == FactionDb.BANDITS and b.boss_id == "")
	d.report_death(victim.id, 0, true, Vector2(10, 10))
	for i in 30:
		d.tick(1.0, FAR_AWAY)
	expect(d.bands.filter(func(b: Warband) -> bool: return b.objective_kind() == HuntObjective.KIND).is_empty())


func when_an_elite_falls_in_a_skirmishing_party_then_the_fodder_usually_break() -> void:
	var broke := 0
	for s in 20:
		var d := RaidDirector.new(_raid(s), {FactionDb.BANDITS: 1.0}, Dice.new(s))
		var b := d.make_band(FactionDb.BANDITS, "bravos")
		b.tactic = StrategyBook.SKIRMISH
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
	expect_eq(b.objective_kind(), LeaveObjective.KIND)


func when_dusk_falls_then_every_party_grows_bolder() -> void:
	var d := _director(10)
	var before := d.bands.map(func(b: Warband) -> int: return b.aggression)
	d.raid.advance(d.raid.dusk_at())
	d.step()
	for i in d.bands.size():
		expect_eq(d.bands[i].aggression, mini(Aggression.SAVAGE, before[i] + 1))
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
	d.raid.advance(d.raid.duration - RaidArrivals.STOP + 1.0)
	d.arrivals.next_in = 0.0
	var before := d.bands.size()
	d.step()
	expect_eq(d.bands.size(), before)


func when_two_hostile_parties_meet_far_from_players_then_one_is_destroyed() -> void:
	var d := RaidDirector.new(_raid(), {FactionDb.HOST: 1.0}, Dice.new(2))
	var a := d.make_band(FactionDb.HOST, "household")
	var b := d.make_band(FactionDb.BANDITS, "pickers")
	a.set_objective(GuardObjective.KIND)
	b.set_objective(GuardObjective.KIND)
	a.pos = Vector2(-50, 50)
	a.post = a.pos
	b.pos = Vector2(-48, 50)
	b.post = b.pos
	d.add(a)
	d.add(b)
	d.raid.advance(OffMapFights.AFTER)
	for i in 60:
		d.tick(1.0, [Vector2(60, -60)] as Array[Vector2])
	expect(a.is_gone() != b.is_gone(), "exactly one party survives")


func when_the_raid_has_just_begun_then_parties_do_not_fight_yet() -> void:
	var d := RaidDirector.new(_raid(), {FactionDb.HOST: 1.0}, Dice.new(2))
	var a := d.make_band(FactionDb.HOST, "household")
	var b := d.make_band(FactionDb.BANDITS, "pickers")
	a.set_objective(GuardObjective.KIND)
	b.set_objective(GuardObjective.KIND)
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
				if a != b and a.objective_kind() != GuardObjective.KIND and b.objective_kind() != GuardObjective.KIND and FactionDb.are_hostile(a.faction, b.faction, a.band_no, b.band_no):
					expect(a.pos.distance_to(b.pos) >= OffMapFights.RANGE, "seed %d: %s and %s start %.1fm apart" % [s, a.faction, b.faction, a.pos.distance_to(b.pos)])


func when_hostile_parties_meet_near_a_player_then_the_director_leaves_the_fight_to_the_scene() -> void:
	var d := RaidDirector.new(_raid(), {FactionDb.HOST: 1.0}, Dice.new(2))
	var a := d.make_band(FactionDb.HOST, "picket")
	var b := d.make_band(FactionDb.BANDITS, "pickers")
	a.set_objective(GuardObjective.KIND)
	b.set_objective(GuardObjective.KIND)
	a.pos = Vector2(0, 0)
	a.post = a.pos
	b.pos = Vector2(2, 0)
	b.post = b.pos
	d.add(a)
	d.add(b)
	d.tick(1.0, [Vector2(5, 0)] as Array[Vector2])
	expect_false(a.is_gone() or b.is_gone())


func when_two_parties_of_one_bandit_band_meet_then_they_do_not_fight() -> void:
	expect_false(FactionDb.are_hostile(FactionDb.BANDITS, FactionDb.BANDITS, 1, 1))
	expect(FactionDb.are_hostile(FactionDb.BANDITS, FactionDb.BANDITS, 1, 2))
	expect_false(FactionDb.are_hostile(FactionDb.HOST, FactionDb.HOST, 1, 2))


func when_a_party_is_engaged_then_its_objective_waits() -> void:
	var d := _director(13)
	var b := _first(d, func(x: Warband) -> bool: return x.objective_kind() == PatrolObjective.KIND)
	if b == null:
		return
	b.pos = Vector2(0, 0)
	b.has_dest = false
	d.report_engaged(b.id, true)
	d.step()
	expect_false(b.has_dest)


func when_parties_carry_bandits_then_parties_of_one_band_share_what_they_want() -> void:
	var d := RaidDirector.new(_raid(), {FactionDb.BANDITS: 1.0}, Dice.new(4))
	var a := d.make_band(FactionDb.BANDITS)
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
	var d := _director(4, 1, {FactionDb.HOST: 1.0, FactionDb.BANDITS: 1.0, FactionDb.THE_ORDER: 0.0})
	var host := _party_of(d, FactionDb.HOST)
	var bandits := _party_of(d, FactionDb.BANDITS)
	d.report_death(host.id, 0, false, host.pos, bandits.id)
	var e: Dictionary = d.chronicle[d.chronicle.size() - 1]
	expect_eq(e.kind, "death")
	expect_eq(e.faction, FactionDb.HOST)
	expect_eq(e.by, bandits.who())
	d.report_death(bandits.id, 0, true, bandits.pos)
	expect_eq(d.chronicle[d.chronicle.size() - 1].by, "player")


func when_two_parties_fight_it_out_off_map_then_every_death_is_chronicled() -> void:
	var d := _director(4, 1, {FactionDb.HOST: 1.0, FactionDb.BANDITS: 1.0, FactionDb.THE_ORDER: 0.0})
	var a := _party_of(d, FactionDb.HOST)
	var b := _party_of(d, FactionDb.BANDITS)
	var winner := d.resolve_fight(a, b)
	var loser := b if winner == a else a
	var losers := d.chronicle.filter(func(e: Dictionary) -> bool: return e.who == loser.who() and e.by == winner.who())
	expect_eq(losers.size(), loser.units.size() - loser.alive_count(), "every man who fell, and only them")
	expect(loser.alive_count() <= 1, "at most its leader gets away")


func when_a_party_walks_off_the_map_then_the_chronicle_says_what_it_took() -> void:
	var d := _director(4, 1, {FactionDb.HOST: 0.0, FactionDb.BANDITS: 1.0, FactionDb.THE_ORDER: 0.0})
	var b := _party_of(d, FactionDb.BANDITS)
	b.haul = 3
	b.set_objective(LeaveObjective.KIND)
	for i in 200:
		b.objective.step(b, d)
		b.pos = b.pos.move_toward(b.dest, 5.0)
		if b.left:
			break
	expect(b.left)
	var e: Dictionary = d.chronicle[d.chronicle.size() - 1]
	expect_eq([e.kind, e.who, e.haul], ["left", b.who(), 3])


func when_bandits_come_up_then_each_party_belongs_to_a_gang_and_never_fights_its_own() -> void:
	var d := _director(6, 1, {FactionDb.HOST: 0.0, FactionDb.BANDITS: 1.0, FactionDb.THE_ORDER: 0.0})
	for b in d.bands:
		expect(b.gang_id >= 0, "every bandit party is a gang's")
		expect_eq(b.band_no, b.gang_id)
		expect(d.bandits.gangs.gang(b.gang_id) != null, "no gang %d" % b.gang_id)
	var same := d.bandits.make_gang_band(d.bandits.gangs.list[0])
	var other := d.bandits.make_gang_band(d.bandits.gangs.list[0])
	expect_false(FactionDb.are_hostile(same.faction, other.faction, same.band_no, other.band_no))


func when_black_tom_is_dead_then_his_successor_holds_the_hall() -> void:
	var raid := _raid(3)
	var gangs := Gangs.fresh(Dice.new(3))
	var tom := gangs.hall_holder()
	gangs.apply([{"kind": "death", "faction": FactionDb.BANDITS, "who": tom.who(), "unit": "raider", "rank": LeaderRank.BOSS, "name": Gangs.BLACK_TOM, "by": "player"}], Dice.new(1))
	var d := RaidDirector.new(raid, MapDb.get_map("dunmere").presence, Dice.new(3))
	d.bandits.gangs = gangs
	d.populate()
	var hall := d.bands.filter(func(b: Warband) -> bool: return b.objective_kind() == GuardObjective.KIND and b.leader_rank == LeaderRank.BOSS)
	expect_eq(hall.size(), 1)
	expect_eq(hall[0].title, tom.boss)
	expect_eq(hall[0].boss_id, tom.who())


func when_a_gang_wants_your_blood_then_its_parties_are_savage() -> void:
	var d := _director(6, 1, {FactionDb.HOST: 0.0, FactionDb.BANDITS: 1.0, FactionDb.THE_ORDER: 0.0})
	var g := d.bandits.gangs.list[1]
	g.grudges.append("player")
	for i in 6:
		expect_eq(d.bandits.make_gang_band(g).aggression, Aggression.SAVAGE)


func when_two_gangs_feud_then_their_parties_seek_each_other_out() -> void:
	var d := _director(6, 1, {FactionDb.HOST: 0.0, FactionDb.BANDITS: 1.0, FactionDb.THE_ORDER: 0.0})
	var a := d.bandits.make_gang_band(d.bandits.gangs.list[1])
	var b := d.bandits.make_gang_band(d.bandits.gangs.list[2])
	d.bandits.gangs.list[1].grudges.append(d.bandits.gangs.list[2].who())
	a.pos = d.hub()
	b.pos = d.hub() + Vector2(40, 0)
	d.bands.append(a)
	d.bands.append(b)
	d.raid.elapsed = OffMapFights.AFTER + 1.0
	expect_eq(d.bandits.nearest_rival(a), b)
	expect(d.bandits.feuding(a, b) and d.bandits.feuding(b, a))
	d.step()
	expect(a.objective_kind() == FeudObjective.KIND or a.is_gone(), a.objective_kind())


func when_a_party_sees_you_then_its_mood_says_whether_it_fights_warns_or_backs_off() -> void:
	var b := Warband.of(FactionDb.BANDITS, ["thrall"])
	b.aggression = Aggression.BOLD
	expect_eq(b.stance(false, []), 0, "bold: it fights")
	b.aggression = Aggression.WARY
	expect_eq(b.stance(false, []), 1, "wary: it warns you off")
	expect_eq(b.stance(true, []), 0, "given cause, it fights")
	b.aggression = Aggression.TIMID
	expect_eq(b.stance(false, []), 2, "timid: it backs off")
	b.faction = FactionDb.THE_ORDER
	expect_eq(b.stance(false, [FactionDb.THE_ORDER]), 0, "a side hostile to you sets on you")


func when_a_party_commits_then_the_log_says_how_it_comes_on() -> void:
	expect_eq(StrategyBook.says(StrategyBook.LINE), "close up and come on in a line")
	expect_eq(StrategyBook.says(StrategyBook.HARRY), "come on", "a tactic with no words of its own")
