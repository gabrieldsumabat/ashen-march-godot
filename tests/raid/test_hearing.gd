extends TestCase

var layout := MapDb.layout("dunmere")


## Points either side of a wall: a wall tile with open ground 2.5 m off on both sides.
func _across_walls() -> Array:
	var off := roundi(2.5 / layout.tile)
	var out := []
	for y in range(off, layout.height - off):
		for x in range(off, layout.width - off):
			var k := layout.kind(Vector2i(x, y))
			if k != TileLayout.STONE_WALL and k != TileLayout.TIMBER_WALL:
				continue
			var a := Vector2i(x - off, y)
			var b := Vector2i(x + off, y)
			if layout.walkable_at(layout.tile_centre(a)) and layout.walkable_at(layout.tile_centre(b)) and layout.hushed(layout.tile_centre(a), layout.tile_centre(b)):
				out.append([layout.tile_centre(a), layout.tile_centre(b)])
	return out


func when_nothing_stands_between_you_then_a_sound_comes_from_where_it_is() -> void:
	var ear := layout.tile_centre(Vector2i(60, 100))
	var source := ear + Vector2(6, 0)
	expect_false(layout.hushed(ear, source), "open ground for the test")
	var h := Hearing.heard_from(layout, ear, source)
	expect_eq(h.through, "open")
	expect_eq(h.at, source)


func when_a_tree_stands_between_you_then_it_does_not_hush_the_sound() -> void:
	for y in range(4, layout.height - 4):
		for x in range(4, layout.width - 4):
			if layout.kind(Vector2i(x, y)) == TileLayout.TREE and layout.walkable_at(layout.tile_centre(Vector2i(x - 1, y))) and layout.walkable_at(layout.tile_centre(Vector2i(x + 1, y))):
				expect_false(layout.hushed(layout.tile_centre(Vector2i(x - 1, y)), layout.tile_centre(Vector2i(x + 1, y))))
				expect_false(layout.sees(layout.tile_centre(Vector2i(x - 1, y)), layout.tile_centre(Vector2i(x + 1, y))), "though it hides him")
				return
	expect(false, "no lone tree found")


func when_a_wall_stands_between_you_then_the_sound_comes_round_it_or_through_it() -> void:
	var pairs := _across_walls()
	expect(pairs.size() > 10, "walls to test against")
	var rounds := 0
	for pair in pairs:
		var h := Hearing.heard_from(layout, pair[0], pair[1])
		expect(h.through == "round" or h.through == "wall", str(h.through))
		if h.through == "round":
			rounds += 1
			expect(h.distance >= pair[0].distance_to(pair[1]), "the way round is no shorter than straight")
			expect_false(layout.hushed(pair[0], h.gap), "you hear it from a gap you can hear through")
	expect(rounds > 0, "some sounds come round a corner")


func when_the_way_round_is_far_longer_than_the_wall_is_thick_then_it_comes_through_the_wall() -> void:
	for pair in _across_walls():
		var h := Hearing.heard_from(layout, pair[0], pair[1])
		if h.through == "wall":
			expect_eq(h.at, pair[1], "from where it is")
			return


func when_a_sound_is_far_off_with_walls_between_then_it_comes_over_the_roofs_from_where_it_is() -> void:
	var ear: Vector2 = MapDb.start_def("dunmere", "cellar").pos
	var horn: Vector2 = MapDb.get_map("dunmere").castle.ward_pos
	expect(ear.distance_to(horn) > Hearing.ROUND_WITHIN and layout.hushed(ear, horn), "the castle's ward is far from the cellar, with walls between")
	var h := Hearing.heard_from(layout, ear, horn)
	expect_eq(h.through, "over")
	expect_eq(h.at, horn)
	expect_near(float(h.distance), ear.distance_to(horn), 0.001)


func when_a_sound_is_far_off_with_nothing_between_then_it_is_heard_in_the_open() -> void:
	var ear := layout.tile_centre(Vector2i(60, 100))
	var source := ear + Vector2(0.5, 0)
	expect_eq(Hearing.heard_from(layout, ear, source).through, "open")


func when_a_sound_is_straight_ahead_then_it_is_not_behind_you() -> void:
	expect_near(Hearing.behind(Vector2(0, -1), Vector2(0, -5)), 0.0, 0.001)
	expect_near(Hearing.behind(Vector2(0, -1), Vector2(5, 0)), 0.0, 0.001, "to the side")
	expect(Hearing.behind(Vector2(0, -1), Vector2(3, 3)) > 0.5, "behind and to the side")
	expect_near(Hearing.behind(Vector2(0, -1), Vector2(0, 5)), 1.0, 0.001, "straight behind")
