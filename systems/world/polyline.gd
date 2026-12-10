class_name Polyline
extends RefCounted
## A line of points, as a road, a stream or a wall runs: how far a place is from it, the point of it
## nearest a place, how long it is, places set along it, and the corners of the box it lies in. An
## outline is a line closed on itself, its last point joined to its first.


## How far a place is from the nearest point of a line; INF for a line of fewer than two points.
static func distance(points: PackedVector2Array, place: Vector2) -> float:
	var nearest := INF
	for k in points.size() - 1:
		nearest = minf(nearest, place.distance_to(Geometry2D.get_closest_point_to_segment(place, points[k], points[k + 1])))
	return nearest


## The point of a line nearest a place: {"at", "leg": the leg of the line it is on}. The first
## point and leg 0 for a line of fewer than two points.
static func nearest(points: PackedVector2Array, place: Vector2) -> Dictionary:
	var out := {"at": points[0], "leg": 0}
	var best := INF
	for k in points.size() - 1:
		var at := Geometry2D.get_closest_point_to_segment(place, points[k], points[k + 1])
		if at.distance_to(place) < best:
			best = at.distance_to(place)
			out = {"at": at, "leg": k}
	return out


## How long a line is, point to point.
static func length(points: PackedVector2Array) -> float:
	var total := 0.0
	for k in points.size() - 1:
		total += points[k].distance_to(points[k + 1])
	return total


## Places along a line about stride apart: each leg cut into as many even steps as it holds strides
## (one at least), both its ends included, so where two legs meet the place comes twice.
static func stops(points: PackedVector2Array, stride: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in points.size() - 1:
		var steps := maxi(1, roundi(points[k].distance_to(points[k + 1]) / stride))
		for n in steps + 1:
			out.append(points[k].lerp(points[k + 1], float(n) / steps))
	return out


## How far outside an outline a place is; 0 inside it.
static func outside(outline: PackedVector2Array, place: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(place, outline):
		return 0.0
	var nearest_edge := INF
	for k in outline.size():
		nearest_edge = minf(nearest_edge, place.distance_to(Geometry2D.get_closest_point_to_segment(place, outline[k], outline[(k + 1) % outline.size()])))
	return nearest_edge


## The lowest and the highest corner of the box the points lie in: [low, high].
static func corners(points: PackedVector2Array) -> PackedVector2Array:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for p in points:
		low = low.min(p)
		high = high.max(p)
	return PackedVector2Array([low, high])
