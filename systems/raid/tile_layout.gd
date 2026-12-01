class_name TileLayout
extends RefCounted
## A map's ground as a grid of tiles: what a raider's path, his sight and a sound are worked out
## on. Either the browser version's layout of 2 m tiles (data/maps/<id>.json), or a fine grid
## drawn from a village that stands on no grid at all (VillageGrid), where the grid is only a
## picture of the real walls for finding a way round them. World positions are metres with the
## map's centre at the origin; +y on a Vector2 is south (the world's +z).

const TILE := 2.0

const GRASS := 0
const DIRT := 1
const WOOD := 2
const STONE := 3
const STONE_WALL := 4
const TIMBER_WALL := 5
const TREE := 6
const WATER := 7
const BUSH := 8
const DEEP := 9
const LOW_WALL := 10
const MUD := 11
const COBBLE := 12
const DOOR := 13
const REED := 14
const ROCK := 15

## Locks live on containers here, so a door tile is a doorway.
const SOLID := [false, false, false, false, true, true, true, false, false, true, true, false, false, false, false, true]
const OPAQUE := [false, false, false, false, true, true, true, false, true, false, false, false, false, false, true, true]
## What stops a sound: walls and rock. Trees, bushes and reeds hide a man but hardly hush him.
const HUSHES := [false, false, false, false, true, true, false, false, false, false, false, false, false, false, false, true]
const SPEED := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.6, 0.9, 1.0, 1.0, 0.72, 1.0, 1.0, 0.8, 1.0]

var map_id := ""
var tile := TILE           # this grid's own tile, metres
var width := 0
var height := 0
var tiles := PackedByteArray()
var wall_heights := {}     # Vector2i -> metres, where the layout set one
var data := {}             # everything else in the file: buildings, props, containers, zones...
var _astar: AStarGrid2D


static func exists(id: String) -> bool:
	return FileAccess.file_exists(path_for(id))


static func path_for(id: String) -> String:
	return "res://data/maps/%s.json" % id


## A fresh copy of the layout as the browser version laid it out (MapDb.layout keeps the
## copy the game plays on, with its own tracks cut).
static func load_map(id: String) -> TileLayout:
	var text := FileAccess.get_file_as_string(path_for(id))
	var json := JSON.new()
	var err := json.parse(text)
	assert(err == OK, "bad layout " + id)
	var layout := TileLayout.new()
	layout._read(id, json.data)
	return layout


## A grid made rather than read: square, of a given tile, every tile grass, to be drawn on (put).
static func blank(id: String, side: int, tile_size: float) -> TileLayout:
	var layout := TileLayout.new()
	layout.map_id = id
	layout.tile = tile_size
	layout.width = side
	layout.height = side
	layout.tiles.resize(side * side)
	return layout


func put(t: Vector2i, of_kind: int) -> void:
	if inside(t):
		tiles[t.x + t.y * width] = of_kind
		_astar = null


func _read(id: String, d: Dictionary) -> void:
	map_id = id
	data = d
	width = int(d.w)
	height = int(d.h)
	var s := str(d.tiles)
	tiles.resize(width * height)
	for i in s.length():
		tiles[i] = ("0123456789abcdef").find(s[i])
	for e in d.get("wallh", []):
		wall_heights[Vector2i(int(e[0]), int(e[1]))] = float(e[2])


# ------------------------------------------------------------------ positions

func half_size() -> float:
	return width * tile * 0.5


## Tile units (a tile's centre is its index + 0.5) to world metres.
func to_world(tile_units: Vector2) -> Vector2:
	return Vector2((tile_units.x - width * 0.5) * tile, (tile_units.y - height * 0.5) * tile)


## World metres to tile units, by the layout's own tile: where a place falls on a picture of the
## grid drawn a tile to a unit (the map on M).
func to_tile_units(place: Vector2) -> Vector2:
	return place / tile + Vector2(width, height) * 0.5


func tile_centre(t: Vector2i) -> Vector2:
	return to_world(Vector2(t.x + 0.5, t.y + 0.5))


func to_tile(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / tile + width * 0.5), floori(p.y / tile + height * 0.5))


func inside(t: Vector2i) -> bool:
	return t.x >= 0 and t.y >= 0 and t.x < width and t.y < height


func kind(t: Vector2i) -> int:
	return tiles[t.x + t.y * width] if inside(t) else TREE


func kind_at(p: Vector2) -> int:
	return kind(to_tile(p))


func solid(t: Vector2i) -> bool:
	return SOLID[kind(t)]


func walkable_at(p: Vector2) -> bool:
	return not solid(to_tile(p))


## The wall height at a wall tile: the layout's own, its building's, or a default for the kind.
func wall_height(t: Vector2i) -> float:
	if wall_heights.has(t):
		return wall_heights[t]
	for b in data.get("buildings", []):
		if t.x >= int(b.x) and t.y >= int(b.y) and t.x < int(b.x) + int(b.w) and t.y < int(b.y) + int(b.h):
			return float(b.wallH)
	return 2.9 if kind(t) == TIMBER_WALL else 4.3


func nearest_walkable(p: Vector2, max_tiles := 6) -> Vector2:
	var t := to_tile(p)
	if not solid(t):
		return p
	for r in range(1, roundi(max_tiles * TILE / tile) + 1):   # as far in metres, whatever the tile
		var best := Vector2(INF, INF)
		for y in range(t.y - r, t.y + r + 1):
			for x in range(t.x - r, t.x + r + 1):
				var c := Vector2i(x, y)
				if inside(c) and not solid(c):
					var w := tile_centre(c)
					if w.distance_to(p) < best.distance_to(p):
						best = w
		if best.x != INF:
			return best
	return p


# ------------------------------------------------------------------ sight and paths

## Whether a line between two points passes no wall, tree or bush.
func sees(a: Vector2, b: Vector2) -> bool:
	return not _crosses(a, b, OPAQUE)


## Whether a wall stands between two points, to stop a sound going straight from one to the other.
func hushed(a: Vector2, b: Vector2) -> bool:
	return _crosses(a, b, HUSHES)


func _crosses(a: Vector2, b: Vector2, table: Array) -> bool:
	var ta := to_tile(a)
	var tb := to_tile(b)
	var n := ceili(a.distance_to(b) / minf(0.5, tile * 0.5))
	for i in range(1, n):
		var t := to_tile(a.lerp(b, float(i) / n))
		if t != ta and t != tb and table[kind(t)]:
			return true
	return false


## Whether someone about a body's width across can walk straight from a to b.
func clear_walk(a: Vector2, b: Vector2, half_width := 0.35) -> bool:
	var d := b - a
	var side := Vector2(-d.y, d.x).normalized() * half_width
	var n := ceili(d.length() / minf(0.4, tile * 0.6))
	for i in range(0, n + 1):
		var p := a.lerp(b, float(i) / maxf(1.0, n))
		if solid(to_tile(p)) or solid(to_tile(p + side)) or solid(to_tile(p - side)):
			return false
	return true


## Waypoints from one point to another round walls and trees, not including the start.
## Straight stretches are joined, so a route is a handful of turns rather than every tile.
func path(from: Vector2, to: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var goal := nearest_walkable(to)
	if clear_walk(from, goal):
		out.append(goal)
		return out
	var grid := _grid()
	var a := _clamped(to_tile(nearest_walkable(from)))
	var b := _clamped(to_tile(goal))
	var cells := grid.get_id_path(a, b, true)
	if cells.is_empty():
		out.append(goal)
		return out
	var points: Array[Vector2] = []
	for c in cells:
		points.append(tile_centre(c))
	if cells[cells.size() - 1] == b:
		points[points.size() - 1] = goal
	var here := from
	var i := 0
	while i < points.size():
		var j := points.size() - 1
		while j > i and not clear_walk(here, points[j]):
			j -= 1
		out.append(points[j])
		here = points[j]
		i = j + 1
	return out


func _clamped(t: Vector2i) -> Vector2i:
	return Vector2i(clampi(t.x, 0, width - 1), clampi(t.y, 0, height - 1))


func _grid() -> AStarGrid2D:
	if _astar:
		return _astar
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, width, height)
	_astar.cell_size = Vector2(1, 1)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for y in height:
		for x in width:
			var k: int = tiles[x + y * width]
			var c := Vector2i(x, y)
			if SOLID[k]:
				_astar.set_point_solid(c, true)
			elif SPEED[k] < 1.0:
				_astar.set_point_weight_scale(c, 1.0 / SPEED[k])
	return _astar


## Cuts a two-tile track of bare earth through trees, bushes and grass along a line of tiles.
func cut_track(points: Array) -> void:
	for i in range(1, points.size()):
		var a: Vector2i = points[i - 1]
		var b: Vector2i = points[i]
		var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
		for s in n + 1:
			var t := Vector2i(roundi(lerpf(a.x, b.x, float(s) / maxf(1.0, n))), roundi(lerpf(a.y, b.y, float(s) / maxf(1.0, n))))
			for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				var c: Vector2i = t + o
				if inside(c) and kind(c) in [TREE, BUSH, GRASS, REED]:
					tiles[c.x + c.y * width] = DIRT
	_astar = null


# ------------------------------------------------------------------ what the layout holds

func buildings() -> Array:
	return data.get("buildings", [])


func count(of_kind: int) -> int:
	var n := 0
	for k in tiles:
		if k == of_kind:
			n += 1
	return n
