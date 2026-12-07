extends TestCase


const ROLLS := 300


func _worth_of(table: String, quality: float, place := "") -> float:
	var worth := 0.0
	for s in ROLLS:
		for it in LootRoller.roll(table, 1, Dice.new(s), 1.0, place, quality):
			worth += it.value()
	return worth


func _count_of(table: String, quality: float, item_id: String) -> int:
	var n := 0
	for s in ROLLS:
		for it in LootRoller.roll(table, 1, Dice.new(s), 1.0, "", quality):
			if it.id == item_id:
				n += 1
	return n


func when_a_place_is_within_eighty_metres_of_the_gate_then_its_quality_is_the_best() -> void:
	expect_near(LootQuality.at(0.0), 1.0, 0.001)
	expect_near(LootQuality.at(LootQuality.RICH_WITHIN), 1.0, 0.001)


func when_a_place_is_two_hundred_metres_off_or_more_then_its_quality_is_the_worst() -> void:
	expect_near(LootQuality.at(LootQuality.POOR_FROM), 0.0, 0.001)
	expect_near(LootQuality.at(400.0), 0.0, 0.001)


func when_a_place_is_between_then_its_quality_falls_off_evenly() -> void:
	expect_near(LootQuality.at(140.0), 0.5, 0.001)
	expect(LootQuality.at(100.0) > LootQuality.at(160.0))


func when_the_distance_is_named_then_it_is_rich_good_fair_or_poor() -> void:
	expect_eq(LootQuality.band(58.0), "rich")
	expect_eq(LootQuality.band(100.0), "good")
	expect_eq(LootQuality.band(150.0), "fair")
	expect_eq(LootQuality.band(175.0), "poor")


func when_a_container_is_in_a_hold_then_the_castle_does_not_better_it() -> void:
	var map := {"castle": {"gate_pos": Vector2(46, -68)}}
	expect_eq(LootQuality.of(map, LootQuality.HOLD, Vector2(46, -60)), LootQuality.NONE)
	expect_near(LootQuality.of(map, "hall", Vector2(46, -60)), 1.0, 0.001)


func when_a_map_has_no_castle_then_nothing_is_graded() -> void:
	expect_eq(LootQuality.of({}, "hall", Vector2.ZERO), LootQuality.NONE)


func when_dunmere_is_measured_then_the_mayors_house_is_rich_and_the_burners_are_poor() -> void:
	var map := MapDb.get_map("dunmere")
	var gate: Vector2 = map.castle.gate_pos
	expect_eq(LootQuality.band(gate.distance_to(MapDb.zone_in(map, "mayor").pos)), "rich")
	expect_eq(LootQuality.band(gate.distance_to(MapDb.zone_in(map, "reeve_hall").pos)), "rich")
	expect_eq(LootQuality.band(gate.distance_to(MapDb.zone_in(map, "smithy").pos)), "good")
	expect_eq(LootQuality.band(gate.distance_to(MapDb.zone_in(map, "burners").pos)), "poor")


func when_a_chest_stands_by_the_castle_then_it_holds_more_than_one_far_from_it() -> void:
	var rich := _worth_of("chest", 1.0)
	var plain := _worth_of("chest", LootQuality.NONE)
	var poor := _worth_of("chest", 0.0)
	expect(rich > plain * 1.2, "by the castle %.0f, ungraded %.0f" % [rich, plain])
	expect(poor < plain * 0.85, "far off %.0f, ungraded %.0f" % [poor, plain])


func when_quality_is_given_then_the_table_stays_the_same_table() -> void:
	var allowed := {}
	for row: Array in LootTables.TABLES.chest.items:
		allowed[str(row[0])] = true
	for s in 60:
		for it in LootRoller.roll("chest", 1, Dice.new(s), 1.0, "", 1.0):
			expect(allowed.has(it.id), "%s is not a chest's" % it.id)


func when_quality_is_the_best_then_the_richer_rows_of_harder_maps_open() -> void:
	expect_eq(_count_of("armoury", LootQuality.NONE, "greatsword"), 0)
	expect_eq(_count_of("armoury", 0.4, "greatsword"), 0)
	expect(_count_of("armoury", 1.0, "greatsword") > 0, "a greatsword is a tier three row")
	expect(_count_of("armoury", 0.6, "war_hammer") > 0, "a war hammer is a tier two row")
	expect_eq(_count_of("armoury", 0.6, "greatsword"), 0)


func when_quality_is_the_worst_then_a_chest_still_holds_something_some_of_the_time() -> void:
	expect(_worth_of("chest", 0.0) > 0.0)


func when_rolled_twice_with_the_same_seed_and_quality_then_the_loot_matches() -> void:
	var a := LootRoller.roll("coffer", 1, Dice.new(8), 1.0, "strongroom", 0.7)
	var b := LootRoller.roll("coffer", 1, Dice.new(8), 1.0, "strongroom", 0.7)
	expect_eq(a.map(func(it: Item) -> String: return it.id), b.map(func(it: Item) -> String: return it.id))


func when_a_raid_is_set_up_then_a_chest_by_the_castle_is_worth_more_than_one_far_off() -> void:
	var near := 0.0
	var near_n := 0
	var far := 0.0
	var far_n := 0
	for s in 12:
		var raid := RaidSetup.create({"map_id": "dunmere", "seed": s})
		var gate: Vector2 = raid.map.castle.gate_pos
		for c: RaidContainer in raid.containers.values():
			if c.kind != "chest" or c.place == LootQuality.HOLD or c.is_locked():
				continue
			var worth := 0.0
			for it in c.grid.items():
				worth += it.value()
			if gate.distance_to(c.pos) < LootQuality.RICH_WITHIN:
				near += worth
				near_n += 1
			elif gate.distance_to(c.pos) > 140.0:
				far += worth
				far_n += 1
	expect(near_n > 0 and far_n > 0, "chests near (%d) and far (%d)" % [near_n, far_n])
	expect(near / near_n > far / far_n * 1.2, "a chest near %.0f, far %.0f" % [near / maxi(1, near_n), far / maxi(1, far_n)])
