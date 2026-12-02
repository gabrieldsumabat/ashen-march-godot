extends TestCase

const SIDE := 20

## A field of grass a metre to the tile, with a stone house in the middle (walls from tile 6 to
## 13 each way) whose only door is in the middle of its south wall, and a ring of forest round
## the edge.
var layout := _walled_field()


func _walled_field() -> TileLayout:
	var l := TileLayout.blank("field", SIDE, 1.0)
	for i in range(6, 14):
		for wall in [Vector2i(i, 6), Vector2i(i, 13), Vector2i(6, i), Vector2i(13, i)]:
			l.put(wall, TileLayout.STONE_WALL)
	l.put(Vector2i(9, 13), TileLayout.DOOR)
	for i in SIDE:
		for edge in [Vector2i(i, 0), Vector2i(i, SIDE - 1), Vector2i(0, i), Vector2i(SIDE - 1, i)]:
			l.put(edge, TileLayout.TREE)
	return l


func _inside_the_house() -> Vector2:
	return layout.tile_centre(Vector2i(9, 9))


func when_a_tile_is_turned_into_metres_and_back_then_it_is_the_same_tile() -> void:
	for t in [Vector2i(0, 0), Vector2i(7, 12), Vector2i(19, 3)]:
		expect_eq(layout.to_tile(layout.tile_centre(t)), t)


func when_a_place_is_put_on_a_fine_grid_then_it_is_placed_by_that_grids_own_tile() -> void:
	var fine := TileLayout.blank("fine", 360, 0.5)
	expect_eq(fine.to_tile_units(Vector2.ZERO), Vector2(180, 180), "the middle of the map")
	expect_eq(fine.to_tile_units(Vector2(2.0, 85.0)), Vector2(184, 350), "a way in at the south edge is at the picture's edge")
	expect_eq(fine.to_world(fine.to_tile_units(Vector2(-66.0, 54.0))), Vector2(-66.0, 54.0), "and back again")


func when_a_place_beyond_the_edge_is_asked_about_then_it_counts_as_forest() -> void:
	expect_eq(layout.kind(Vector2i(-5, -5)), TileLayout.TREE)
	expect_eq(layout.kind(Vector2i(SIDE, 3)), TileLayout.TREE)


func when_a_path_leads_into_a_house_then_it_goes_in_by_the_door_and_no_leg_crosses_a_wall() -> void:
	var from := layout.tile_centre(Vector2i(3, 3))
	var path := layout.path(from, _inside_the_house())
	expect(path.size() >= 2, "a route with turns: %s" % [path])
	var here := from
	var went_by_the_door := false
	for p in path:
		expect(layout.clear_walk(here, p), "leg %s -> %s is clear" % [here, p])
		went_by_the_door = went_by_the_door or layout.to_tile(p).y >= 13
		here = p
	expect(went_by_the_door, "the route comes round to the south wall")
	expect(here.distance_to(_inside_the_house()) < 0.5, "and ends at the goal")


func when_a_goal_is_inside_a_wall_then_the_path_ends_beside_it() -> void:
	var wall := layout.tile_centre(Vector2i(6, 9))
	var path := layout.path(layout.tile_centre(Vector2i(3, 9)), wall)
	expect_false(layout.solid(layout.to_tile(path[path.size() - 1])))


func when_a_wall_stands_between_two_places_then_they_do_not_see_each_other() -> void:
	expect_false(layout.sees(layout.tile_centre(Vector2i(3, 9)), _inside_the_house()), "through the west wall")
	expect(layout.sees(layout.tile_centre(Vector2i(3, 3)), layout.tile_centre(Vector2i(16, 3))), "across open grass")
