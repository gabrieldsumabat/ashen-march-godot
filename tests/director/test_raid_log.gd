extends TestCase


func _director() -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 4, "day": 1, "start_id": "south_ford", "minutes": 18.0})
	var d := RaidDirector.new(raid, {FactionDb.HOST: 1.0, FactionDb.BANDITS: 1.0, FactionDb.THE_ORDER: 0.0}, Dice.new(4))
	d.populate()
	return d


func _kinds(d: RaidDirector) -> Array:
	return d.record.events.map(func(e: Dictionary) -> String: return str(e.kind))


func when_the_raid_begins_then_every_party_on_the_map_is_logged_as_come() -> void:
	var d := _director()
	d.step()
	expect_eq(_kinds(d).count("arrived"), d.bands.size())
	expect_eq(d.record.bands.size(), d.bands.size())


func when_a_man_falls_then_the_log_says_who_and_where() -> void:
	var d := _director()
	d.step()
	var b := d.bands[0]
	d.report_death(b.id, 0, true, Vector2(3, 4))
	var death: Dictionary = d.record.events.filter(func(e: Dictionary) -> bool: return e.kind == "death")[0]
	expect_eq(death.band, b.id)
	expect_eq(death.at, [3.0, 4.0])
	expect(str(death.text).ends_with("falls to you"), str(death.text))


func when_a_party_breaks_then_the_log_notes_it_once() -> void:
	var d := _director()
	d.step()
	d.bands[0].breaking = true
	d.step()
	d.step()
	expect_eq(_kinds(d).count("broke"), 1)


func when_a_frame_is_taken_then_each_party_standing_is_in_it_and_the_next_waits() -> void:
	var d := _director()
	d.record.frame(0.0, d.bands, {}, [Vector2(1, 2)] as Array[Vector2])
	expect_eq(d.record.frames[0].bands.size(), d.bands.size())
	expect_eq(d.record.frames[0].players, [[1.0, 2.0]])
	expect_false(d.record.frame_due(RaidLog.FRAME_EVERY - 0.5))
	expect(d.record.frame_due(RaidLog.FRAME_EVERY))


func when_the_log_is_written_then_it_carries_the_map_drawn_plainly() -> void:
	var d := _director()
	d.step()
	var data := d.record.to_data(d.raid.map, MapDb.village(d.raid.map_id), "extracted")
	expect(not data.map.buildings.is_empty(), "buildings")
	expect(not data.map.roads.is_empty(), "roads")
	expect(not data.map.ways.is_empty(), "ways in and out")
	expect(JSON.stringify(data).length() > 0)


func when_a_party_drops_in_and_out_of_blows_then_its_fight_is_logged_once_until_a_lull() -> void:
	var record := RaidLog.new()
	var b := Warband.of(FactionDb.HOST, ["host_levy", "host_levy"])
	b.id = 1
	var list: Array[Warband] = [b]
	record.watch(0.0, list)
	for s in 6:
		b.engaged = s % 2 == 0
		record.watch(1.0 + s, list)
	b.engaged = false
	record.watch(20.0, list)
	var kinds := record.events.map(func(e: Dictionary) -> String: return str(e.kind))
	expect_eq(kinds.count("fight"), 1)
	expect_eq(kinds.count("calm"), 1)


func when_two_of_the_dukes_parties_are_named_then_each_has_its_own_name() -> void:
	var a := Warband.of(FactionDb.HOST, ["host_levy"])
	a.id = 3
	a.template = "patrol"
	var b := Warband.of(FactionDb.HOST, ["host_levy"])
	b.id = 4
	b.template = "patrol"
	expect_eq(RaidLog.name_of(a), "the Duke's patrol #3")
	expect_ne(RaidLog.name_of(a), RaidLog.name_of(b))
