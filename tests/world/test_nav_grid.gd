extends TestCase


## A yard 20 m across with a house in the middle of it: walls 8 m by 6 m, a door 1 m wide in the
## middle of its south wall.
func _house() -> NavGrid:
	var nav := NavGrid.blank(10.0)
	nav.draw_line(Vector2(-4, -3), Vector2(4, -3), 0.5, true)
	nav.draw_line(Vector2(-4, -3), Vector2(-4, 3), 0.5, true)
	nav.draw_line(Vector2(4, -3), Vector2(4, 3), 0.5, true)
	nav.draw_line(Vector2(-4, 3), Vector2(-1, 3), 0.5, true)
	nav.draw_line(Vector2(1, 3), Vector2(4, 3), 0.5, true)
	nav.draw_line(Vector2(0, 2), Vector2(0, 4), 0.3)
	return nav


func _walks(nav: NavGrid, from: Vector2, way: Array[Vector2]) -> bool:
	var here := from
	for corner in way:
		if not nav.clear(here, corner):
			return false
		here = corner
	return true


func when_nothing_stands_between_two_places_then_the_way_is_straight() -> void:
	var nav := NavGrid.blank(10.0)
	var way := nav.path(Vector2(-6, -6), Vector2(5, 7))
	expect_eq(way.size(), 1)
	expect_eq(way[0], Vector2(5, 7))
	expect(nav.reached)


func when_a_wall_stands_between_then_no_straight_line_is_clear() -> void:
	var nav := _house()
	expect_false(nav.clear(Vector2(0, -8), Vector2(0, 0)), "through the north wall")
	expect(nav.clear(Vector2(0, 8), Vector2(0, 0)), "in at the door")


func when_a_man_is_outside_a_house_then_his_way_in_goes_through_the_door() -> void:
	var nav := _house()
	var from := Vector2(0, -8)
	var way := nav.path(from, Vector2(0, 0))
	expect(nav.reached, "the way comes inside")
	expect(_walks(nav, from, way), "every leg of it can be walked")
	var through_door := false
	var here := from
	for corner in way:
		for i in 20:
			var p := here.lerp(corner, i / 20.0)
			through_door = through_door or (absf(p.x) < 0.6 and absf(p.y - 3.0) < 0.6)
		here = corner
	expect(through_door, "by the doorway, not through a wall: %s" % str(way))


func when_a_man_is_inside_a_house_then_his_way_out_ends_where_he_asked() -> void:
	var nav := _house()
	var way := nav.path(Vector2(-2, 0), Vector2(-7, -7))
	expect(nav.reached)
	expect_eq(way[way.size() - 1], Vector2(-7, -7))
	expect(_walks(nav, Vector2(-2, 0), way))


func when_a_table_stands_in_a_room_then_the_way_goes_round_it() -> void:
	var nav := NavGrid.blank(6.0)
	nav.shut_box(Vector2(-1.5, -0.5), Vector2(1.5, 0.5), NavGrid.BODY)
	var from := Vector2(0, -3)
	var way := nav.path(from, Vector2(0, 3))
	expect(way.size() >= 2, "round a corner of it: %s" % str(way))
	expect(_walks(nav, from, way))
	expect(Polyline.length(PackedVector2Array([from] + way)) < 10.0, "and not far out of his way: %.1f m" % Polyline.length(PackedVector2Array([from] + way)))


func when_a_way_is_found_then_it_is_a_handful_of_corners_not_every_cell() -> void:
	var nav := _house()
	var way := nav.path(Vector2(0, -8), Vector2(0, 0))
	expect(way.size() <= 8, "%d corners" % way.size())


func when_he_asks_to_go_into_a_wall_then_his_way_ends_on_the_open_ground_by_it() -> void:
	var nav := _house()
	var way := nav.path(Vector2(0, -8), Vector2(0, -3))
	expect(nav.reached)
	expect(nav.open_at(way[way.size() - 1]))
	expect(way[way.size() - 1].distance_to(Vector2(0, -3)) < 1.0)


func when_a_man_is_pressed_to_a_wall_then_he_may_step_out_but_not_through_it() -> void:
	var nav := _house()
	var pressed := Vector2(0, -3.4)
	expect_false(nav.open_at(pressed), "he stands in the wall's shadow")
	expect(nav.clear(pressed, Vector2(0, -6)), "away from the wall is clear")
	expect_false(nav.clear(pressed, Vector2(0, 0)), "through the wall is not")


func when_a_door_is_walled_up_then_the_way_comes_as_near_as_it_can() -> void:
	var nav := _house()
	nav.draw_line(Vector2(-1, 3), Vector2(1, 3), 0.5, true)
	var way := nav.path(Vector2(0, 8), Vector2(0, 0))
	expect_false(nav.reached, "no way in")
	expect_false(way.is_empty(), "but he comes up to the house")


func when_a_few_cells_are_walled_off_together_then_they_are_a_pocket_and_shut() -> void:
	var nav := NavGrid.blank(10.0)
	for line: Array in [[Vector2(-1, -1), Vector2(1, -1)], [Vector2(1, -1), Vector2(1, 1)], [Vector2(1, 1), Vector2(-1, 1)], [Vector2(-1, 1), Vector2(-1, -1)]]:
		nav.draw_line(line[0], line[1], 0.4, true)
	expect(nav.open_at(Vector2.ZERO), "an open pocket inside a ring of fence")
	var way := nav.path(Vector2(-8, 0), Vector2.ZERO)
	expect_false(nav.open_at(Vector2.ZERO), "found to be a pocket, it is shut")
	expect(nav.reached, "and his way goes to the open ground beside it")
	expect(way[way.size() - 1].distance_to(Vector2.ZERO) < 2.5)


func when_a_door_leaf_stands_open_then_it_is_walked_round_and_shut_it_is_not_in_the_way() -> void:
	var nav := NavGrid.blank(6.0)
	var leaf := nav.draw_line(Vector2(0, -1.5), Vector2(0, 1.5), 0.34, true)
	expect_false(nav.clear(Vector2(-2, 0), Vector2(2, 0)), "the leaf is in the way")
	for c in leaf:
		nav.put(c, false)
	expect(nav.clear(Vector2(-2, 0), Vector2(2, 0)), "the door shut again, the way is clear")


func when_a_grid_is_drawn_from_a_tile_map_then_walls_are_a_bodys_width_fatter() -> void:
	var layout := TileLayout.blank("test", 10, 2.0)
	layout.put(Vector2i(5, 5), TileLayout.STONE_WALL)
	var nav := NavGrid.of_layout(layout)
	var wall := layout.tile_centre(Vector2i(5, 5))
	expect_false(nav.open_at(wall), "the wall")
	expect_false(nav.open_at(wall + Vector2(1.25, 0)), "a quarter of a metre outside its face: no room for a man's middle")
	expect(nav.open_at(wall + Vector2(1.6, 0)), "beyond a body's half-width there is")


func when_dunmere_is_drawn_from_its_plan_then_every_building_can_be_walked_into() -> void:
	var plan := MapDb.village("dunmere")
	var nav := NavGrid.of_layout(MapDb.layout("dunmere"))
	for b in plan.buildings:
		for way: Array in VillagePlan.ways_through(b, 0.9):
			nav.draw_line(way[0], way[1], 0.2)
	for b in plan.buildings:
		var steps := VillagePlan.doorsteps(b)
		if steps.is_empty():
			continue
		var from := nav.nearest_open(plan.hub)
		nav.path(from, nav.nearest_open(b.at as Vector2))
		expect(nav.reached, "a way from where the roads meet into %s" % str(b.piece))


func when_a_man_has_gone_past_the_maps_edge_then_his_way_back_starts_from_the_edge() -> void:
	var nav := _house()
	var way := nav.path(Vector2(0, 25), Vector2(0, -8))
	expect(nav.reached, "he finds his way back in")
	expect_false(way.is_empty())
	for p in way:
		expect(nav.inside(nav.cell_of(p)), "every corner on the grid: %s" % str(p))
