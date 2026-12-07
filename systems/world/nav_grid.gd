class_name NavGrid
extends RefCounted
## Where a man's middle can be: a fine grid over the map (a cell to a quarter of a metre) in which
## a cell is open if a man standing at its middle touches nothing. The walls, the furniture, the
## fences, rocks and trunks are all drawn a body's half-width fatter than they are, so a way found
## from cell to cell is a way a body fits through, and a doorway a body fits through is always a
## way. Drawn from a tile map (of_layout), or cell by cell from what really stands in a scene
## (VillageDress.walk_grid). Ways are found over the cells and handed back as corners to walk
## between, in world metres with the map's centre at the origin (+y on a Vector2 is south).

const CELL := 0.25
const BODY := 0.4              # a man's half-width and a little to spare, m
const NEAREST_WITHIN := 3.0    # how far round a closed place an open one is looked for, m
const PULL_AHEAD := 14         # corners looked ahead of, straightening a way
const POCKET := 64             # open cells walled off together, if fewer than this, are a pocket no way leads into
const STEP_OUT := 2            # shut cells a man pressed to a wall may cross to be out of them: fewer than any wall is thick

var cell := CELL
var side := 0                  # cells along each edge
var shut := PackedByteArray()  # 1 where a man cannot stand
var tight := PackedByteArray() # 1 where he can, but only brushing past what stands there (a squeeze)
var reached := true            # whether the last way found came all the way to where it was asked to
var found := 0                 # ways looked for over the cells since it was last asked (--perf)
var found_us := 0              # and the time they took, microseconds
var found_worst_us := 0        # and the longest of them
var _astar: AStarGrid2D


## An open square of ground this many metres from the middle to each edge.
static func blank(half: float, cell_size := CELL) -> NavGrid:
	var nav := NavGrid.new()
	nav.cell = cell_size
	nav.side = ceili(half * 2.0 / cell_size)
	nav.shut.resize(nav.side * nav.side)
	nav.tight.resize(nav.side * nav.side)
	return nav


## A tile map's ground: shut wherever a solid tile is within a body's half-width.
static func of_layout(layout: TileLayout, cell_size := CELL, body := BODY) -> NavGrid:
	var nav := blank(layout.half_size(), cell_size)
	for y in layout.height:
		for x in layout.width:
			var t := Vector2i(x, y)
			if not layout.solid(t):
				continue
			var middle := layout.tile_centre(t)
			var half := Vector2.ONE * layout.tile * 0.5
			var edge := not (layout.solid(t + Vector2i.LEFT) and layout.solid(t + Vector2i.RIGHT) and layout.solid(t + Vector2i.UP) and layout.solid(t + Vector2i.DOWN))
			nav.shut_box(middle - half, middle + half, body if edge else 0.0)
	return nav


# ------------------------------------------------------------------ cells

func half() -> float:
	return side * cell * 0.5


func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / cell + side * 0.5), floori(p.y / cell + side * 0.5))


func middle_of(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5 - side * 0.5) * cell, (c.y + 0.5 - side * 0.5) * cell)


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < side and c.y < side


func open(c: Vector2i) -> bool:
	return inside(c) and shut[c.x + c.y * side] == 0


func open_at(p: Vector2) -> bool:
	return open(cell_of(p))


## The nearest place on the grid: a man who has gone past the map's edge (out after a fleeing foe)
## is reckoned from its edge.
func on_grid(p: Vector2) -> Vector2:
	var edge := (side * 0.5 - 0.5) * cell
	return p.clamp(Vector2(-edge, -edge), Vector2(edge, edge))


## Shuts or opens a cell; true if that changed it.
func put(c: Vector2i, is_shut: bool) -> bool:
	if not inside(c) or (shut[c.x + c.y * side] == 1) == is_shut:
		return false
	shut[c.x + c.y * side] = 1 if is_shut else 0
	if _astar:
		_astar.set_point_solid(c, is_shut)
	return true


## Marks an open cell as a squeeze: a way, but one a map should not rest on (MapRules.squeezes).
func mark_tight(c: Vector2i) -> void:
	if inside(c):
		tight[c.x + c.y * side] = 1


## All the ground a man can walk to from a place: 1 for each cell he can come to, in a grid the
## shape of this one. easy: without going through any squeeze. It walks the whole map (about
## half a second for a village): for checking a map (MapRules), not for a man finding his way.
func ground_from(p: Vector2, easy := false) -> PackedByteArray:
	var ground := PackedByteArray()
	ground.resize(side * side)
	var start := cell_of(nearest_open(p))
	if not open(start):
		return ground
	var edge := PackedInt32Array([start.x + start.y * side])
	ground[edge[0]] = 1
	while not edge.is_empty():
		var at := edge[edge.size() - 1]
		edge.remove_at(edge.size() - 1)
		var x := at % side
		for step: int in [-1, 1, -side, side]:
			var next := at + step
			if next < 0 or next >= ground.size() or (step == -1 and x == 0) or (step == 1 and x == side - 1):
				continue
			if ground[next] == 0 and shut[next] == 0 and not (easy and tight[next] == 1):
				ground[next] = 1
				edge.append(next)
	return ground


## Shuts every cell whose middle is outside a rectangle of ground: a map's bounds.
func shut_beyond(ground: Rect2) -> void:
	var from := cell_of(ground.position)
	var to := cell_of(ground.end)
	for y in side:
		var row_out := y < from.y or y > to.y
		for x in side:
			if row_out or x < from.x or x > to.x:
				shut[x + y * side] = 1
	_astar = null


## Shuts every cell whose middle is within a margin of a box (low and high corners).
func shut_box(low: Vector2, high: Vector2, margin := 0.0) -> void:
	var from := cell_of(low - Vector2.ONE * margin)
	var to := cell_of(high + Vector2.ONE * margin)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var m := middle_of(Vector2i(x, y))
			var near := m.clamp(low, high)
			if m.distance_to(near) <= margin:
				put(Vector2i(x, y), true)


## Opens (or shuts) every cell whose middle is within reach of the line from a to b: a doorway is
## a way through whatever the walls beside it say (and no squeeze, however near its jambs are),
## and a door's leaf standing open is in the way. Returns the cells it changed.
func draw_line(a: Vector2, b: Vector2, reach: float, is_shut := false) -> Array[Vector2i]:
	var changed: Array[Vector2i] = []
	var from := cell_of(a.min(b) - Vector2.ONE * reach)
	var to := cell_of(a.max(b) + Vector2.ONE * reach)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var m := middle_of(Vector2i(x, y))
			if m.distance_to(Geometry2D.get_closest_point_to_segment(m, a, b)) > reach or not inside(Vector2i(x, y)):
				continue
			if not is_shut:
				tight[x + y * side] = 0
			if put(Vector2i(x, y), is_shut):
				changed.append(Vector2i(x, y))
	return changed


## The open place nearest a place (itself, if it is open; itself too if nothing near is).
func nearest_open(p: Vector2, within := NEAREST_WITHIN) -> Vector2:
	var c := cell_of(p)
	if open(c):
		return p
	var best := Vector2.INF
	for r in range(1, ceili(within / cell) + 1):
		for y in range(c.y - r, c.y + r + 1):
			var whole_row := y == c.y - r or y == c.y + r
			for x in range(c.x - r, c.x + r + 1, 1 if whole_row else 2 * r):
				var n := Vector2i(x, y)
				if open(n) and middle_of(n).distance_squared_to(p) < best.distance_squared_to(p):
					best = middle_of(n)
		if best != Vector2.INF and best.distance_to(p) <= r * cell:
			return best
	return best if best != Vector2.INF else p


# ------------------------------------------------------------------ ways

## Whether a man can walk straight from a to b. A man who stands where he should not be able to
## (pressed to a wall) may walk out of it: the first shut cells he starts in do not count, but
## only a step's worth (STEP_OUT), so that he never walks out of them on the wall's other side.
func clear(a: Vector2, b: Vector2) -> bool:
	var at := cell_of(a)
	var end := cell_of(b)
	if not open(end):
		return false
	var d := b - a
	var step := Vector2i(1 if d.x > 0.0 else -1, 1 if d.y > 0.0 else -1)
	var low := Vector2((at.x - side * 0.5) * cell, (at.y - side * 0.5) * cell)
	var t_x := INF if is_zero_approx(d.x) else ((low.x + (cell if d.x > 0.0 else 0.0)) - a.x) / d.x
	var t_y := INF if is_zero_approx(d.y) else ((low.y + (cell if d.y > 0.0 else 0.0)) - a.y) / d.y
	var dt_x := INF if is_zero_approx(d.x) else cell / absf(d.x)
	var dt_y := INF if is_zero_approx(d.y) else cell / absf(d.y)
	var stepping_out := STEP_OUT if not open(at) else 0
	var left := absi(end.x - at.x) + absi(end.y - at.y)
	while left > 0:
		left -= 1
		if t_x < t_y:
			at.x += step.x
			t_x += dt_x
		else:
			at.y += step.y
			t_y += dt_y
		if open(at):
			stepping_out = 0
		elif stepping_out <= 0:
			return false
		else:
			stepping_out -= 1
	return true


## The corners to walk between from one place to another, the start left out and the end the open
## place nearest where he asked to go. If no way goes all the way, it is the way that comes
## nearest (reached says which).
func path(from: Vector2, to: Vector2) -> Array[Vector2]:
	var began := Time.get_ticks_usec()
	var out := _path(from, to)
	var took := Time.get_ticks_usec() - began
	found += 1
	found_us += took
	found_worst_us = maxi(found_worst_us, took)
	return out


func _path(from: Vector2, to: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var goal := nearest_open(on_grid(to))
	if _seal_pocket(cell_of(goal)):
		goal = nearest_open(on_grid(to))
	reached = open_at(goal)
	if not reached:
		return out
	if clear(from, goal):
		out.append(goal)
		return out
	var start := nearest_open(on_grid(from))
	if _seal_pocket(cell_of(start)):
		start = nearest_open(on_grid(from))
	var cells := _grid().get_id_path(cell_of(start), cell_of(goal), true)
	if cells.is_empty():
		reached = false
		return out
	var turns := _turns(cells)
	reached = cells[cells.size() - 1] == cell_of(goal)
	if reached:
		turns[turns.size() - 1] = goal
	var here := from
	var i := 0
	while i < turns.size():
		var j := mini(i + PULL_AHEAD, turns.size() - 1)
		while j > i and not clear(here, turns[j]):
			j -= 1
		out.append(turns[j])
		here = turns[j]
		i = j + 1
	return out


## A few open cells walled off together (between a buttress and a door's leaf, in the angle of two
## fences) are a pocket: no way leads in or out, and looking for one would search the whole map.
## If a cell is in a pocket the pocket is shut for good; true if it was.
func _seal_pocket(c: Vector2i) -> bool:
	if not open(c):
		return false
	var seen := {c: true}
	var edge: Array[Vector2i] = [c]
	while not edge.is_empty():
		var at: Vector2i = edge.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + step
			if open(next) and not seen.has(next):
				seen[next] = true
				edge.append(next)
				if seen.size() >= POCKET:
					return false
	for cell: Vector2i in seen:
		put(cell, true)
	return true


## How long a way is, from where it starts.
static func length(from: Vector2, way: Array[Vector2]) -> float:
	var total := 0.0
	var here := from
	for p in way:
		total += here.distance_to(p)
		here = p
	return total


## The cells of a way where it turns, and its last, as places.
func _turns(cells: Array[Vector2i]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in range(1, cells.size() - 1):
		if cells[i] - cells[i - 1] != cells[i + 1] - cells[i]:
			out.append(middle_of(cells[i]))
	out.append(middle_of(cells[cells.size() - 1]))
	return out


func _grid() -> AStarGrid2D:
	if _astar:
		return _astar
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, side, side)
	_astar.cell_size = Vector2(1, 1)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()
	for i in shut.size():
		if shut[i] == 1:
			_astar.set_point_solid(Vector2i(i % side, i / side), true)
	return _astar
