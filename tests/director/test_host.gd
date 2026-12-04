extends TestCase


## A raid on Dunmere; notice: how well the Host knows you (HostNotice level), 0 for not at all.
func _director(seed_value := 3, notice := 0.0) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "day": 1, "start_id": "south_ford", "minutes": 18.0})
	var d := RaidDirector.new(raid, {FactionDb.HOST: 1.0, FactionDb.BANDITS: 1.0, FactionDb.THE_ORDER: 0.0}, Dice.new(seed_value))
	if notice > 0.0:
		d.host.notice = HostNotice.new()
		d.host.notice.level = notice
	d.populate()
	return d


func when_a_squad_holds_a_gate_then_the_way_out_shows_amber_but_stays_open() -> void:
	var d := _director(5)
	var b := d.make_band(FactionDb.HOST)
	b.strategy = "hold_gate"
	b.set_objective(HoldGateObjective.KIND)
	b.pos = d.hub()
	d.add(b)
	for i in 120:
		d.step()
		b.pos = b.pos.move_toward(b.dest, 6.0) if b.has_dest else b.pos
	expect(b.gate != "", "it found a gate")
	expect_eq(str(d.raid.held_exits.get(b.gate, "")), FactionDb.HOST)
	var carrier := {"coin": 999, "keys": ["undercroft_key", "postern_key"], "heavy": false}
	var st := d.raid.exit_state(b.gate, carrier)
	if d.raid._exit_by_rule(b.gate, carrier).state != "closed":
		expect_eq(st.state, "conditional")
		expect(str(st.reason).contains("held by the Duke's Host"), str(st.reason))


func when_parties_take_gates_then_none_holds_the_road_you_came_in_by() -> void:
	for s in 20:
		var d := _director(s)
		for i in 6:
			var b := d.make_band(FactionDb.HOST)
			b.pos = d.hub()
			d.add(b)
			b.gate = d.free_gate(b)
			expect(b.gate != "south_ford", "seed %d" % s)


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


func _run(d: RaidDirector, seconds: int) -> void:
	for i in seconds:
		d.tick(1.0, FAR_AWAY)
		d.raid.advance(1.0)


func when_the_raid_opens_then_the_host_holds_the_village_with_three_patrols_and_two_guards() -> void:
	for s in 6:
		var d := _director(30 + s)
		var host := _hosts(d)
		expect_eq(host.map(func(b: Warband) -> String: return b.template).filter(func(t: String) -> bool: return t == "patrol").size(), 3, "seed %d" % s)
		expect_eq(host.map(func(b: Warband) -> String: return b.template).filter(func(t: String) -> bool: return t == "guarding").size(), 2, "seed %d" % s)
		expect_near(d.host.budget.most, 12.0, 0.001)
		expect_near(d.host.standing(), 12.0, 0.001, "all of it standing")
		for b in host:
			expect(b.units.size() >= 2 and b.units.size() <= 4, "%s: 2 to 4 men" % str(b.units))
			expect(b.units.all(func(u: String) -> bool: return u in ["host_levy", "host_footman"]), str(b.units))
			expect_eq(b.tactic, StrategyBook.CLOSE, "close about its leader, not a line")


func when_the_host_holds_places_then_each_is_its_own_and_never_the_church_or_the_reeves_hall() -> void:
	for s in 6:
		var d := _director(40 + s)
		var held := _hosts(d).filter(func(b: Warband) -> bool: return b.holds != "").map(func(b: Warband) -> String: return b.holds)
		expect_eq(held.size(), 2, "seed %d" % s)
		expect_ne(held[0], held[1], "two places")
		for id in held:
			expect_lacks(["church", "reeve_hall"], id)
		for b in _hosts(d).filter(func(b: Warband) -> bool: return b.holds == ""):
			expect_eq(b.objective_kind(), RoadPatrolObjective.KIND)
			expect(b.road.size() >= 2, "a road to walk")
			for p in b.road:
				expect(d.bandits.clear_of_lord(p), "kept clear of the Reeve's Hall")


func when_the_host_loses_parties_then_a_wave_comes_in_each_party_by_its_own_way() -> void:
	var d := _director(7)
	var before := _hosts(d)
	_wipe_out(d, before[0])
	_wipe_out(d, before[1])
	_wipe_out(d, before[3])
	expect_near(d.host.budget.most, 12.0, 0.001, "counted as the director steps")
	var fresh: Array[Warband] = []
	for i in int(RaidHost.WAVE_AFTER.y) + 3:
		_run(d, 1)
		fresh = _hosts(d).filter(func(b: Warband) -> bool: return not before.has(b))
		if not fresh.is_empty():
			break
	expect(d.host.budget.most > 12.0, "its losses let it field more: %.0f" % d.host.budget.most)
	expect_false(fresh.is_empty(), "a fresh wave")
	var cost := 0.0
	for b in fresh:
		expect(b.cost <= d.host.budget.dearest() + 0.001, "%s costs no more than a third" % b.template)
		for o in fresh:
			expect(o == b or o.pos.distance_to(b.pos) > 20.0, "each by a way in of its own")
		cost += b.cost
	expect(d.host.standing() <= d.host.budget.most + 0.001, "never more than it may field")
	expect_eq(fresh[0].objective_kind(), AvengeObjective.KIND, "the first goes after whoever beat it")


func when_a_host_party_sounds_its_horn_then_only_the_nearest_patrol_comes() -> void:
	var d := _director(9)
	var walkers := _hosts(d).filter(func(b: Warband) -> bool: return b.objective_kind() == RoadPatrolObjective.KIND)
	var guard: Warband = _hosts(d).filter(func(b: Warband) -> bool: return b.objective_kind() == GuardObjective.KIND)[0]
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
	var b: Warband = _hosts(d)[0]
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
	var host: Warband = _hosts(d)[0]
	host.pos = hall.post + Vector2(0, 30)
	expect_false(d.bandits.hall_allows(hall, host), "outside: let be")
	host.pos = hall.post
	expect(d.bandits.hall_allows(hall, host), "inside: they fight")


func when_the_duke_sends_a_wave_then_it_holds_at_most_two_of_his_parties_and_none_of_the_gangs() -> void:
	var d := _director(7)
	var before := d.bands.duplicate()
	for b in _hosts(d):
		_wipe_out(d, b)
	for i in int(RaidHost.WAVE_AFTER.y) + 3:
		_run(d, 1)
		if d.bands.size() > before.size():
			break
	var fresh := d.bands.filter(func(b: Warband) -> bool: return not before.has(b))
	expect_eq(fresh.filter(func(b: Warband) -> bool: return b.faction == FactionDb.HOST).size(), RaidHost.WAVE_PARTIES)
	expect_eq(fresh.filter(func(b: Warband) -> bool: return b.faction == FactionDb.BANDITS and b.objective_kind() != LeaveObjective.KIND).size(), 0, "the gangs come apart from him")


func when_a_wave_has_come_then_the_next_waits_its_gap() -> void:
	var d := _director(7)
	d.host.last_wave = d.raid.elapsed
	for b in _hosts(d):
		_wipe_out(d, b)
	_run(d, 1)
	expect(d.host.wave_at >= d.host.last_wave + RaidHost.WAVE_GAP - 0.001, "not before %.0f s: %.0f" % [RaidHost.WAVE_GAP, d.host.wave_at])


func when_a_dukes_party_falls_below_half_then_it_falls_back_and_frees_its_cost_but_adds_nothing() -> void:
	var d := _director(8)
	var b: Warband = _hosts(d).filter(func(x: Warband) -> bool: return x.units.size() >= 3)[0]
	var most := d.host.budget.most
	d.report_death(b.id, 0, true, b.pos)
	if b.units.size() >= 4:
		_run(d, 1)
		expect_false(b.breaking, "at half it holds")
		d.report_death(b.id, 1, true, b.pos)
	else:
		d.report_death(b.id, 1, true, b.pos)
	_run(d, 1)
	expect(b.breaking, "below half: it falls back")
	expect_near(d.host.budget.most, most, 0.001, "it adds nothing to what it may field")
	for i in b.units.size():
		d.report_death(b.id, i, true, b.pos)
	_run(d, 1)
	expect_near(d.host.budget.most, most, 0.001, "nor when it is cut down as it goes")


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
	var guard: Warband = _hosts(d).filter(func(b: Warband) -> bool: return b.objective_kind() == GuardObjective.KIND)[0]
	var walker: Warband = _hosts(d).filter(func(b: Warband) -> bool: return b.objective_kind() == RoadPatrolObjective.KIND)[0]
	d.after_fight(guard, guard.post + Vector2(5, 0), 0.0)
	d.after_fight(walker, walker.pos, 0.0)
	expect_eq(guard.objective_kind(), GuardObjective.KIND)
	expect_eq(walker.objective_kind(), RoadPatrolObjective.KIND)


func when_a_party_holds_ground_then_its_men_keep_to_it_and_others_go_where_they_will() -> void:
	var d := _director(5)
	var hall: Warband = d.bands.filter(func(b: Warband) -> bool: return b.in_hall)[0]
	expect_eq(d.ground_kept(hall), d.bandits.hall_ground(), "the lord's men: his hall")
	var guard: Warband = _hosts(d).filter(func(b: Warband) -> bool: return b.objective_kind() == GuardObjective.KIND)[0]
	expect_eq(d.ground_kept(guard), {"pos": guard.post, "radius": RaidHost.HOLD_REACH}, "a guarding party: its place")
	var walker: Warband = _hosts(d).filter(func(b: Warband) -> bool: return b.objective_kind() == RoadPatrolObjective.KIND)[0]
	expect(d.ground_kept(walker).is_empty(), "a patrol: anywhere")
	var order := d.make_band(FactionDb.THE_ORDER)
	expect_eq(d.ground_kept(order), d.church.ground(), "the church's holders: its grounds")


func when_a_horn_sounds_by_the_lords_hall_then_nobody_comes_into_it() -> void:
	var d := _director(9)
	var hall: Warband = d.bands.filter(func(b: Warband) -> bool: return b.in_hall)[0]
	var walkers := _hosts(d).filter(func(b: Warband) -> bool: return b.objective_kind() == RoadPatrolObjective.KIND)
	var from: Warband = walkers[0]
	from.pos = hall.post + Vector2(0, 20)
	walkers[1].pos = hall.post + Vector2(0, 30)
	d.host.horn(from.id, hall.post)
	expect_near(walkers[1].search_left, 0.0, 0.001, "nobody is called into the hall")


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


func when_a_wave_comes_then_the_gangs_send_up_to_three_parties_each_by_a_free_road_of_its_own() -> void:
	var d := _director(7)
	var free := d.arrivals.roads_in().filter(func(e: Dictionary) -> bool: return d.arrivals.road_free(e.pos))
	var before := d.bands.size()
	d.bandits.send_in_by_the_ways("", [] as Array[Vector2], true, 3)
	var fresh := d.bands.slice(before)
	expect_eq(fresh.size(), mini(3, free.size()))
	for b: Warband in fresh:
		for o: Warband in fresh:
			expect(o == b or o.pos.distance_to(b.pos) > 20.0, "each by its own way")
	for b: Warband in fresh:
		expect(free.any(func(e: Dictionary) -> bool: return e.pos.distance_to(b.pos) < 1.0), "by a free road")


func when_a_party_stands_near_a_road_then_nobody_comes_in_by_it() -> void:
	var d := _director(7)
	var road: Dictionary = d.arrivals.roads_in()[0]
	expect(d.arrivals.road_free(road.pos))
	var b := Warband.of(FactionDb.HOST, ["host_levy"])
	b.pos = road.pos + Vector2(5, 0)
	d.bands.append(b)
	expect_false(d.arrivals.road_free(road.pos))
	expect_false(d.arrivals.quiet_ways_in().any(func(w: Dictionary) -> bool: return w.pos == road.pos), "not offered as a way in")


func _gang_parties(d: RaidDirector) -> Array:
	return d.bands.filter(func(b: Warband) -> bool: return b.gang_id >= 0 and not b.in_hall and not b.is_gone())


func _clear_of_the_duke(d: RaidDirector) -> void:
	d.host.last_wave = -INF
	d.host.wave_at = -1.0


func when_a_gang_party_is_gone_then_another_takes_its_place_in_its_own_time() -> void:
	var d := _director(7)
	d.raid.elapsed = 60.0
	_clear_of_the_duke(d)
	_wipe_out(d, _gang_parties(d)[0])
	var due: float = d.bandits.owed()[0]
	expect(due >= 60.0 + RaidGangs.REPLACE_AFTER.x and due <= 60.0 + RaidGangs.REPLACE_AFTER.y, "owed in %.0f s" % (due - 60.0))
	var before := d.bands.size()
	d.bandits.step()
	expect_eq(d.bands.size(), before, "not before its time")
	d.raid.elapsed = due
	d.bandits.step()
	expect_eq(d.bands.size(), before + 1, "it comes in")
	expect(d.bandits.owed().is_empty(), "and is no longer owed")


func when_several_parties_are_owed_then_they_come_in_one_at_a_time_by_different_roads() -> void:
	var d := _director(7)
	var gangs := _gang_parties(d)
	expect(gangs.size() >= 2, "%d gang parties at the start" % gangs.size())
	_wipe_out(d, gangs[0])
	_wipe_out(d, gangs[1])
	d.raid.elapsed = RaidGangs.REPLACE_AFTER.y + 1.0
	_clear_of_the_duke(d)
	var before := d.bands.size()
	d.bandits.step()
	d.bandits.step()
	expect_eq(d.bands.size(), before + 1, "one at a time")
	var first: Warband = d.bands[before]
	first.pos = Vector2(0, 0)   # off the road, so it is free again: the next still takes another
	d.raid.elapsed += RaidGangs.ARRIVAL_GAP.y
	d.bandits.step()
	expect_eq(d.bands.size(), before + 2, "the next, a while after")
	var second: Warband = d.bands[before + 1]
	expect(second.pos.distance_to(d.bands[before].pos) > 1.0 and second.pos.distance_to(Vector2(0, 0)) > 20.0, "by another road")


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
