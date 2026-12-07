class_name Relief
extends RefCounted
## The lie of the land (the user, 2026-12-07: levels): where a village's ground rises and falls
## from the flat. A plan names its forms ("relief"), each laid over the ones before it:
##   mound  {"kind": "mound", "outline": [[x, y]...], "height": m, "bank": m}
##          level at its height inside the outline, falling to the ground over bank metres outside
##          it (rounded at the brow and the foot)
##   pit    {"kind": "pit", "outline": [[x, y]...], "depth": m, "bank": m}
##          level at its depth inside the outline, its sides rising to the ground over bank metres
##          outside it: a short bank is a cliff nobody climbs
##   ramp   {"kind": "ramp", "points": [[x, y]...], "width": m, "shoulder": m}
##          a way cut or built between the ground at its first point and at its last: level
##          across its width, and joined to the land beside it over shoulder metres
## Between the hills and pits and the ramps, every road is bedded: cut level across its width at
## the height of the land under its middle, so a road along a hillside does not lean with the hill.
## The heights are kept as a lattice of points CELL apart, over the map and MARGIN beyond its edge
## (a hill may spill into the forest), and every square of it is two flat triangles, split corner
## to corner as the engine's height field splits them (HeightMapShape3D: from x+1 to z+1), so what
## is drawn, what is stood on and what height_at answers are one surface.

const CELL := 1.0
const MARGIN := 30.0
const STEEP := 0.85   # rise over run past which nobody walks a slope: a little under the 45° a body may stand on
const BED_VERGE := 0.3      # a road's bed is this much wider than the road each side, m
const BED_SHOULDER := 1.5   # and joins the land beside it over this much

var half := 0.0                 # the lattice reaches this far each way from the middle
var side := 0                   # points along each side of it
var heights := PackedFloat32Array()
var flat := true                # nothing rises or falls anywhere
var pits: Array[PackedVector2Array] = []   # the outlines of its pits, for the ground's own look there (VillageGrid)
var pit_banks: Array[float] = []


## forms: the plan's "relief", outlines and points already Vector2s; map_half: the map's own
## half-width; roads: the plan's roads ({"points", "width"}), each bedded where the land is not flat.
static func build(forms: Array, map_half: float, roads: Array = []) -> Relief:
	var r := Relief.new()
	r.half = ceilf((map_half + MARGIN) / CELL) * CELL
	r.side = int(roundf(r.half * 2.0 / CELL)) + 1
	r.heights.resize(r.side * r.side)
	r.heights.fill(0.0)
	for form: Dictionary in forms:
		match str(form.kind):
			"mound":
				r._raise(form.outline, float(form.height), float(form.bank), true)
			"pit":
				r._raise(form.outline, -float(form.depth), float(form.bank), false)
				r.pits.append(form.outline)
				r.pit_banks.append(float(form.bank))
	var unbedded := r.heights.duplicate()
	for road: Dictionary in roads:
		r._bed(road.points, float(road.width) + BED_VERGE * 2.0, BED_SHOULDER, unbedded)
	for form: Dictionary in forms:
		if str(form.kind) == "ramp":
			r._ramp(form.points, float(form.width), float(form.get("shoulder", 1.5)))
	for h in r.heights:
		if absf(h) > 0.001:
			r.flat = false
			break
	return r


## How high the ground is at a place, metres above the flat.
func height_at(place: Vector2) -> float:
	return 0.0 if flat else _height_in(heights, place)


## The height at a place on a lattice of this one's size: on the two triangles of its square.
func _height_in(lattice: PackedFloat32Array, place: Vector2) -> float:
	var gx := clampf((place.x + half) / CELL, 0.0, side - 1.001)
	var gz := clampf((place.y + half) / CELL, 0.0, side - 1.001)
	var x := int(gx)
	var z := int(gz)
	var fx := gx - x
	var fz := gz - z
	var h10 := lattice[z * side + x + 1]
	var h01 := lattice[(z + 1) * side + x]
	if fx + fz <= 1.0:
		var h00 := lattice[z * side + x]
		return h00 + (h10 - h00) * fx + (h01 - h00) * fz
	var h11 := lattice[(z + 1) * side + x + 1]
	return h11 + (h01 - h11) * (1.0 - fx) + (h10 - h11) * (1.0 - fz)


## The ground at a place, as a point in the world.
func on_the_ground(place: Vector2) -> Vector3:
	return Vector3(place.x, height_at(place), place.y)


## How steep the ground is at a place: its rise over its run.
func steepness(place: Vector2) -> float:
	if flat:
		return 0.0
	var here := height_at(place)
	var east := height_at(place + Vector2(CELL * 0.5, 0.0)) - here
	var south := height_at(place + Vector2(0.0, CELL * 0.5)) - here
	var west := here - height_at(place - Vector2(CELL * 0.5, 0.0))
	var north := here - height_at(place - Vector2(0.0, CELL * 0.5))
	return Vector2(maxf(absf(east), absf(west)), maxf(absf(south), absf(north))).length() / (CELL * 0.5)


## Whether a slope is too steep to walk at a place.
func too_steep(place: Vector2) -> bool:
	return not flat and steepness(place) > STEEP


## The lowest and the highest the ground is under an outline: Vector2(lowest, highest).
func span_under(outline: PackedVector2Array) -> Vector2:
	if flat or outline.is_empty():
		return Vector2.ZERO
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner in outline:
		low = low.min(corner)
		high = high.max(corner)
	var span := Vector2(INF, -INF)
	var x := low.x
	while x <= high.x + 0.001:
		var y := low.y
		while y <= high.y + 0.001:
			var at := Vector2(minf(x, high.x), minf(y, high.y))
			if Geometry2D.is_point_in_polygon(at, outline) or outline.has(at):
				var h := height_at(at)
				span = Vector2(minf(span.x, h), maxf(span.y, h))
			y += CELL * 0.5
		x += CELL * 0.5
	for corner in outline:
		var h := height_at(corner)
		span = Vector2(minf(span.x, h), maxf(span.y, h))
	return span


## Whether a place is on the floor or the sides of a pit.
func in_a_pit(place: Vector2) -> bool:
	for i in pits.size():
		if _outside(pits[i], place) <= pit_banks[i]:
			return true
	return false


## The lattice point at column x, row z, as a place.
func point(x: int, z: int) -> Vector2:
	return Vector2(x * CELL - half, z * CELL - half)


## Lays a level at a height inside an outline, over what was there, falling (or rising) to it over
## bank metres outside. rounded: the bank is eased at both ends, as a hillside is; a pit's is straight.
func _raise(outline: PackedVector2Array, height: float, bank: float, rounded: bool) -> void:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner in outline:
		low = low.min(corner)
		high = high.max(corner)
	low -= Vector2.ONE * (bank + CELL)
	high += Vector2.ONE * (bank + CELL)
	for z in range(_row(low.y), _row(high.y) + 1):
		for x in range(_row(low.x), _row(high.x) + 1):
			var out := _outside(outline, point(x, z))
			if out >= bank:
				continue
			var share := 1.0 if out <= 0.0 else 1.0 - out / bank
			if rounded:
				share = smoothstep(0.0, 1.0, share)
			heights[z * side + x] += height * share


## Beds a road: along its line the ground is made level across its width, at the height the land
## had under its middle before any road was bedded (unbedded), and joined to the land beside it
## over shoulder metres. Where the land is flat it changes nothing.
func _bed(points: PackedVector2Array, width: float, shoulder: float, unbedded: PackedFloat32Array) -> void:
	var reach := width * 0.5 + shoulder
	for k in points.size() - 1:
		var a := points[k]
		var b := points[k + 1]
		var low := a.min(b) - Vector2.ONE * (reach + CELL)
		var high := a.max(b) + Vector2.ONE * (reach + CELL)
		for z in range(_row(low.y), _row(high.y) + 1):
			for x in range(_row(low.x), _row(high.x) + 1):
				var at := point(x, z)
				var on := Geometry2D.get_closest_point_to_segment(at, a, b)
				var off := at.distance_to(on)
				if off >= reach:
					continue
				var share := 1.0 if off <= width * 0.5 else 1.0 - (off - width * 0.5) / shoulder
				var level := _height_in(unbedded, on)
				var here := z * side + x
				if absf(level - heights[here]) > 0.001:
					heights[here] = lerpf(heights[here], level, share)


## Lays a way between the ground at the first of its points and at the last, as they now stand:
## level across its width, joined to the land beside it over shoulder metres.
func _ramp(points: PackedVector2Array, width: float, shoulder: float) -> void:
	var from := _height_in(heights, points[0])
	var to := _height_in(heights, points[points.size() - 1])
	var lengths: Array[float] = [0.0]
	for k in range(1, points.size()):
		lengths.append(lengths[k - 1] + points[k].distance_to(points[k - 1]))
	var whole := maxf(lengths[lengths.size() - 1], 0.001)
	var reach := width * 0.5 + shoulder
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for p in points:
		low = low.min(p)
		high = high.max(p)
	low -= Vector2.ONE * (reach + CELL)
	high += Vector2.ONE * (reach + CELL)
	var laid := heights.duplicate()
	for z in range(_row(low.y), _row(high.y) + 1):
		for x in range(_row(low.x), _row(high.x) + 1):
			var at := point(x, z)
			var nearest := INF
			var along := 0.0
			for k in points.size() - 1:
				var on := Geometry2D.get_closest_point_to_segment(at, points[k], points[k + 1])
				if at.distance_to(on) < nearest:
					nearest = at.distance_to(on)
					along = lengths[k] + points[k].distance_to(on)
			if nearest >= reach:
				continue
			var share := 1.0 if nearest <= width * 0.5 else 1.0 - (nearest - width * 0.5) / shoulder
			laid[z * side + x] = lerpf(heights[z * side + x], lerpf(from, to, along / whole), share)
	heights = laid


func _row(along: float) -> int:
	return clampi(int(roundf((along + half) / CELL)), 0, side - 1)


## How far outside an outline a place is, metres; 0 or less inside it.
static func _outside(outline: PackedVector2Array, place: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(place, outline):
		return 0.0
	var nearest := INF
	for k in outline.size():
		nearest = minf(nearest, place.distance_to(Geometry2D.get_closest_point_to_segment(place, outline[k], outline[(k + 1) % outline.size()])))
	return nearest
