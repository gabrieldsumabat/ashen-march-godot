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


func when_the_host_loses_parties_then_a_wave_comes_in_by_one_way_and_the_gangs_send_theirs() -> void:
	var d := _director(7)
	var before := _hosts(d)
	var bandits := d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.BANDITS).size()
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
		expect(b.pos.distance_to(fresh[0].pos) < 20.0, "all by one way in")
		cost += b.cost
	expect(d.host.standing() <= d.host.budget.most + 0.001, "never more than it may field")
	expect_eq(fresh[0].objective_kind(), AvengeObjective.KIND, "the first goes after whoever beat it")
	expect(d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.BANDITS).size() > bandits, "the gangs came in too")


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


func when_an_avenging_party_has_searched_then_it_leaves() -> void:
	var d := _director(4)
	var b: Warband = _hosts(d)[0]
	b.adopt("avenge")
	b.hunt_point = b.pos
	for i in int(AvengeObjective.SEARCH_TIME) + 2:
		b.objective.step(b, d)
	expect_eq(b.objective_kind(), LeaveObjective.KIND)


func when_the_dukes_men_meet_the_order_or_the_sultans_then_they_let_each_other_be() -> void:
	for side in FactionDb.CHURCH_SIDES:
		expect_false(FactionDb.will_quarrel(FactionDb.HOST, side, true), side)
		expect_false(FactionDb.will_quarrel(side, FactionDb.HOST, false), side)


func when_bandits_meet_a_church_side_then_they_fight_only_at_the_church() -> void:
	for side in FactionDb.CHURCH_SIDES:
		expect(FactionDb.will_quarrel(FactionDb.BANDITS, side, true), "at the church")
		expect_false(FactionDb.will_quarrel(side, FactionDb.BANDITS, false), "anywhere else")
	expect(FactionDb.will_quarrel(FactionDb.HOST, FactionDb.BANDITS, false), "the Host and the bandits still fight")


func when_the_lords_men_hold_his_hall_then_they_fall_only_on_those_who_come_into_it() -> void:
	var d := _director(5)
	var hall: Warband = d.bands.filter(func(b: Warband) -> bool: return b.in_hall)[0]
	var host: Warband = _hosts(d)[0]
	host.pos = hall.post + Vector2(0, 30)
	expect_false(d.bandits.hall_allows(hall, host), "outside: let be")
	host.pos = hall.post
	expect(d.bandits.hall_allows(hall, host), "inside: they fight")
