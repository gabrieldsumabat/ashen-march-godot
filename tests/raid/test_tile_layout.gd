extends TestCase

var layout := TileLayout.load_map("dunmere")


func when_dunmere_is_loaded_then_it_is_the_browser_versions_120_tile_square() -> void:
	expect_eq(layout.width, 120)
	expect_eq(layout.height, 120)
	expect_eq(layout.tiles.size(), 120 * 120)
	expect_near(layout.half_size(), 120.0, 0.001)


func when_dunmere_is_loaded_then_it_has_walls_trees_water_and_its_seventeen_buildings() -> void:
	expect(layout.count(TileLayout.STONE_WALL) > 50, "stone walls")
	expect(layout.count(TileLayout.TIMBER_WALL) > 100, "timber walls")
	expect(layout.count(TileLayout.TREE) > 3000, "trees")
	expect(layout.count(TileLayout.WATER) > 20, "the mill pond")
	expect_eq(layout.buildings().size(), 17)


func when_a_tile_is_turned_into_metres_and_back_then_it_is_the_same_tile() -> void:
	for t in [Vector2i(0, 0), Vector2i(60, 70), Vector2i(119, 3)]:
		expect_eq(layout.to_tile(layout.tile_centre(t)), t)


func when_a_place_is_put_on_a_fine_grid_then_it_is_placed_by_that_grids_own_tile() -> void:
	var fine := TileLayout.blank("fine", 360, 0.5)
	expect_eq(fine.to_tile_units(Vector2.ZERO), Vector2(180, 180), "the middle of the map")
	expect_eq(fine.to_tile_units(Vector2(2.0, 85.0)), Vector2(184, 350), "a way in at the south edge is at the picture's edge")
	expect_eq(fine.to_world(fine.to_tile_units(Vector2(-66.0, 54.0))), Vector2(-66.0, 54.0), "and back again")


func when_the_map_edge_is_checked_then_it_is_a_ring_of_trees() -> void:
	expect_eq(layout.kind(Vector2i(0, 50)), TileLayout.TREE)
	expect_eq(layout.kind(Vector2i(119, 50)), TileLayout.TREE)
	expect_eq(layout.kind(Vector2i(-5, -5)), TileLayout.TREE, "beyond the edge counts as forest")


func when_the_hall_wall_is_asked_for_its_height_then_it_is_the_halls_own() -> void:
	expect_eq(layout.kind(Vector2i(50, 22)), TileLayout.STONE_WALL)
	expect_near(layout.wall_height(Vector2i(50, 22)), 4.6, 0.01)


func when_a_path_crosses_the_village_then_no_leg_walks_through_a_wall_or_tree() -> void:
	var from := layout.tile_centre(Vector2i(60, 112))
	var to := layout.tile_centre(Vector2i(56, 28))
	var path := layout.path(from, to)
	expect(path.size() >= 1, "a route")
	expect(path[path.size() - 1].distance_to(to) < 0.5, "ends at the goal")
	var here := from
	for p in path:
		expect(layout.clear_walk(here, p), "leg %s -> %s is clear" % [str(here), str(p)])
		here = p


func when_a_path_leads_into_a_house_then_it_goes_in_by_the_door() -> void:
	var smithy_inside := layout.tile_centre(Vector2i(36, 77))
	var from := layout.tile_centre(Vector2i(36, 66))
	var path := layout.path(from, smithy_inside)
	var here := from
	for p in path:
		expect(layout.clear_walk(here, p))
		here = p
	expect(here.distance_to(smithy_inside) < 0.5)


func when_a_goal_is_inside_a_wall_then_the_path_ends_beside_it() -> void:
	var wall := layout.tile_centre(Vector2i(50, 25))
	var path := layout.path(layout.tile_centre(Vector2i(45, 25)), wall)
	expect_false(layout.solid(layout.to_tile(path[path.size() - 1])))


func when_two_points_have_a_wall_between_them_then_they_do_not_see_each_other() -> void:
	expect_false(layout.sees(layout.tile_centre(Vector2i(56, 27)), layout.tile_centre(Vector2i(56, 18))), "through the hall's north wall")
	expect(layout.sees(layout.tile_centre(Vector2i(40, 70)), layout.tile_centre(Vector2i(80, 70))), "along the east road")
