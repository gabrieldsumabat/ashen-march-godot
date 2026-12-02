extends TestCase


func _raid(seed_value := 5, extra := {}) -> RaidState:
	var opts := {"map_id": "dunmere", "seed": seed_value, "day": 2, "start_id": "south_ford"}
	opts.merge(extra, true)
	return RaidSetup.create(opts)


func when_two_raids_share_a_seed_then_every_container_holds_the_same() -> void:
	var a := _raid(11)
	var b := _raid(11)
	for id in a.containers:
		expect_eq(_ids(a.container(id).grid), _ids(b.container(id).grid), id)


# The map is static; only the loot changes between raids.
func when_two_raids_have_different_seeds_then_containers_stay_put_but_loot_changes() -> void:
	var a := _raid(1)
	var b := _raid(2)
	expect_eq(a.containers.keys(), b.containers.keys())
	var differ := 0
	for id in a.containers:
		expect_eq(a.container(id).pos, b.container(id).pos)
		if _ids(a.container(id).grid) != _ids(b.container(id).grid):
			differ += 1
	expect(differ > 5, "loot should change with the seed (%d containers differed)" % differ)


func when_a_container_lists_extras_then_they_are_always_inside() -> void:
	for s in 10:
		# at least one: the toolbox table can roll a second pair by chance
		expect(_raid(s).container("smithy_toolbox").grid.count("tongs") >= 1, "seed %d" % s)


func when_a_raid_is_set_up_then_exactly_one_road_is_open_and_it_is_not_the_start() -> void:
	for s in 30:
		var r := _raid(s)
		expect_ne(r.road_open, "south_ford")
		expect_eq(MapDb.exit_def("dunmere", r.road_open).rule, "road")


func when_a_trader_is_held_then_they_are_the_only_captive_on_any_seed() -> void:
	for s in 20:
		expect_eq(_raid(s).captives.keys(), ["osric"], "seed %d" % s)


func when_every_trader_is_home_then_nobody_is_held_captive() -> void:
	expect(_raid(3, {"rescued": {"osric": true}}).captives.is_empty())
	expect(RaidSetup.create({"map_id": "abbey", "seed": 3, "day": 2, "start_id": str(MapDb.get_map("abbey").starts[0].id)}).captives.is_empty())


func when_minutes_are_overridden_then_the_raid_length_follows() -> void:
	expect_near(_raid(1, {"minutes": 2.0}).duration, 120.0, 0.01)


func when_no_override_then_the_raid_length_comes_from_the_map() -> void:
	expect_near(_raid(1).duration, 18.0 * 60.0, 0.01)


func when_abundance_is_low_then_less_is_found() -> void:
	var rich := 0
	var poor := 0
	for s in 10:
		rich += _total_items(_raid(s, {"abundance": 1.0}))
		poor += _total_items(_raid(s, {"abundance": 0.3}))
	expect(poor < rich, "picked-clean maps hold less (%d vs %d)" % [poor, rich])


func _total_items(r: RaidState) -> int:
	var n := 0
	for id in r.containers:
		n += r.container(id).grid.entries.size()
	return n


func _ids(g: ItemGrid) -> Array:
	return g.items().map(func(it: Item) -> String: return "%s×%d" % [it.id, it.count])


func when_the_raid_begins_then_it_is_light_and_by_its_end_it_is_near_dark() -> void:
	var r := RaidState.new()
	r.duration = 1000.0
	r.elapsed = 100.0
	expect_near(r.darkness(), 0.0, 0.001)
	r.elapsed = 650.0
	expect(r.darkness() > 0.3 and r.darkness() < 0.7)
	r.elapsed = 1000.0
	expect_near(r.darkness(), 1.0, 0.001)
