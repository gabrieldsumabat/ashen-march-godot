extends TestCase


## A house 8 m by 6 m in the middle of a 30 m yard, its door 1 m wide in the middle of its front
## (south) wall, as VillagePlan describes one.
func _house() -> PlanBuilding:
	var b := PlanBuilding.new()
	b.id = "house"
	b.piece = "house"
	b.size = Vector2(8, 6)
	b.thick = 0.3
	b.openings = {"front": [["door", 4.0, 1.0]]}
	return b


## A village of the one house.
func _with(b: PlanBuilding) -> VillagePlan:
	var plan := VillagePlan.new()
	plan.buildings = [b]
	return plan


## The yard with the house's walls drawn on it, and its doorway open.
func _yard(b: PlanBuilding) -> NavGrid:
	var nav := NavGrid.blank(15.0)
	for run: Array in b.wall_runs().walls:
		nav.draw_line(run[0], run[1], 0.5, true)
	for way: Array in b.ways_through(0.9):
		nav.draw_line(way[0], way[1], 0.2)
	return nav


func _outside() -> Vector2:
	return Vector2(0, 12)


func when_a_house_has_an_open_door_then_it_breaks_no_rule() -> void:
	var b := _house()
	var nav := _yard(b)
	var ground := nav.ground_from(_outside())
	expect(MapRules.ways_in(nav, ground, b).is_empty())
	expect(MapRules.rooms(nav, ground, b).is_empty())
	expect(MapRules.squeezes(nav, ground, nav.ground_from(_outside(), true), b).is_empty())


func when_a_barrel_stands_in_the_doorway_then_the_way_in_is_blocked() -> void:
	var b := _house()
	var nav := _yard(b)
	nav.shut_box(Vector2(-0.4, 2.3), Vector2(0.4, 3.7), NavGrid.BODY)
	var ground := nav.ground_from(_outside())
	var broken := MapRules.ways_in(nav, ground, b)
	expect_eq(broken.size(), 1)
	expect(str(broken[0].text).contains("inside"), str(broken))
	expect_false(MapRules.rooms(nav, ground, b).is_empty(), "and its whole floor is cut off")


func when_a_wall_cuts_a_room_off_then_its_floor_cannot_be_walked_to() -> void:
	var b := _house()
	var nav := _yard(b)
	nav.draw_line(Vector2(-1.5, -3), Vector2(-1.5, 3), 0.4, true)
	var broken := MapRules.rooms(nav, nav.ground_from(_outside()), b)
	expect_eq(broken.size(), 1)
	expect((broken[0].at as Vector2).x < -1.5, "the room to the west: %s" % str(broken[0].at))


func when_a_small_gap_behind_a_chest_is_cut_off_then_it_is_not_a_room() -> void:
	var b := _house()
	var nav := _yard(b)
	nav.draw_line(Vector2(-3.4, -1.6), Vector2(-2.6, -1.6), 0.3, true)
	nav.draw_line(Vector2(-2.6, -1.6), Vector2(-2.6, -2.6), 0.3, true)
	expect(MapRules.rooms(nav, nav.ground_from(_outside()), b).is_empty())


func when_the_only_way_in_is_past_a_bench_then_it_is_a_squeeze() -> void:
	var b := _house()
	var nav := _yard(b)
	for c in nav.draw_line(Vector2(-1.0, 2.2), Vector2(1.0, 2.2), 0.3, true):
		nav.put(c, false)
		nav.mark_tight(c)
	var ground := nav.ground_from(_outside())
	var easy := nav.ground_from(_outside(), true)
	expect(MapRules.ways_in(nav, ground, b).is_empty(), "a man can get in")
	expect_eq(MapRules.squeezes(nav, ground, easy, b).size(), 1, "but only by brushing past")


func when_a_chest_stands_by_open_floor_then_it_can_be_searched() -> void:
	var b := _house()
	var nav := _yard(b)
	nav.shut_box(Vector2(2.0, -2.0), Vector2(2.6, -1.4), NavGrid.BODY)
	expect(MapRules.searchable(nav, nav.ground_from(_outside()), [{"id": "chest", "pos": Vector2(2.3, -1.7)}], _with(b)).is_empty())


func when_a_chest_is_walled_in_then_it_cannot_be_searched() -> void:
	var b := _house()
	var nav := _yard(b)
	nav.draw_line(Vector2(-1.5, -3), Vector2(-1.5, 3), 0.4, true)
	var broken := MapRules.searchable(nav, nav.ground_from(_outside()), [{"id": "chest", "pos": Vector2(-3.4, 0)}], _with(b))
	expect_eq(broken.size(), 1, "the yard is a pace away through the wall, and does not count")
	if not broken.is_empty():
		expect(str(broken[0].text).contains("chest"))


func when_a_guards_post_is_inside_a_wall_then_it_is_not_open_ground() -> void:
	var b := _house()
	var nav := _yard(b)
	var ground := nav.ground_from(_outside())
	var places := [{"what": "a guard's post", "at": Vector2(4, 0)}, {"what": "where the roads meet", "at": _outside()}]
	var broken := MapRules.places_open(nav, ground, places)
	expect(broken.is_empty(), "a post in the wall has open ground a pace from it: %s" % str(broken))
	nav.shut_box(Vector2(2, -2), Vector2(6, 2), 0.0)
	broken = MapRules.places_open(nav, nav.ground_from(_outside()), places)
	expect_eq(broken.size(), 1, "one in the middle of a block of stone has none")


func when_a_floor_is_raised_a_step_then_it_is_a_platform_no_walker_climbs() -> void:
	var b := _house()
	var nav := _yard(b)
	var heights := {}
	for c in MapRules._floor(nav, b):
		heights[c] = 0.18 if nav.middle_of(c).x < -1.5 else 0.02
	var broken := MapRules.platforms(nav, heights, b)
	expect_eq(broken.size(), 1)
	expect(str(broken[0].text).contains("0.16"), str(broken[0].text))


func when_a_bench_and_a_table_stand_on_a_floor_then_they_are_not_platforms() -> void:
	var b := _house()
	var nav := _yard(b)
	var heights := {}
	for c in MapRules._floor(nav, b):
		var at := nav.middle_of(c)
		heights[c] = 0.02
		if absf(at.y) < 0.15 and absf(at.x) < 1.5:
			heights[c] = 0.47
		if absf(at.y - 1.0) < 0.4 and absf(at.x) < 1.5:
			heights[c] = 0.8
	expect(MapRules.platforms(nav, heights, b).is_empty())


func when_a_map_is_asked_for_its_places_then_every_way_in_out_and_post_is_among_them() -> void:
	var places := MapRules.places_of(MapDb.get_map("dunmere"))
	var whats := places.map(func(p: Dictionary) -> String: return str(p.what))
	expect(whats.any(func(w: String) -> bool: return w.ends_with("(start)")))
	expect(whats.any(func(w: String) -> bool: return w.ends_with("(exit)")))
	expect_has(whats, "the boss's place")
	expect_has(whats, "a guard's post")


func when_dunmere_is_laid_out_then_its_plan_keeps_the_rules_a_plan_can_be_held_to() -> void:
	var plan := MapDb.village("dunmere")
	var nav := NavGrid.of_layout(MapDb.layout("dunmere"), NavGrid.CELL, 0.34)
	for b in plan.buildings:
		for way: Array in b.ways_through(0.9):
			nav.draw_line(way[0], way[1], 0.2)
	var ground := nav.ground_from(plan.hub)
	var broken: Array[Dictionary] = []
	for b in plan.buildings:
		broken.append_array(MapRules.ways_in(nav, ground, b))
		broken.append_array(MapRules.rooms(nav, ground, b))
	broken.append_array(MapRules.places_open(nav, ground, MapRules.places_of(MapDb.get_map("dunmere"))))
	var stood := []
	for c in plan.containers():
		stood.append({"id": "%s in %s" % [c.kind, c.building], "pos": c.pos})
	broken.append_array(MapRules.searchable(nav, ground, stood, plan))
	expect(broken.is_empty(), "\n".join(broken.map(func(f: Dictionary) -> String: return "%s at %s: %s" % [f.rule, str(f.at), f.text])))


func _crossed_by(road: Array) -> VillagePlan:
	var plan := VillagePlan.new()
	plan._read({"id": "test", "half": 40.0, "buildings": [], "roads": [{"width": 2.0, "points": road}],
		"ditches": [{"width": 3.0, "points": [[-30, 10], [30, 10]]}]}, VillagePlan._json(VillagePlan.PIECES))
	return plan


func when_a_road_crosses_a_ditch_square_to_the_compass_then_its_bridge_breaks_no_rule() -> void:
	expect(MapRules.bridges(_crossed_by([[0, -20], [0, 30]])).is_empty())


func when_a_road_crosses_a_ditch_askew_then_its_bridge_is_a_fault() -> void:
	var broken := MapRules.bridges(_crossed_by([[-8, -20], [6, 30]]))
	expect_eq(broken.size(), 1)
	expect_eq(broken[0].rule, "bridges")
	expect_near(broken[0].at.y, 10.0, 0.01, "at the crossing")


func when_dunmere_is_laid_out_then_every_bridge_is_square_to_the_compass() -> void:
	expect(MapRules.bridges(MapDb.village("dunmere")).is_empty())


## A plan with one hovel at a place, on a hill whose level top is 20 m square about the middle.
func _on_a_hill(house_at: Array, walls := []) -> VillagePlan:
	var plan := VillagePlan.new()
	plan._read({"id": "test", "half": 60.0, "roads": [], "walls": walls,
		"buildings": [{"piece": "hovel", "id": "hut", "at": house_at, "faces": [house_at[0], house_at[1] + 10]}],
		"relief": [{"kind": "mound", "outline": [[-10, -10], [10, -10], [10, 10], [-10, 10]], "height": 4.0, "bank": 8.0}]}, VillagePlan._json(VillagePlan.PIECES))
	return plan


func when_a_house_stands_on_the_level_top_of_a_hill_then_it_breaks_no_rule() -> void:
	expect(MapRules.level(_on_a_hill([0, 0])).is_empty())


func when_a_house_stands_on_a_hillside_then_the_ground_falls_under_it() -> void:
	var broken := MapRules.level(_on_a_hill([13, 0]))
	expect_eq(broken.size(), 1)
	expect_eq(broken[0].rule, "level")
	expect(str(broken[0].text).contains("falls"), str(broken[0].text))


func when_a_wall_runs_down_a_hillside_then_its_lengths_are_not_on_level_ground() -> void:
	var down := [{"of": "yard", "points": [[-6, 30], [6, 30]]}, {"of": "yard", "points": [[30, 0], [11, 0]]}]
	var broken := MapRules.level(_on_a_hill([0, 0], down))
	expect_false(broken.is_empty())
	for fault in broken:
		expect(absf(fault.at.y) < 1.0, "only the wall down the hill, not the one on the flat: %s" % str(fault.at))


func when_a_place_is_to_be_indoors_then_it_is_a_fault_only_when_no_building_is_over_it() -> void:
	var plan := _on_a_hill([0, 0])
	expect_eq(plan.buildings[plan.building_index(Vector2(0.5, 0.5))].id, "hut")
	expect_eq(plan.building_index(Vector2(8, 8)), -1)
	expect(MapRules.indoors(plan, [{"what": "a seat", "at": Vector2(0.5, 0.5), "indoors": true}, {"what": "a post", "at": Vector2(8, 8)}]).is_empty())
	var broken := MapRules.indoors(plan, [{"what": "a seat", "at": Vector2(8, 8), "indoors": true}])
	expect_eq(broken.size(), 1)
	expect_eq(broken[0].rule, "indoors")


func when_dunmere_is_laid_out_then_all_that_is_built_stands_level_and_every_leader_has_a_house_to_sit_in() -> void:
	var plan := MapDb.village("dunmere")
	var broken := MapRules.level(plan) + MapRules.indoors(plan, MapRules.places_of(MapDb.get_map("dunmere")))
	expect(broken.is_empty(), "\n".join(broken.map(func(f: Dictionary) -> String: return "%s at %s: %s" % [f.rule, str(f.at), f.text])))
