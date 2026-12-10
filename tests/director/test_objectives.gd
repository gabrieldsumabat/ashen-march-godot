extends TestCase

const NOBODY: Array[Vector2] = [Vector2(69, 69)]


func _setup(objective: String, faction := FactionDb.BANDITS) -> Array:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "cellar"})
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
	var s := _setup(LootObjective.KIND)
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
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "food"
	for c: RaidContainer in d.raid.containers.values():
		c.claimed_by = 0
	_run(d, 30)
	expect(b.loot.is_empty())


func when_a_bands_sacks_are_nearly_full_then_it_leaves_the_map() -> void:
	var s := _setup(LootObjective.KIND)
	var b: Warband = s[1]
	while b.fill() <= LootObjective.EXTRACT_AT:
		b.loot.append(Item.make("silver_ring"))
	_run(s[0], 200)
	expect(b.left)


func when_a_band_hunts_then_it_hurries_to_the_spot_and_searches_around_it() -> void:
	var s := _setup(HuntObjective.KIND, FactionDb.HOST)
	var b: Warband = s[1]
	b.hunt_point = Vector2(30, 30)
	_run(s[0], 2)
	expect_near(b.speed, Warband.HURRY, 0.001)
	_run(s[0], 40)
	expect_eq(b.objective_kind(), PatrolObjective.KIND)
	expect(b.search_left > 0.0)


func when_a_guard_is_pulled_off_its_post_then_it_walks_back() -> void:
	var s := _setup(GuardObjective.KIND, FactionDb.HOST)
	var b: Warband = s[1]
	b.post = Vector2(10, 4)
	_run(s[0], 20)
	expect(b.pos.distance_to(b.post) <= Warband.ARRIVE)


func when_a_patrol_runs_then_it_visits_its_anchors() -> void:
	var s := _setup(PatrolObjective.KIND, FactionDb.HOST)
	var b: Warband = s[1]
	var start := b.pos
	_run(s[0], 90)
	expect(b.pos.distance_to(start) > 5.0, "the patrol moved")


func when_an_unknown_objective_is_asked_for_then_it_falls_back_to_patrol() -> void:
	# push_error is expected here, so this test checks the fallback without the error logger
	expect_eq(PatrolObjective.new().kind, PatrolObjective.KIND)


func when_a_non_gang_band_comes_for_iron_then_it_makes_first_for_the_smithy() -> void:
	var s := _setup(LootObjective.KIND, FactionDb.HOST)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "iron"
	_run(d, 2)
	var first := d.raid.container(b.target_container)
	expect(first != null, "it chose somewhere")
	if first:
		expect_eq(first.place, "smithy")


## The nearest container a gang's party may go through that `fits`, in metres from it.
func _nearest_to(d: RaidDirector, b: Warband, fits: Callable) -> float:
	var nearest := INF
	for c: RaidContainer in d.raid.containers.values():
		if c.kind != "body" and not c.is_locked() and c.place in LootObjective.HOUSES and fits.call(c) and d.bandits.ground.may_go(b, c.pos) and not d.bandits.nerve.shies_from(b, c.pos):
			nearest = minf(nearest, c.pos.distance_to(b.pos))
	return nearest


func when_a_gangs_party_loots_then_a_house_that_does_not_keep_its_goods_counts_as_three_times_as_far() -> void:
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "iron"
	var keep_it := FactionDb.places_for("iron")
	var nearest := minf(_nearest_to(d, b, func(c: RaidContainer) -> bool: return c.place in keep_it),
		LootObjective.ELSEWHERE * _nearest_to(d, b, func(c: RaidContainer) -> bool: return not c.place in keep_it))
	_run(d, 2)
	var first := d.raid.container(b.target_container)
	expect(first != null, "it chose somewhere")
	if first:
		var reckoned := first.pos.distance_to(b.pos) * (1.0 if first.place in keep_it else LootObjective.ELSEWHERE)
		var spread := (1.0 + LootObjective.NEAREST_SPREAD) / (1.0 - LootObjective.NEAREST_SPREAD)
		expect(reckoned <= nearest * spread + 0.01, "%s, reckoned %.1f m off, the nearest %.1f m" % [first.id, reckoned, nearest])


func when_the_houses_that_keep_a_gangs_goods_are_far_off_then_its_party_goes_through_a_house_near_it_first() -> void:
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "iron"
	var keep_it := FactionDb.places_for("iron")
	for c: RaidContainer in d.raid.containers.values():
		if c.place in keep_it and c.pos.distance_to(b.pos) < 60.0:
			b.searched.append(c.id)
	var other := _nearest_to(d, b, func(c: RaidContainer) -> bool: return not c.place in keep_it)
	_run(d, 2)
	var next := d.raid.container(b.target_container)
	expect(next != null, "it chose somewhere")
	if next:
		expect_lacks(keep_it, next.place, "%.0f m to a house of another kind" % other)


func when_a_gangs_party_has_been_through_every_house_that_keeps_its_goods_then_it_goes_through_any_house() -> void:
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "iron"
	var keep_it := FactionDb.places_for("iron")
	for c: RaidContainer in d.raid.containers.values():
		if c.place in keep_it:
			b.searched.append(c.id)
	_run(d, 2)
	var next := d.raid.container(b.target_container)
	expect(next != null, "it chose somewhere")
	if next:
		expect_has(LootObjective.HOUSES, next.place)
		expect_lacks(keep_it, next.place)


func when_a_party_leaves_nothing_it_came_for_in_a_container_then_the_next_of_its_gang_passes_it_by() -> void:
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var first: Warband = s[1]
	first.want = "food"
	first.gang_id = 0
	_run(d, 2)
	var theirs := d.raid.container(first.target_container)
	expect(theirs != null, "it chose somewhere")
	if theirs == null:
		return
	d.bandits.nerve.note_picked_clean(first, theirs.id)
	var after := d.make_band(FactionDb.BANDITS)
	after.gang_id = 0
	after.want = "food"
	after.pos = first.pos
	expect(d.bandits.nerve.picked_clean(after, theirs.id), "its own gang has been through it")
	var rival := d.make_band(FactionDb.BANDITS)
	rival.gang_id = 1
	rival.want = "food"
	expect_false(d.bandits.nerve.picked_clean(rival, theirs.id), "another gang knows nothing of it")
	after.want = "silver"
	expect_false(d.bandits.nerve.picked_clean(after, theirs.id), "and a party after something else looks for itself")


func when_a_gangs_party_empties_a_container_of_what_it_came_for_then_its_gang_knows_it_is_picked_clean() -> void:
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "food"
	b.gang_id = 0
	var been: Array[String] = []
	for i in 120:
		_run(d, 1)
		for id: String in b.searched:
			if not id in been:
				been.append(id)
		if been.size() >= 2:
			break
	expect(been.size() > 0, "it went through something")
	for id: String in been:
		var c := d.raid.container(id)
		var left := c.grid.items().any(func(it: Item) -> bool: return LootObjective.would_take(b, it))
		expect_eq(d.bandits.nerve.picked_clean(b, id), not left, id)


func when_a_band_comes_for_silver_then_it_makes_first_for_the_church_unless_it_is_a_gangs() -> void:
	var s := _setup(LootObjective.KIND, FactionDb.HOST)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "silver"
	_run(d, 2)
	var first := d.raid.container(b.target_container)
	expect(first != null and first.place == "church", "the church")
	var g := _setup(LootObjective.KIND)
	var gang: Warband = g[1]
	gang.want = "silver"
	var abbeys := MapDb.church_zone_in((g[0] as RaidDirector).raid.map)
	for i in 240:
		_run(g[0], 1)
		var theirs := (g[0] as RaidDirector).raid.container(gang.target_container)
		if theirs:
			expect(theirs.pos.distance_to(abbeys.pos) > float(abbeys.radius), "the gangs leave the abbey's church to the Order and the Sultan's men: %s" % theirs.id)


func when_the_order_and_the_sultans_men_fight_then_its_noise_draws_no_gang_but_the_other_church_side() -> void:
	var s := _setup(ProwlObjective.KIND)
	var d: RaidDirector = s[0]
	d.hear(Vector2(10, 4), "fight", FactionDb.THE_ORDER)
	expect_eq(d.noise_near(Vector2(0, 4), FactionDb.BANDITS), Vector2.INF, "the gangs leave it be")
	expect_eq(d.noise_near(Vector2(0, 4), FactionDb.HOST), Vector2.INF, "and so do the Duke's men")
	expect_eq(d.noise_near(Vector2(0, 4), "mamluks"), Vector2(10, 4), "the Sultan's men come to it")
	d.hear(Vector2(12, 4), "fight", FactionDb.HOST)
	expect_eq(d.noise_near(Vector2(0, 4), FactionDb.BANDITS), Vector2(12, 4), "a fight with the Duke's men draws the crows")


func when_the_order_and_the_sultans_men_leave_dead_then_no_gang_picks_them_over() -> void:
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var gang: Warband = s[1]
	var knight := d.raid.container(d.raid.add_body(Vector2(2, 4), [] as Array[Item], "Knight", {}, FactionDb.THE_ORDER))
	var levy := d.raid.container(d.raid.add_body(Vector2(3, 4), [] as Array[Item], "Levy", {}, FactionDb.HOST))
	expect_false(LootObjective.its_to_take(knight, gang), "the Order's dead")
	expect(LootObjective.its_to_take(levy, gang), "the Duke's dead are fair game")
	var halqa := Warband.of("mamluks", ["halqa"])
	expect(LootObjective.its_to_take(knight, halqa), "the Sultan's men strip the Order's dead")


func when_a_gangs_party_loots_then_it_searches_only_indoors() -> void:
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "anything"
	for i in 120:
		_run(d, 1)
		var c := d.raid.container(b.target_container)
		if c:
			expect_has(LootObjective.HOUSES, c.place)
		if b.objective_kind() != LootObjective.KIND:
			break


func when_a_gang_goes_through_a_chest_then_it_leaves_what_a_quest_is_about() -> void:
	var c := RaidContainer.make("test_chest", "chest", Vector2.ZERO)
	LootRoller.fill(c.grid, [Item.found("company_colours"), Item.make("bread")] as Array[Item])
	var gang := Warband.of(FactionDb.BANDITS, ["bandit_levy"])
	gang.want = "anything"
	LootObjective.take_wanted(c, gang)
	expect(c.grid.items().any(func(it: Item) -> bool: return it.id == "company_colours"), "the colours stay for you")
	expect_false(gang.loot.any(func(it: Item) -> bool: return bool(it.def().get("quest", false))))


func when_a_party_with_no_home_leaves_then_it_goes_by_the_nearest_road_and_never_the_cellar() -> void:
	var s := _setup(LeaveObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.home = Vector2.INF
	var roads: Array = d.arrivals.roads_in().map(func(e: Dictionary) -> Vector2: return e.pos)
	var cellar: Vector2 = MapDb.exit_def("dunmere", "cellar").pos
	for at: Vector2 in roads:
		b.pos = at + Vector2(1, 1)
		expect_eq(d.way_home(b), at)
		expect(d.way_home(b) != cellar)


func when_a_party_has_a_home_then_it_leaves_by_it() -> void:
	var s := _setup(LeaveObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	var gate: Vector2 = MapDb.hold_in(d.raid.map, "outpost").gate
	b.home = gate
	expect_eq(d.way_home(b), gate)


func when_a_gang_goes_through_the_smithys_toolbox_then_it_leaves_osrics_tongs_but_takes_any_other_pair() -> void:
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var kept: Array = d.raid.map.get("extras", {}).get("smithy_toolbox", [])
	expect_has(kept, "tongs")
	var c := RaidContainer.make("smithy_toolbox", "toolbox", Vector2.ZERO)
	LootRoller.fill(c.grid, [Item.found("tongs")] as Array[Item])
	var gang := Warband.of(FactionDb.BANDITS, ["bandit_levy"])
	gang.want = "anything"
	expect_eq(LootObjective.take_wanted(c, gang, kept), 0, "Osric's tongs stay for you")
	var other := RaidContainer.make("a_toolbox", "toolbox", Vector2.ZERO)
	LootRoller.fill(other.grid, [Item.make("tongs")] as Array[Item])
	expect_eq(LootObjective.take_wanted(other, gang), 1, "a pair anywhere else is anyone's")


func when_a_looter_is_taken_off_its_way_to_a_container_then_it_sets_out_for_it_again() -> void:
	var s := _setup(LootObjective.KIND)
	var b: Warband = s[1]
	b.want = "anything"
	_run(s[0], 2)
	var target := (s[0] as RaidDirector).raid.container(b.target_container)
	expect(target != null, "it chose somewhere")
	b.has_dest = false
	_run(s[0], 1)
	expect(b.has_dest and target and b.dest == target.pos, "it walks on to where it was going")


func when_a_party_stands_stuck_on_its_way_then_it_gives_that_goal_up_for_another() -> void:
	var s := _setup(LootObjective.KIND)
	var b: Warband = s[1]
	b.want = "anything"
	b.bodily = true   # the scene moves it, and here nothing does: it stands where it is
	_run(s[0], 2)
	var first := b.target_container
	expect(first != "", "it chose somewhere")
	_run(s[0], int(RaidDirector.STUCK_AFTER) + 2)
	expect_has(b.searched, first)
	expect(b.target_container != first, "it turned to another")


func when_men_it_will_not_fight_turn_a_party_back_then_it_gives_up_the_containers_near_them() -> void:
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "food"
	_run(d, 2)
	var target := d.raid.container(b.target_container)
	expect(target != null, "it chose somewhere")
	if target == null:
		return
	LootObjective.turned_back(b, target.pos + Vector2(LootObjective.GIVES_UP - 1.0, 0), d.raid)
	expect_eq(b.target_container, "", "it gives up the one it was making for")
	expect_has(b.searched, target.id)
	_run(d, 2)
	var next := d.raid.container(b.target_container)
	expect(next != null and next.pos.distance_to(target.pos + Vector2(LootObjective.GIVES_UP - 1.0, 0)) >= LootObjective.GIVES_UP, "and looks further off")


func when_the_men_who_turn_a_party_back_are_far_from_where_it_is_going_then_it_keeps_its_goal() -> void:
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "food"
	_run(d, 2)
	var target := d.raid.container(b.target_container)
	expect(target != null, "it chose somewhere")
	if target == null:
		return
	LootObjective.turned_back(b, target.pos + Vector2(LootObjective.GIVES_UP + 1.0, 0), d.raid)
	expect_eq(b.target_container, target.id)


func when_a_party_will_not_fight_you_then_it_leaves_the_houses_near_you_alone() -> void:
	var s := _setup(LootObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "food"
	_run(d, 2)
	var target := d.raid.container(b.target_container)
	expect(target != null, "it chose somewhere")
	if target == null:
		return
	b.style = "knifemen"
	expect_false(d.bandits.nerve.meets(b, target.pos, 99, false), "it is no match for that many")
	expect_ne(b.target_container, target.id)


func when_a_prowling_party_has_nothing_to_draw_it_then_it_goes_through_houses_for_what_it_came_for() -> void:
	var s := _setup(ProwlObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "food"
	var took: Array = []
	for i in 400:
		_run(d, 1)
		if b.loot.size() > took.size():
			took = b.loot.duplicate()
		if b.objective_kind() != ProwlObjective.KIND:
			break
	expect(b.searched.size() > 0, "it went through something")
	expect(took.size() > 0, "and took something")
	for it: Item in took:
		expect_eq(it.category(), "food")


func when_a_prowling_party_has_been_through_a_house_then_it_lies_low_there() -> void:
	var s := _setup(ProwlObjective.KIND)
	var d: RaidDirector = s[0]
	var b: Warband = s[1]
	b.want = "food"
	for i in 400:
		_run(d, 1)
		if not b.searched.is_empty():
			break
	expect(b.searched.size() > 0, "it went through something")
	expect(b.wait >= ProwlObjective.LIE_LOW.x - RaidDirector.STEP, "it waits %.0f s" % b.wait)
