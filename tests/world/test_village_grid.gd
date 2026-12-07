extends TestCase

var plan := VillagePlan.load_plan("dunmere")
var grid := VillageGrid.build(plan)


func when_a_village_is_drawn_then_the_grid_covers_it_at_its_own_tile() -> void:
	expect_near(grid.tile, 0.5, 0.001)
	expect_near(grid.half_size(), plan.half, 0.001)
	expect_eq(grid.to_tile(Vector2(-plan.half + 0.1, -plan.half + 0.1)), Vector2i(0, 0))


func when_a_house_is_drawn_then_its_walls_stop_a_man_and_its_door_lets_him_in() -> void:
	var house := plan.building("c2")
	var runs := VillagePlan.wall_runs(house)
	var wall: Array = runs.walls[0]
	expect(grid.solid(grid.to_tile((wall[0] + wall[1]) / 2.0)), "the middle of a wall")
	var way: Array = runs.ways[0]
	expect_eq(grid.kind_at((way[0] + way[1]) / 2.0), TileLayout.DOOR)
	expect(grid.walkable_at(house.at), "its floor")
	expect_false(grid.sees(house.at + Vector2(0, 30), house.at), "nobody sees through its wall from the far side of the street")


func when_a_house_stands_under_its_roof_then_its_floor_is_sheltered_and_a_burnt_ones_is_not() -> void:
	var roofed: Dictionary = grid.data.roofed
	expect(roofed.has(grid.to_tile(plan.building("c2").at)), "a whole cottage")
	expect_false(roofed.has(grid.to_tile(plan.building("c1").at)), "a burnt one")


func when_a_man_would_go_into_any_building_then_there_is_a_way_from_the_green() -> void:
	for b in plan.buildings:
		var path := grid.path(plan.hub, b.at)
		expect(not path.is_empty() and path[path.size() - 1].distance_to(b.at) < 1.5, "%s (%s)" % [b.id, b.piece])


## A small village of its own, laid out as a village file would be: a road east to west, another
## north to south, and whatever else is asked for.
func _small(more: Dictionary) -> VillagePlan:
	var laid := {"id": "test", "half": 40.0, "buildings": [], "roads": [
		{"width": 3.0, "points": [[-38, 0], [38, 0]]},
		{"width": 3.0, "points": [[0, -38], [0, 38]]},
	]}
	laid.merge(more, true)
	var small := VillagePlan.new()
	small._read(laid, VillagePlan._json(VillagePlan.PIECES))
	return small


func _walked(layout: TileLayout, from: Vector2, to: Vector2) -> float:
	var way := layout.path(from, to)
	var long := 0.0
	var here := from
	for p in way:
		long += here.distance_to(p)
		here = p
	return long if here.distance_to(to) < 1.5 else INF


func when_a_stream_is_drawn_then_it_cannot_be_crossed_but_by_a_bridge() -> void:
	var small := _small({"streams": [{"width": 4.0, "deep": 4.0, "points": [[20, -40], [20, 40]]}]})
	var layout := VillageGrid.build(small)
	expect_eq(layout.kind_at(Vector2(20, 20)), TileLayout.DEEP, "the stream away from the road")
	expect_eq(small.bridges().size(), 1, "the road crosses it once")
	var bridge: Dictionary = small.bridges()[0]
	expect_eq(bridge.piece, "bridge")
	expect_eq(bridge.at, Vector2(20, 0))
	expect_eq(layout.kind_at(bridge.at), TileLayout.WOOD, "the deck of a bridge is boards")
	expect(small.on_a_bridge(bridge.at + (bridge.along as Vector2) * 5.0), "five metres along it is still deck")
	expect_false(small.on_a_bridge(bridge.at + (bridge.along as Vector2).orthogonal() * 3.0), "three metres off its side is water")
	var round := _walked(layout, Vector2(17, 30), Vector2(23, 30))
	expect(round > 55.0 and round < INF, "the far bank, a stride off, is reached round by the bridge: %.0f m" % round)


func when_a_dry_ditch_is_dug_then_it_is_crossed_only_by_its_drawbridge() -> void:
	var small := _small({"ditches": [{"width": 3.0, "points": [[-40, 20], [40, 20]]}]})
	var layout := VillageGrid.build(small)
	expect_eq(layout.kind_at(Vector2(-20, 20)), TileLayout.DITCH, "too deep and steep to climb")
	expect(layout.solid(layout.to_tile(Vector2(-20, 20))))
	expect(layout.sees(Vector2(-20, 14), Vector2(-20, 26)), "a ditch hides nothing")
	expect_eq(small.bridges().size(), 1)
	var bridge: Dictionary = small.bridges()[0]
	expect_eq(bridge.piece, "drawbridge")
	expect_near(float(bridge.long), VillagePlan.DRAWBRIDGE_LONG, 0.001)
	expect_eq(layout.kind_at(bridge.at), TileLayout.WOOD)
	var round := _walked(layout, Vector2(-20, 17), Vector2(-20, 23))
	expect(round > 40.0 and round < INF, "round by the drawbridge: %.0f m" % round)


func when_a_field_is_drawn_then_it_is_ploughed_in_strips() -> void:
	var small := _small({"fields": [{"from": [-30, -30], "to": [-10, -10], "strips": "north"}]})
	var layout := VillageGrid.build(small)
	var field: Dictionary = small.fields[0]
	expect(field.north)
	expect(small.in_a_field(Vector2(-20, -20)))
	var from: Vector2 = (field.rect as Rect2).position + Vector2(4, 4)
	var kinds := {}
	for n in 12:
		kinds[layout.kind_at(from + Vector2(1, 0) * n)] = true
	expect(kinds.has(TileLayout.MUD) and kinds.has(TileLayout.GRASS), "turned earth and balks by turns")


func when_a_wall_is_raised_then_it_is_broken_where_a_road_crosses_it_and_where_a_building_stands_in_it() -> void:
	var small := _small({"walls": [{"of": "palisade", "points": [[-36, -20], [36, -20]]}],
		"buildings": [{"piece": "store", "at": [-20, -20], "faces": [-20, 0], "id": "store", "kind": "store"}]})
	var lengths := small.wall_lengths()
	expect_false(lengths.is_empty())
	var road_gap := 1.5 + VillagePlan.WALL_ROAD_ROOM
	var store := small.building("store")
	for length: Dictionary in lengths:
		var half := float(length.long) / 2.0
		var at: Vector2 = length.at
		expect(absf(at.x) - half >= road_gap - 0.3, "a length at %s runs into the road" % str(at))
		expect_false(Geometry2D.is_point_in_polygon(at, VillagePlan.footprint(store)), "a length at %s stands in the store" % str(at))
		expect(str(length.piece).begins_with("palisade"), str(length.piece))
	var layout := VillageGrid.build(small)
	expect_eq(layout.kind_at(Vector2(10, -20)), TileLayout.TIMBER_WALL, "a palisade stops a man")
	expect_eq(layout.kind_at(Vector2(0, -20)), TileLayout.DIRT, "the road goes through")
	expect(small.by_a_wall(Vector2(10, -19), 1.0))
	expect_false(small.by_a_wall(Vector2(10, -10), 1.0))


func when_a_village_has_edges_then_beyond_them_is_forest_on_the_grid_and_shut_to_a_man() -> void:
	var small := _small({"edges": {"west": -30, "east": 30, "north": -35, "south": 25}})
	expect_eq(small.bounds, Rect2(-30, -35, 60, 60))
	var layout := VillageGrid.build(small)
	expect_eq(layout.bounds, small.bounds)
	expect_eq(layout.kind_at(Vector2(35, 10)), TileLayout.TREE, "east of the edge")
	expect_eq(layout.kind_at(Vector2(10, 30)), TileLayout.TREE, "south of the edge")
	expect(layout.kind_at(Vector2(10, 10)) != TileLayout.TREE, "inside")
	var nav := NavGrid.blank(small.half)
	nav.shut_beyond(small.bounds)
	expect_false(nav.open_at(Vector2(35, 0)))
	expect_false(nav.open_at(Vector2(0, -38)))
	expect(nav.open_at(Vector2(10, 10)))


func when_dunmere_is_drawn_then_it_has_no_stream_and_no_field_and_its_edges_are_its_bounds() -> void:
	expect(plan.streams.all(func(st: Dictionary) -> bool: return st.dry), "only dry ditches")
	expect(plan.fields.is_empty())
	expect_eq(plan.bounds, Rect2(-150, -150, 300, 252))
	expect_eq(grid.kind_at(Vector2(0, 120)), TileLayout.TREE, "south of its edge is forest")


func when_a_tree_or_a_fence_stands_then_a_way_is_found_round_it() -> void:
	var tree: Dictionary = plan.trees()[0]
	expect(grid.solid(grid.to_tile(tree.at)), "a trunk")
	var fence: Dictionary = plan.fence_lengths()[0]
	expect(grid.solid(grid.to_tile(fence.at)), "a fence")
	expect_false(TileLayout.OPAQUE[grid.kind_at(fence.at)], "but a man is seen over it")
