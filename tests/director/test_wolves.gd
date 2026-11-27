extends TestCase


func _director(seed_value := 3, event := "") -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "day": 4, "start_id": "south_ford", "minutes": 18.0})
	if event != "":
		raid.event = event
	var d := RaidDirector.new(raid, {"host": 0.0, "bandits": 0.0, "order": 0.0, "beasts": 1.0}, Dice.new(seed_value))
	d.populate()
	return d


func _packs(d: RaidDirector) -> Array:
	return d.bands.filter(func(b: Warband) -> bool: return b.faction == "beasts")


func when_wolves_come_up_then_each_pack_starts_at_a_den() -> void:
	var d := _director()
	for b in _packs(d):
		var near := false
		for den in d.raid.map.dens:
			if b.pos.distance_to(den.pos) < 6.0:
				near = true
		expect(near, str(b.pos))
		expect_eq(b.objective_kind(), "prowl")


func when_two_of_a_pack_are_killed_then_the_rest_run() -> void:
	var d := _director()
	var pack: Warband = _packs(d)[0]
	d.report_death(pack.id, 0, true, pack.pos)
	expect_false(pack.breaking)
	d.report_death(pack.id, 1, true, pack.pos)
	expect(pack.breaking)


func when_old_greymane_falls_then_his_pack_scatters() -> void:
	var d := _director()
	var pack: Warband = _packs(d)[0]
	pack.title = "Old Greymane"
	d.report_death(pack.id, 0, true, pack.pos)
	expect(pack.breaking)
	expect_eq(pack.called(), "Old Greymane's pack")


func when_a_pack_smells_a_fresh_body_then_it_goes_to_feed_and_guards_the_kill() -> void:
	var d := _director(5)
	var pack: Warband = _packs(d)[0]
	var body_id := d.raid.add_body(pack.pos + Vector2(10, 0), [] as Array[Item], "Marauder (the Hill Bandits)")
	d.raid.elapsed = 10.0
	d.step()
	expect_eq(pack.objective_kind(), "feed")
	expect_eq(pack.feeding, body_id)
	expect_eq(pack.aggression, 1, "wary while it feeds: it fights if you come close")
	for i in int(FeedObjective.FEED_TIME) + 30:
		pack.objective.step(pack, d)
		pack.pos = pack.pos.move_toward(pack.dest, 3.0) if pack.has_dest else pack.pos
		if pack.objective_kind() == "prowl":
			break
	expect_eq(pack.objective_kind(), "prowl")
	expect(d.wolves.eaten.has(body_id))


func when_a_body_is_old_or_a_wolf_s_then_no_pack_comes_to_it() -> void:
	var d := _director(5)
	var pack: Warband = _packs(d)[0]
	d.raid.add_body(pack.pos + Vector2(5, 0), [] as Array[Item], "Wolf (Wolves)")
	d.raid.elapsed = 10.0
	d.step()
	expect_eq(pack.objective_kind(), "prowl")
	d.raid.add_body(pack.pos + Vector2(5, 0), [] as Array[Item], "Levy (the Duke's Host)")
	d.raid.elapsed = 10.0 + RaidWolves.FRESH + 1.0
	d.step()
	expect_eq(pack.objective_kind(), "prowl")


func when_it_is_a_wolves_day_then_more_packs_come_down() -> void:
	var calm := 0
	var wolves := 0
	for s in 10:
		calm += _packs(_director(s)).size()
		wolves += _packs(_director(s, "wolves")).size()
	expect(wolves >= calm + 15, "%d against %d" % [wolves, calm])
