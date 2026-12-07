extends TestCase


## A raid on Dunmere; notice: how well the Host knows you (HostNotice level), 0 for not at all.
func _director(seed_value := 3, notice := 0.0) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "day": 1, "start_id": "cellar", "minutes": 18.0})
	var d := RaidDirector.new(raid, {FactionDb.HOST: 1.0, FactionDb.BANDITS: 1.0, FactionDb.THE_ORDER: 0.0}, Dice.new(seed_value))
	if notice > 0.0:
		d.host.notice = HostNotice.new()
		d.host.notice.level = notice
	d.populate()
	return d


## The Host no longer grows by the calendar or bleeds by its losses: it is as strong as it knows you
## to be (HostNotice).
func when_the_days_pass_quietly_then_the_host_grows_no_stronger() -> void:
	var w := CampaignDirector.new()
	w.setup(Dice.new(1))
	var start := float(w.presence_for_raid("dunmere", 1).host)
	for day in range(2, 20):
		w.advance_day(day, Dice.new(day))
	expect_near(float(w.presence_for_raid("dunmere", 20).host), start, 0.001)


const FAR_AWAY: Array[Vector2] = [Vector2(500, 500)]


func _hosts(d: RaidDirector) -> Array[Warband]:
	var out: Array[Warband] = []
	for b in d.bands:
		if b.faction == FactionDb.HOST and not b.is_gone():
			out.append(b)
	return out


func _wipe_out(d: RaidDirector, b: Warband) -> void:
	for i in b.units.size():
		if b.alive[i]:
			d.report_death(b.id, i, true, b.pos)


func _patrols(d: RaidDirector) -> Array[Warband]:
	var out: Array[Warband] = []
	for b in _hosts(d):
		if b.objective_kind() == RoadPatrolObjective.KIND:
			out.append(b)
	return out


func _garrison(d: RaidDirector) -> Array[Warband]:
	var out: Array[Warband] = []
	for b in _hosts(d):
		if not b.ground.is_empty():
			out.append(b)
	return out


## Another party of his walking a road, as a wave would send one.
func _walker(d: RaidDirector) -> Warband:
	var b := d.host._party("patrol")
	b.pos = d.hub()
	d.host.walk_a_road(b, true)
	d.add(b)
	return b


## A party of his holding a place of the village, as a wave would send one.
func _holder(d: RaidDirector) -> Warband:
	var b := d.host._party("guarding")
	d.host._hold_a_place(b)
	b.pos = b.post
	d.add(b)
	return b


func _run(d: RaidDirector, seconds: int) -> void:
	for i in seconds:
		d.tick(1.0, FAR_AWAY)
		d.raid.advance(1.0)


func when_the_raid_opens_then_a_garrison_keeps_the_castle_and_his_patrols_are_out_guarding_the_loot() -> void:
	for s in 6:
		var d := _director(30 + s)
		var castle: Dictionary = d.host.castle()
		var garrison := _garrison(d)
		expect_eq(garrison.size(), (castle.posts as Array).size(), "seed %d" % s)
		for i in garrison.size():
			var b := garrison[i]
			expect_eq(b.template, RaidHost.GARRISON[i])
			expect_eq(b.pos, castle.posts[i] as Vector2)
			expect_eq(b.objective_kind(), GuardObjective.KIND)
			expect_eq(b.ground, d.host.castle_ground())
			expect_near(b.cost, 0.0, 0.001, "the garrison costs him nothing of what he may field")
			expect_eq(b.home, castle.ward_pos as Vector2)
		var out := _hosts(d).filter(func(b: Warband) -> bool: return b.ground.is_empty())
		expect(out.size() >= 5, "seed %d: %d parties out of the castle" % [s, out.size()])
		var on_roads := out.filter(func(b: Warband) -> bool: return b.objective_kind() == RoadPatrolObjective.KIND)
		expect_eq(on_roads.size(), 1, "seed %d: one of them walks the castle road" % s)
		expect_eq((on_roads[0] as Warband).template, "patrol")
		expect((on_roads[0] as Warband).road.size() >= 2, "a road to walk")
		var held := {}
		for b: Warband in out:
			expect_eq(b.home, castle.ward_pos as Vector2)
			if b.objective_kind() == RoadPatrolObjective.KIND:
				continue
			expect_has(d.raid.map.host_holds, b.holds, "seed %d: it holds a loot place near the castle" % s)
			expect_false(held.has(b.holds), "seed %d: %s held twice" % [s, b.holds])
			held[b.holds] = true
			expect_eq(b.pos, MapDb.zone_in(d.raid.map, b.holds).pos as Vector2, "and is there already when you come up")
		expect(out.filter(func(b: Warband) -> bool: return b.template == "patrol").size() >= HostBudget.RUNG_NEEDS, "seed %d: patrols first" % s)
		expect_near(d.host.budget.most, HostBudget.START, 0.001)
		expect(d.host.standing() <= HostBudget.START + 0.001 and d.host.standing() > HostBudget.START - 2.0, "seed %d: all his budget buys is out: %.0f" % [s, d.host.standing()])


func when_the_raid_opens_then_the_loot_nearest_the_castle_is_guarded_first() -> void:
	var d := _director(31)
	var held := _hosts(d).map(func(b: Warband) -> String: return b.holds).filter(func(id: String) -> bool: return id != "" and id != "castle")
	var free: Array = (d.raid.map.host_holds as Array).filter(func(id: String) -> bool: return d.bandits.clear_of_lord(MapDb.zone_in(d.raid.map, id).pos))
	expect_eq(held.size() + 1, _hosts(d).filter(func(b: Warband) -> bool: return b.ground.is_empty()).size(), "every party but the road's holds a place")
	for i in held.size():
		expect_has(held, free[i], "the %s, nearer the castle, before any further off" % str(free[i]))


func when_the_tick_raises_his_pressure_then_a_wave_comes_down_though_nothing_of_his_has_fallen() -> void:
	var d := _director(33)
	var before := _hosts(d).size()
	expect_false(d.host.budget.wants_more(d.host.standing()), "nothing lost: he is not short")
	d.raid.advance(RaidHost.TICK - 5.0)
	_run(d, 5 + int(RaidHost.WAVE_AFTER.y) + int(RaidGangs.WAVE_GRACE) + 5)
	expect(d.host.budget.most >= HostBudget.START + RaidHost.TICK_GROWS - 0.001)
	expect(_hosts(d).size() > before, "the tick sends a wave: %d parties, then %d" % [before, _hosts(d).size()])


func when_the_host_holds_places_then_each_is_its_own_from_the_maps_list_and_never_the_reeves_hall() -> void:
	var d := _director(40)
	var held: Array[String] = []
	for b in _hosts(d):
		if b.ground.is_empty() and b.holds != "":
			held.append(b.holds)
	for i in 12:
		var b := d.host._party("guarding")
		if not d.host._hold_a_place(b):
			break
		b.pos = b.post
		d.add(b)
		held.append(b.holds)
		expect_eq(b.post, MapDb.zone_in(d.raid.map, b.holds).pos as Vector2)
		expect(d.bandits.clear_of_lord(b.post), b.holds + " out of the lord's sight")
	expect(held.size() >= 2, str(held))
	for id in held:
		expect_has(d.raid.map.host_holds, id)
		expect_lacks(["reeve_hall", "abbey_church"], id)
		expect_eq(held.count(id), 1, id + " held once")


func when_the_host_loses_its_patrol_and_may_field_more_then_a_wave_comes_out_of_the_castle() -> void:
	var d := _director(7)
	var before := _hosts(d)
	_wipe_out(d, _patrols(d)[0])
	d.raid.elapsed = RaidHost.TICK - 1.0
	var fresh: Array[Warband] = []
	for i in int(RaidHost.WAVE_AFTER.y) + 3:
		_run(d, 1)
		fresh = _hosts(d).filter(func(b: Warband) -> bool: return not before.has(b))
		if not fresh.is_empty():
			break
	expect(d.host.budget.most > HostBudget.START + RaidHost.TICK_GROWS, "its losses and the tick let it field more: %.0f" % d.host.budget.most)
	expect_false(fresh.is_empty(), "a fresh wave")
	expect(fresh.size() <= RaidHost.WAVE_PARTIES)
	for b in fresh:
		expect(b.cost <= d.host.budget.dearest() + 0.001, "%s costs no more than a third" % b.template)
		expect_eq(b.home, d.host.castle().ward_pos as Vector2, "it is the castle's")
		expect(b.pos.distance_to(d.host.castle().ward_pos) < 10.0, "it comes out of the castle")
	expect(d.host.standing() <= d.host.budget.most + 0.001, "never more than it may field")
	expect_eq(fresh[0].objective_kind(), AvengeObjective.KIND, "the first goes after whoever beat it")


func when_a_host_party_sounds_its_horn_then_only_the_nearest_patrol_comes() -> void:
	var d := _director(9)
	_walker(d)
	_walker(d)
	var walkers := _patrols(d)
	var guard: Warband = _garrison(d)[0]
	var at := guard.post
	for b in walkers:
		b.pos = at + Vector2(10.0 + 10.0 * walkers.find(b), 0.0)
	d.host.horn(guard.id, at)
	expect_eq(walkers[0].hunt_point, at, "the nearest comes")
	expect(walkers[0].search_left > 0.0)
	for b in walkers.slice(1):
		expect_near(b.search_left, 0.0, 0.001, "the rest keep to their roads")
	expect_eq(guard.objective_kind(), GuardObjective.KIND, "a guard stays at its place")


func when_an_avenging_party_has_searched_then_it_walks_a_road() -> void:
	var d := _director(4)
	var b: Warband = _patrols(d)[0]
	b.adopt("avenge")
	b.hunt_point = b.pos
	for i in int(AvengeObjective.SEARCH_TIME) + 2:
		b.objective.step(b, d)
	expect_eq(b.objective_kind(), RoadPatrolObjective.KIND)
	expect(b.road.size() >= 2, "a road to walk")


func when_the_dukes_men_meet_the_order_or_the_sultans_then_they_let_each_other_be() -> void:
	for side in FactionDb.CHURCH_SIDES:
		expect_false(FactionDb.will_quarrel(FactionDb.HOST, side), side)
		expect_false(FactionDb.will_quarrel(side, FactionDb.HOST), side)


func when_bandits_meet_a_church_side_then_they_let_each_other_be_and_the_church_sides_fight_each_other() -> void:
	for side in FactionDb.CHURCH_SIDES:
		expect_false(FactionDb.will_quarrel(FactionDb.BANDITS, side), side)
		expect_false(FactionDb.will_quarrel(side, FactionDb.BANDITS), side)
	expect(FactionDb.will_quarrel(FactionDb.THE_ORDER, FactionDb.MAMLUKS), "the Order and the Sultan's men fight each other")
	expect(FactionDb.will_quarrel(FactionDb.HOST, FactionDb.BANDITS), "the Host and the bandits still fight")


func when_the_lords_men_hold_his_hall_then_they_fall_only_on_those_who_come_into_it() -> void:
	var d := _director(5)
	var hall: Warband = d.bands.filter(func(b: Warband) -> bool: return b.in_hall)[0]
	var host: Warband = _patrols(d)[0]
	host.pos = hall.post + Vector2(0, 30)
	expect_false(d.bandits.hall_allows(hall, host), "outside: let be")
	host.pos = hall.post
	expect(d.bandits.hall_allows(hall, host), "inside: they fight")


func when_the_duke_sends_a_wave_then_it_holds_at_most_two_of_his_parties_and_none_of_the_gangs() -> void:
	var d := _director(7)
	var before := d.bands.duplicate()
	for b in _hosts(d):
		_wipe_out(d, b)
	d.host.budget.grow(30.0)
	for i in int(RaidHost.WAVE_AFTER.y) + 3:
		_run(d, 1)
		if d.bands.size() > before.size():
			break
	var fresh := d.bands.filter(func(b: Warband) -> bool: return not before.has(b))
	expect_eq(fresh.filter(func(b: Warband) -> bool: return b.faction == FactionDb.HOST).size(), RaidHost.WAVE_PARTIES)
	expect_eq(fresh.filter(func(b: Warband) -> bool: return b.faction == FactionDb.BANDITS).size(), 0, "the gangs come apart from him")


func when_a_wave_has_come_then_the_next_waits_its_gap() -> void:
	var d := _director(7)
	d.host.last_wave = d.raid.elapsed
	for b in _hosts(d):
		_wipe_out(d, b)
	_run(d, 1)
	expect(d.host.wave_at >= d.host.last_wave + RaidHost.WAVE_GAP - 0.001, "not before %.0f s: %.0f" % [RaidHost.WAVE_GAP, d.host.wave_at])


func when_a_dukes_party_falls_below_half_then_it_falls_back_to_the_castle_and_frees_its_cost_but_adds_nothing() -> void:
	var d := _director(8)
	var b := d.host._party("combat")
	b.pos = d.hub()
	d.host.walk_a_road(b, true)
	d.host._from_the_castle(b)
	d.add(b)
	var most := d.host.budget.most
	d.report_death(b.id, 0, true, b.pos)
	_run(d, 1)
	expect_false(b.breaking, "at half it holds")
	d.report_death(b.id, 1, true, b.pos)
	d.report_death(b.id, 2, true, b.pos)
	_run(d, 1)
	expect(b.breaking, "below half: it falls back")
	expect_eq(d.way_home(b), d.host.castle().ward_pos as Vector2, "home to the castle")
	expect_near(d.host.budget.most, most, 0.001, "it adds nothing to what it may field")
	for i in b.units.size():
		d.report_death(b.id, i, true, b.pos)
	_run(d, 1)
	expect_near(d.host.budget.most, most, 0.001, "nor when it is cut down as it goes")


func when_the_garrison_loses_most_of_its_men_then_it_never_falls_back() -> void:
	var d := _director(8)
	var b: Warband = _garrison(d)[0]
	for i in b.units.size() - 1:
		d.report_death(b.id, i, true, b.pos)
	_run(d, 1)
	expect_false(b.breaking)
	expect_eq(b.objective_kind(), GuardObjective.KIND)


func when_a_dukes_party_loses_its_best_man_then_it_holds_while_half_stand() -> void:
	for s in 10:
		var d := _director(50 + s)
		var b := d.host._party("combat")
		b.pos = d.hub()
		d.add(b)
		d.report_death(b.id, 0, true, b.pos)
		expect_false(b.breaking, "seed %d: the sergeant fell, three of four stand" % s)


func when_a_dukes_party_wins_a_fight_then_it_loots_nothing_and_holds_to_its_errand() -> void:
	var d := _director(6)
	var guard: Warband = _holder(d)
	var walker: Warband = _patrols(d)[0]
	d.after_fight(guard, guard.post + Vector2(5, 0), 0.0)
	d.after_fight(walker, walker.pos, 0.0)
	expect_eq(guard.objective_kind(), GuardObjective.KIND)
	expect_eq(walker.objective_kind(), RoadPatrolObjective.KIND)


func when_a_party_holds_ground_then_its_men_keep_to_it_and_others_go_where_they_will() -> void:
	var d := _director(5)
	var hall: Warband = d.bands.filter(func(b: Warband) -> bool: return b.in_hall)[0]
	expect_eq(d.ground_kept(hall), d.bandits.hall_ground(), "the lord's men: his hall")
	expect_eq(d.ground_kept(_garrison(d)[0]), d.host.castle_ground(), "the garrison: the castle")
	var guard := _holder(d)
	expect_eq(d.ground_kept(guard), {"pos": guard.post, "radius": RaidHost.HOLD_REACH}, "a guarding party: its place")
	expect(d.ground_kept(_patrols(d)[0]).is_empty(), "a patrol: anywhere")
	var order := d.make_band(FactionDb.THE_ORDER)
	expect_eq(d.ground_kept(order), d.church.ground(), "the church's holders: its grounds")


func when_a_horn_sounds_by_the_lords_hall_then_nobody_comes_into_it() -> void:
	var d := _director(9)
	var hall: Warband = d.bands.filter(func(b: Warband) -> bool: return b.in_hall)[0]
	var from: Warband = _patrols(d)[0]
	var other := _walker(d)
	from.pos = hall.post + Vector2(0, 20)
	other.pos = hall.post + Vector2(0, 30)
	d.host.horn(from.id, hall.post)
	expect_near(other.search_left, 0.0, 0.001, "nobody is called into the hall")


func when_the_lords_men_win_twice_while_stripping_then_they_still_go_back_to_the_hall() -> void:
	var d := _director(5)
	var hall: Warband = d.bands.filter(func(b: Warband) -> bool: return b.in_hall)[0]
	d.after_fight(hall, hall.post, 0.0)
	d.after_fight(hall, hall.post, 0.0)
	expect_eq(hall.objective_kind(), StripObjective.KIND)
	expect_eq(hall.after_strip, GuardObjective.KIND)
	expect_eq(d.ground_kept(hall), d.bandits.hall_ground())


func when_the_churchs_holders_strip_the_dead_then_they_still_keep_to_its_ground() -> void:
	var d := _director(5)
	var order := d.make_band(FactionDb.THE_ORDER)
	d.add(order)
	d.after_fight(order, order.post + Vector2(10, 0), 0.0)
	expect_eq(order.objective_kind(), StripObjective.KIND)
	expect_eq(d.ground_kept(order), d.church.ground())


func when_a_party_on_its_way_out_wins_a_fight_then_it_keeps_going() -> void:
	var d := _director(5)
	var gang := d.make_band(FactionDb.BANDITS)
	d.add(gang)
	gang.set_objective(LeaveObjective.KIND)
	d.after_fight(gang, gang.pos, 0.0)
	expect_eq(gang.objective_kind(), LeaveObjective.KIND)


func when_an_avenging_party_comes_near_the_place_then_it_starts_its_search_there() -> void:
	var d := _director(4)
	var b: Warband = _hosts(d)[0]
	b.adopt("avenge")
	b.hunt_point = b.pos + Vector2(AvengeObjective.SEARCH_FROM - 1.0, 0.0)
	b.objective.step(b, d)
	expect(b.search_left > 0.0, "near enough: it searches, not stands trying to reach the very spot")


func when_a_gangs_party_is_sent_into_the_lords_hall_then_it_stops_outside_it() -> void:
	var d := _director(5)
	var hall := d.bandits.hall_ground()
	var gang: Warband = d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.BANDITS and not b.in_hall)[0]
	expect_false(d.bandits.may_go(gang, hall.pos), "another gang keeps out")
	var lord: Warband = d.bands.filter(func(b: Warband) -> bool: return b.in_hall)[0]
	expect(d.bandits.may_go(lord, hall.pos), "the lord's own men are at home")
	gang.send(hall.pos, Warband.WALK)
	d.bandits.keep_out_of_the_hall(gang)
	expect(d.bandits.may_go(gang, gang.dest), "sent to its edge instead")
	for p in d.patrol_points_for(gang):
		expect(d.bandits.may_go(gang, p), "no round of it in the hall")


func when_a_party_stands_near_a_road_then_nobody_comes_in_by_it() -> void:
	var d := _director(7)
	var road: Dictionary = d.arrivals.roads_in()[0]
	expect(d.arrivals.road_free(road.pos))
	var b := Warband.of(FactionDb.HOST, ["host_levy"])
	b.pos = road.pos + Vector2(5, 0)
	d.bands.append(b)
	expect_false(d.arrivals.road_free(road.pos))
	expect_false(d.arrivals.quiet_ways_in().any(func(w: Dictionary) -> bool: return w.pos == road.pos), "not offered as a way in")


## The gangs' parties out of their holds.
func _gang_parties(d: RaidDirector) -> Array:
	return d.bands.filter(func(b: Warband) -> bool: return b.gang_id >= 0 and not b.in_hall and b.ground.is_empty() and not b.is_gone())


func _clear_of_the_duke(d: RaidDirector) -> void:
	d.host.last_wave = -INF
	d.host.wave_at = -1.0


func when_a_gang_party_is_gone_then_another_comes_out_of_the_same_hold_in_its_own_time() -> void:
	var d := _director(7)
	d.raid.elapsed = 60.0
	_clear_of_the_duke(d)
	var gone: Warband = _gang_parties(d)[0]
	var gate: Vector2 = gone.home
	_wipe_out(d, gone)
	var due: float = d.bandits.owed()[0]
	expect(due >= 60.0 + RaidGangs.REPLACE_AFTER.x and due <= 60.0 + RaidGangs.REPLACE_AFTER.y, "owed in %.0f s" % (due - 60.0))
	var before := d.bands.size()
	d.bandits.step()
	expect_eq(d.bands.size(), before, "not before its time")
	d.raid.elapsed = due
	d.bandits.step()
	expect_eq(d.bands.size(), before + 1, "it comes out")
	var fresh: Warband = d.bands[before]
	expect_eq(fresh.gang_id, gone.gang_id, "of the same band")
	expect(fresh.pos.distance_to(gate) < 1.0, "out of the same hold's gate")
	expect(d.bandits.owed().is_empty(), "and is no longer owed")


func when_several_parties_are_owed_then_they_come_out_one_at_a_time_each_from_its_own_hold() -> void:
	var d := _director(7)
	var gangs := _gang_parties(d)
	expect(gangs.size() >= 2, "%d gang parties at the start" % gangs.size())
	var a: Warband = gangs[0]
	var b: Warband = gangs[1]
	_wipe_out(d, a)
	_wipe_out(d, b)
	d.raid.elapsed = RaidGangs.REPLACE_AFTER.y + 1.0
	_clear_of_the_duke(d)
	var before := d.bands.size()
	d.bandits.step()
	d.bandits.step()
	expect_eq(d.bands.size(), before + 1, "one at a time")
	d.raid.elapsed += RaidGangs.ARRIVAL_GAP.y
	d.bandits.step()
	expect_eq(d.bands.size(), before + 2, "the next, a while after")
	for fresh: Warband in d.bands.slice(before):
		var gone := a if fresh.gang_id == a.gang_id else b
		expect(fresh.gang_id == a.gang_id or fresh.gang_id == b.gang_id)
		expect(fresh.pos.distance_to(gone.home) < 1.0, "out of its own hold's gate")
	expect(d.bands[before].gang_id != d.bands[before + 1].gang_id, "one for each")


func when_the_dukes_wave_is_near_then_no_gang_party_comes_in() -> void:
	var d := _director(7)
	d.raid.elapsed = 100.0
	d.host.last_wave = d.raid.elapsed - RaidGangs.WAVE_GRACE + 5.0
	d.host.wave_at = -1.0
	expect_false(d.bandits.may_send_now(), "too soon after the Duke's wave")
	d.host.last_wave = -INF
	d.host.wave_at = d.raid.elapsed + RaidGangs.WAVE_GRACE - 5.0
	expect_false(d.bandits.may_send_now(), "the Duke's next comes too soon")
	d.host.wave_at = -1.0
	expect(d.bandits.may_send_now(), "clear of the Duke")


func when_a_party_is_making_for_a_road_to_get_away_then_nobody_comes_in_by_it() -> void:
	var d := _director(7)
	var road: Dictionary = d.arrivals.roads_in()[0]
	var b := Warband.of(FactionDb.BANDITS, ["bandit_levy"])
	b.pos = road.pos + Vector2(60, 0).rotated(road.pos.angle() + PI)   # well inside the map
	b.set_objective(LeaveObjective.KIND)
	b.send(road.pos, Warband.WALK)
	d.bands.append(b)
	expect_false(d.arrivals.road_free(road.pos), "it is someone's way out")


func when_the_raid_ends_then_the_gangs_parties_still_out_get_away_with_what_they_carry() -> void:
	var d := _director(7)
	var b: Warband = _gang_parties(d)[0]
	b.loot.append(Item.make("silver_ring"))
	var g := d.bandits.gang_of(b)
	var bank := g.bank
	var back := 0.0
	for o: Warband in _gang_parties(d):
		if d.bandits.gang_of(o) == g:
			back += GangBank.got_out(o)
	d.closing("", "died")
	expect(b.left, "it got away")
	expect_near(g.bank, bank + back, 0.01)
	d.bandits.settle_the_rest()
	expect_near(g.bank, bank + back, 0.01, "and is paid for once")
	expect(d.bands.filter(func(o: Warband) -> bool: return o.in_hall).all(func(o: Warband) -> bool: return not o.left), "the lord stays in his hall")
	expect(d.bands.filter(func(o: Warband) -> bool: return o.gang_id >= 0 and not o.ground.is_empty()).all(func(o: Warband) -> bool: return not o.left), "the leaders stay in their holds")
