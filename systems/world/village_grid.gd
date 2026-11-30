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
const PROP_REACH := {"well": 1.3, "cart": 1.2, "cart_wreck": 1.4, "rubble_a": 1.4, "rubble_b": 1.5}


static func build(plan: VillagePlan) -> TileLayout:
	var layout := TileLayout.blank(plan.id, roundi(plan.half * 2.0 / plan.tile), plan.tile)
	_fields(plan, layout)
	for road in plan.roads:
		_along(layout, road.points, float(road.width) / 2.0, TileLayout.DIRT)
	_streams(plan, layout)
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
	layout.data = {"roofed": roofed, "props": [], "fires": [], "buildings": []}
	for prop: Dictionary in plan.old_props:   # in tiles, as the old layouts gave them
		var t := _tile_units(layout, prop.at)
		layout.data.props.append({"type": prop.type, "x": t.x, "y": t.y, "rot": prop.turn})
	for fire: Dictionary in plan.fires:
		var t := _tile_units(layout, fire.at)
		layout.data.fires.append({"kind": fire.kind, "x": t.x, "y": t.y})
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


## A stream: water to wade through, and down its middle water too deep to, except where a road
## comes down to it, which is a ford.
static func _streams(plan: VillagePlan, layout: TileLayout) -> void:
	for stream: Dictionary in plan.streams:
		_along(layout, stream.points, float(stream.width) / 2.0, TileLayout.WATER)
		var points: PackedVector2Array = stream.points
		for k in points.size() - 1:
			var a := points[k]
			var b := points[k + 1]
			var reach := float(stream.deep) / 2.0
			var low := layout.to_tile(Vector2(minf(a.x, b.x) - reach, minf(a.y, b.y) - reach))
			var high := layout.to_tile(Vector2(maxf(a.x, b.x) + reach, maxf(a.y, b.y) + reach))
			for y in range(low.y, high.y + 1):
				for x in range(low.x, high.x + 1):
					var middle := layout.tile_centre(Vector2i(x, y))
					if middle.distance_to(Geometry2D.get_closest_point_to_segment(middle, a, b)) <= reach and plan.to_the_road(middle) > 3.5:
						layout.put(Vector2i(x, y), TileLayout.DEEP)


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
