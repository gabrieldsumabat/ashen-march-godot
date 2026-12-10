extends TestCase


func _corners() -> Array[Vector2]:
	return [Vector2(1, 0), Vector2(2, 0), Vector2(3, 0), Vector2(4, 0), Vector2(5, 0)]


func when_every_corner_can_be_walked_to_straight_then_the_way_is_its_last_corner() -> void:
	var way := GridWays.pulled_straight(Vector2.ZERO, _corners(), func(_a: Vector2, _b: Vector2) -> bool: return true)
	expect_eq(way, [Vector2(5, 0)] as Array[Vector2])


func when_no_corner_can_be_skipped_then_every_corner_is_kept() -> void:
	var way := GridWays.pulled_straight(Vector2.ZERO, _corners(), func(_a: Vector2, _b: Vector2) -> bool: return false)
	expect_eq(way, _corners())


func when_the_look_ahead_is_short_then_a_way_is_pulled_straight_no_further_than_it() -> void:
	var way := GridWays.pulled_straight(Vector2.ZERO, _corners(), func(_a: Vector2, _b: Vector2) -> bool: return true, 2)
	expect_eq(way, [Vector2(3, 0), Vector2(5, 0)] as Array[Vector2], "two on each time")


func when_a_cell_is_shut_then_the_search_goes_round_it() -> void:
	var grid := GridWays.astar(Vector2i(3, 3))
	grid.set_point_solid(Vector2i(1, 1), true)
	var cells := grid.get_id_path(Vector2i(0, 1), Vector2i(2, 1))
	expect(cells.size() > 3, "round the shut middle: %s" % str(cells))
	expect_false(cells.has(Vector2i(1, 1)))


func when_the_search_is_octile_then_it_reckons_diagonals_so() -> void:
	expect_eq(GridWays.astar(Vector2i(2, 2), true).default_compute_heuristic, AStarGrid2D.HEURISTIC_OCTILE)
	expect_eq(GridWays.astar(Vector2i(2, 2)).default_compute_heuristic, AStarGrid2D.HEURISTIC_EUCLIDEAN)
