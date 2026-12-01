extends TestCase


func _grid(wooded: bool) -> TileLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return ClearingGrid.build(60, 2.0, Vector2(0, -6), 9.0, 21.0, wooded, rng)


func when_the_clearing_is_made_then_its_middle_is_bare_earth_to_fight_on() -> void:
	var grid := _grid(true)
	for step in 12:
		var at := Vector2(0, -6) + Vector2.from_angle(step * TAU / 12.0) * 5.5
		expect_eq(grid.kind_at(at), TileLayout.DIRT, "at %s" % str(at))


func when_the_clearing_is_wooded_then_no_tree_stands_within_the_fighting_space() -> void:
	var grid := _grid(true)
	expect(grid.count(TileLayout.TREE) > 200, "a wood: %d trees" % grid.count(TileLayout.TREE))
	for y in grid.height:
		for x in grid.width:
			if grid.kind(Vector2i(x, y)) == TileLayout.TREE:
				expect(grid.tile_centre(Vector2i(x, y)).distance_to(Vector2(0, -6)) >= 21.0, "a tree in the clearing at %d,%d" % [x, y])


func when_the_clearing_is_wooded_then_the_way_south_is_left_open() -> void:
	var grid := _grid(true)
	for z in range(2, 58, 4):
		expect(grid.kind_at(Vector2(0, float(z))) != TileLayout.TREE, "a tree on the track at z %d" % z)
		expect(grid.kind_at(Vector2(6, float(z))) != TileLayout.TREE, "a tree beside the track at z %d" % z)


func when_the_clearing_is_not_wooded_then_no_tree_stands_anywhere() -> void:
	expect_eq(_grid(false).count(TileLayout.TREE), 0)


func when_the_clearing_is_made_then_a_fire_is_laid_in_its_middle() -> void:
	var grid := _grid(true)
	var fires: Array = grid.data.fires
	expect_eq(fires.size(), 1)
	expect_near(grid.to_world(Vector2(float(fires[0].x), float(fires[0].y))).distance_to(Vector2(0, -6)), 0.0, 0.01)
