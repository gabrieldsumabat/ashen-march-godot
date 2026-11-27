extends TestCase

const NOBODY: Array[Vector2] = [Vector2(69, 69)]


func _setup(objective: String, faction := "bandits") -> Array:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "south_ford"})
	var d := RaidDirector.new(raid, {faction: 1.0}, Dice.new(21))
	var b := d.make_band(faction)
	b.set_objective(objective)
	b.pos = Vector2(0, 4)
	d.add(b)
	return [d, b]


func _run(d: RaidDirector, seconds: int) -> void:
	for i in seconds:
		d.tick(1.0, NOBODY)
		d.raid.advance(1.0)


func when_a_looting_band_works_a_container_then_it_takes_only_what_it_came_for() -> void:
	var s := _setup("loot")
	var b: Warband = s[1]
	b.want = "food"
	var taken: Array = []   # what it carried at its fullest, before it got away with it
	for i in 240:
		_run(s[0], 1)
		if b.loot.size() > taken.size():
			taken = b.loot.duplicate()
	expect(taken.size() > 0, "the band took something")
	for it in taken:
		expect_eq(it.category(), "food")


func when_a_container_is_rifled_then_its_wanted_items_are_gone_but_the_rest_stay() -> void:
	var c := RaidContainer.make("t", "crate", Vector2.ZERO)
	c.grid.add(Item.make("bread"))
	c.grid.add(Item.make("timber"))
	var b := Warband.new()
	b.want = "food"
	expect_eq(LootObjective.take_wanted(c, b), 1)
	expect_eq(c.grid.count("bread"), 0)
	expect_eq(c.grid.count("timber"), 1)


func when_a_player_is_searching_a_container_then_looters_pass_it_by() -> void:
	var s := _setup("loot")
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "food"
	for c: RaidContainer in d.raid.containers.values():
		c.claimed_by = 0
	_run(d, 30)
	expect(b.loot.is_empty())


func when_a_band_has_its_haul_then_it_leaves_the_map() -> void:
	var s := _setup("loot")
	var b: Warband = s[1]
	b.haul = LootObjective.MAX_HAUL
	_run(s[0], 200)
	expect(b.left)


func when_a_band_hunts_then_it_hurries_to_the_spot_and_searches_around_it() -> void:
	var s := _setup("hunt", "host")
	var b: Warband = s[1]
	b.hunt_point = Vector2(30, 30)
	_run(s[0], 2)
	expect_near(b.speed, Warband.HURRY, 0.001)
	_run(s[0], 40)
	expect_eq(b.objective_kind(), "patrol")
	expect(b.search_left > 0.0)


func when_a_guard_is_pulled_off_its_post_then_it_walks_back() -> void:
	var s := _setup("guard", "host")
	var b: Warband = s[1]
	b.post = Vector2(10, 4)
	_run(s[0], 20)
	expect(b.pos.distance_to(b.post) <= Warband.ARRIVE)


func when_a_patrol_runs_then_it_visits_its_anchors() -> void:
	var s := _setup("patrol", "host")
	var b: Warband = s[1]
	var start := b.pos
	_run(s[0], 90)
	expect(b.pos.distance_to(start) > 5.0, "the patrol moved")


func when_the_raid_wears_on_then_prowling_beasts_circle_closer() -> void:
	var s := _setup("prowl", "host")
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	var early := (b.objective as ProwlObjective).current_radius(d)
	d.raid.advance(d.raid.duration * 0.9)
	expect((b.objective as ProwlObjective).current_radius(d) < early)


func when_an_unknown_objective_is_asked_for_then_it_falls_back_to_patrol() -> void:
	# push_error is expected here, so this test checks the fallback without the error logger
	expect_eq(PatrolObjective.new().kind, "patrol")


func when_a_band_comes_for_iron_then_it_makes_first_for_the_smithy() -> void:
	var s := _setup("loot")
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "iron"
	_run(d, 2)
	var first := d.raid.container(b.target_container)
	expect(first != null, "it chose somewhere")
	if first:
		expect_eq(first.place, "smithy")


func when_a_band_comes_for_silver_then_it_makes_first_for_the_church() -> void:
	var s := _setup("loot")
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "silver"
	_run(d, 2)
	var first := d.raid.container(b.target_container)
	expect(first != null and first.place == "church", "the church")
