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


func when_a_stream_is_drawn_then_it_is_deep_but_for_where_a_road_fords_it() -> void:
	expect_eq(grid.kind_at(Vector2(53, 20)), TileLayout.DEEP, "between the fords")
	expect_eq(grid.kind_at(Vector2(4, 62.5)), TileLayout.WATER, "where the south road goes down to it")
	expect(grid.walkable_at(Vector2(4, 62.5)))
	var across := grid.path(plan.hub, plan.places["south_ford"])
	expect(across[across.size() - 1].distance_to(plan.places["south_ford"]) < 1.5, "the south road goes through")


func when_a_field_is_drawn_then_it_is_ploughed_in_strips() -> void:
	var field: Dictionary = plan.fields[0]
	var along := Vector2(1, 0) if field.north else Vector2(0, 1)
	var from: Vector2 = (field.rect as Rect2).position + Vector2(4, 4)
	var kinds := {}
	for n in 12:
		kinds[grid.kind_at(from + along * n)] = true
	expect(kinds.has(TileLayout.MUD) and kinds.has(TileLayout.GRASS), "turned earth and balks by turns")


func when_a_tree_or_a_fence_stands_then_a_way_is_found_round_it() -> void:
	var tree: Dictionary = plan.trees()[0]
	expect(grid.solid(grid.to_tile(tree.at)), "a trunk")
	var fence: Dictionary = plan.fence_lengths()[0]
	expect(grid.solid(grid.to_tile(fence.at)), "a fence")
	expect_false(TileLayout.OPAQUE[grid.kind_at(fence.at)], "but a man is seen over it")
