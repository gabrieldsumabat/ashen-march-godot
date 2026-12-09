class_name VillageGrid
extends RefCounted
## Draws a village (VillagePlan) onto a fine grid of tiles (TileLayout), for what is worked out
## on a grid: a raider's way round the walls, what he can see, how far a sound carries, what is
## underfoot. The village itself stands on no grid; this is a picture of it, a tile to half a
## metre. A building's walls are drawn from where the forge put them, with every door a way
## through. In a raid the picture is then checked against the real walls (TileLayout.put): a
## table in a house or a cart in the road is a thing to walk round too.

const STRIP := 2.5        # the width of a ploughed strip, and of the balk between two
const TRUNK := 0.45       # how much of a tree stops a man
const PROP_REACH := {"well": 1.3, "cart": 1.2, "cart_wreck": 1.4, "rubble_a": 1.4, "rubble_b": 1.5, "clamp": 2.0, "windmill": 4.7,
	"palisade_tower": 1.9}
const PROP_WALLS := {"curtain_tower": 2.9, "round_tower": 2.7, "kiln": 2.1}   # props that are walls: they stop sight as well as a man
const WALL_TILES := {"curtain": TileLayout.STONE_WALL, "palisade": TileLayout.TIMBER_WALL, "stakes": TileLayout.LOW_WALL, "yard": TileLayout.STONE_WALL,
	"precinct": TileLayout.STONE_WALL, "rock": TileLayout.ROCK, "spoil": TileLayout.ROCK}


static func build(plan: VillagePlan) -> TileLayout:
	var layout := TileLayout.blank(plan.id, roundi(plan.half * 2.0 / plan.tile), plan.tile)
	layout.bounds = plan.bounds
	_beyond(plan, layout)
	_fields(plan, layout)
	_pits(plan, layout)
	for road in plan.roads:
		_along(layout, road.points, float(road.width) / 2.0, TileLayout.DIRT)
	_streams(plan, layout)
	for length in plan.wall_lengths():   # before the buildings: a wall's thickness gives way to the floor of a building it runs up to
		var way := Vector2(cos(float(length.turn)), -sin(float(length.turn))) * float(length.long) / 2.0
		_along(layout, PackedVector2Array([length.at - way, length.at + way]), maxf(float(VillagePlan.WALLS[length.of].reach), layout.tile * 0.71), WALL_TILES[length.of])
	var roofed := {}
	for b in plan.buildings:
		_building(layout, b, roofed)
	for tree in plan.trees():
		_disc(layout, tree.at, TRUNK, TileLayout.TREE)
	for length in plan.fence_lengths():
		var way := Vector2(cos(float(length.turn)), -sin(float(length.turn))) * VillagePlan.FENCE_LENGTH / 2.0
		_along(layout, PackedVector2Array([length.at - way, length.at + way]), layout.tile * 0.71, TileLayout.LOW_WALL)   # wide enough that no tile of the line is missed
	for thing in plan.props():
		if PROP_REACH.has(thing.piece):
			_disc(layout, thing.at, PROP_REACH[thing.piece], TileLayout.LOW_WALL)
		elif PROP_WALLS.has(thing.piece):
			_disc(layout, thing.at, PROP_WALLS[thing.piece], TileLayout.STONE_WALL)
	layout.data = {"roofed": roofed, "props": [], "fires": [], "buildings": []}
	for prop: Dictionary in plan.old_props:   # in tiles, as the old layouts gave them
		var t := _tile_units(layout, prop.at)
		layout.data.props.append({"type": prop.type, "x": t.x, "y": t.y, "rot": prop.turn})
	for fire: Dictionary in plan.fires:
		var t := _tile_units(layout, fire.at)
		layout.data.fires.append({"kind": fire.kind, "x": t.x, "y": t.y, "of": fire.of})
	return layout


static func _tile_units(layout: TileLayout, place: Vector2) -> Vector2:
	return place / layout.tile + Vector2(layout.width, layout.height) * 0.5


## Every tile whose middle is within reach of a line of points is made one kind (unless a test
## of the tile's kind says to leave it).
static func _along(layout: TileLayout, points: PackedVector2Array, reach: float, of_kind: int, leave := Callable()) -> void:
	for k in points.size() - 1:
		var a := points[k]
		var b := points[k + 1]
		var low := layout.to_tile(Vector2(minf(a.x, b.x) - reach, minf(a.y, b.y) - reach))
		var high := layout.to_tile(Vector2(maxf(a.x, b.x) + reach, maxf(a.y, b.y) + reach))
		for y in range(low.y, high.y + 1):
			for x in range(low.x, high.x + 1):
				var t := Vector2i(x, y)
				var middle := layout.tile_centre(t)
				if middle.distance_to(Geometry2D.get_closest_point_to_segment(middle, a, b)) <= reach and not (leave.is_valid() and leave.call(layout.kind(t))):
					layout.put(t, of_kind)


static func _disc(layout: TileLayout, at: Vector2, reach: float, of_kind: int) -> void:
	_along(layout, PackedVector2Array([at, at]), maxf(reach, layout.tile * 0.5), of_kind)


## Whatever of the square lies beyond the village's bounds is forest, which nobody walks or sees through.
static func _beyond(plan: VillagePlan, layout: TileLayout) -> void:
	if plan.bounds.encloses(Rect2(-plan.half, -plan.half, plan.half * 2.0, plan.half * 2.0)):
		return
	for y in layout.height:
		for x in layout.width:
			if not plan.bounds.has_point(layout.tile_centre(Vector2i(x, y))):
				layout.tiles[x + y * layout.width] = TileLayout.TREE


## Ridge and furrow: strips of turned earth with grass balks between, as an open field is ploughed.
static func _fields(plan: VillagePlan, layout: TileLayout) -> void:
	for field: Dictionary in plan.fields:
		var rect: Rect2 = field.rect
		var low := layout.to_tile(rect.position)
		var high := layout.to_tile(rect.end)
		for y in range(low.y, high.y + 1):
			for x in range(low.x, high.x + 1):
				var middle := layout.tile_centre(Vector2i(x, y))
				var over := (middle.x - rect.position.x) if field.north else (middle.y - rect.position.y)
				if rect.has_point(middle) and posmod(floori(over / STRIP), 2) == 0:
					layout.put(Vector2i(x, y), TileLayout.MUD)


## Ground dug out (Relief: a quarry) is bare earth on its floor, and its sides, too steep to walk,
## are rock: nobody walks them and nobody sees through them.
static func _pits(plan: VillagePlan, layout: TileLayout) -> void:
	var land := plan.relief
	for i in land.pits.size():
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for corner in land.pits[i]:
			low = low.min(corner)
			high = high.max(corner)
		var from := layout.to_tile(low - Vector2.ONE * (land.pit_banks[i] + 1.0))
		var to := layout.to_tile(high + Vector2.ONE * (land.pit_banks[i] + 1.0))
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var middle := layout.tile_centre(Vector2i(x, y))
				if land.too_steep(middle):
					layout.put(Vector2i(x, y), TileLayout.ROCK)
				elif land.in_a_pit(middle):
					layout.put(Vector2i(x, y), TileLayout.DIRT)


## A stream runs in a channel too deep and steep to cross, but for where a road comes to it,
## which is bridged: the deck of a bridge is boards to walk on.
static func _streams(plan: VillagePlan, layout: TileLayout) -> void:
	for stream: Dictionary in plan.streams:
		_along(layout, stream.points, float(stream.width) / 2.0 + 0.6, TileLayout.DITCH if stream.dry else TileLayout.DEEP)
	for bridge in plan.bridges():
		var along: Vector2 = bridge.along
		var reach := float(bridge.long) / 2.0
		_along(layout, PackedVector2Array([bridge.at - along * reach, bridge.at + along * reach]), VillagePlan.BRIDGE_WIDE / 2.0 - 0.2, TileLayout.WOOD)


## A building: its floor, its walls as the forge raised them, a way through at every door, and
## the chimney stack against its left gable. Under a whole roof its tiles are marked roofed.
static func _building(layout: TileLayout, b: Dictionary, roofed: Dictionary) -> void:
	var corners := VillagePlan.footprint(b)
	var low := layout.to_tile(Vector2(minf(minf(corners[0].x, corners[1].x), minf(corners[2].x, corners[3].x)), minf(minf(corners[0].y, corners[1].y), minf(corners[2].y, corners[3].y))))
	var high := layout.to_tile(Vector2(maxf(maxf(corners[0].x, corners[1].x), maxf(corners[2].x, corners[3].x)), maxf(maxf(corners[0].y, corners[1].y), maxf(corners[2].y, corners[3].y))))
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var t := Vector2i(x, y)
			if Geometry2D.is_point_in_polygon(layout.tile_centre(t), corners):
				layout.put(t, TileLayout.STONE if b.stone else TileLayout.WOOD)
				if b.roofed:
					roofed[t] = float(b.height)
	var runs := VillagePlan.wall_runs(b)
	var reach := maxf(float(b.thick) / 2.0, layout.tile * 0.55)
	for run: Array in runs.walls:
		_along(layout, PackedVector2Array([run[0], run[1]]), reach, TileLayout.STONE_WALL if b.stone else TileLayout.TIMBER_WALL)
	for way: Array in runs.ways:   # drawn a little short of its jambs, which are wall
		var along: Vector2 = (way[1] - way[0]).normalized() * 0.2
		_along(layout, PackedVector2Array([way[0] + along, way[1] - along]), reach + layout.tile * 0.5, TileLayout.DOOR)
	if b.chimney:
		var half: float = b.size.x / 2.0
		_along(layout, PackedVector2Array([VillagePlan.out_of(b, -half - 0.4, -0.3), VillagePlan.out_of(b, -half - 0.4, 0.3)]), 0.45, TileLayout.STONE_WALL)
