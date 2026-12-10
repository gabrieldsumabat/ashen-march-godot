class_name GridWays
extends RefCounted
## What finding a way over a grid of cells needs, whatever the grid (TileLayout, NavGrid): the
## search over the cells, and the corners it finds pulled straight into as few as can be walked.


## A search over a grid of cells, one to a unit, going corner to corner only where neither cell
## beside the corner is shut. octile: it reckons a diagonal step as one, square to the axes, does.
static func astar(size: Vector2i, octile := false) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.cell_size = Vector2(1, 1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	if octile:
		grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	return grid


## The corners of a way kept to those it turns at: from each, the furthest later corner (no more
## than ahead on) that can be walked to straight (clear: from, to -> bool) is the next.
static func pulled_straight(from: Vector2, corners: Array[Vector2], clear: Callable, ahead := 1 << 30) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var here := from
	var i := 0
	while i < corners.size():
		var j := mini(i + ahead, corners.size() - 1)
		while j > i and not clear.call(here, corners[j]):
			j -= 1
		out.append(corners[j])
		here = corners[j]
		i = j + 1
	return out
