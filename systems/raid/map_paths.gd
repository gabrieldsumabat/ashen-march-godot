class_name MapPaths
extends RefCounted
## Routes across a map that go round its buildings instead of through their walls. Buildings
## are entered and left by their doors; open ground is crossed straight when nothing is in the
## way, and otherwise by way of an open patrol anchor or the map's hub (the roads meet there,
## and the roads are clear by design).

const DOOR_OUTSIDE := 1.5
const DOOR_INSIDE := 1.6
const MARGIN := 0.6


## Waypoints from one point to another, not including the start.
static func route(map: Dictionary, from: Vector2, to: Vector2) -> Array[Vector2]:
	var path: Array[Vector2] = []
	var here := from
	var src := building_at(map, from)
	var dst := building_at(map, to)
	if not src.is_empty() and src != dst:
		path.append(door_inside(src))
		here = door_outside(src)
		path.append(here)
	var tail: Array[Vector2] = []
	if not dst.is_empty() and dst != src:
		tail = [door_outside(dst), door_inside(dst), to]
	else:
		tail = [to]
	if blocked(map, here, tail[0]):
		var via := _detour(map, here, tail[0])
		if via != here:
			path.append(via)
	path.append_array(tail)
	return path


## The best single stop between two points: an anchor (or the hub) seen clearly from both.
static func _detour(map: Dictionary, a: Vector2, b: Vector2) -> Vector2:
	var candidates: Array = (map.anchors.patrol as Array).duplicate()
	candidates.append(map.anchors.hub)
	var best := map.anchors.hub as Vector2
	var best_len := INF
	for c: Vector2 in candidates:
		if blocked(map, a, c) or blocked(map, c, b):
			continue
		var length := a.distance_to(c) + c.distance_to(b)
		if length < best_len:
			best_len = length
			best = c
	return best


static func blocked(map: Dictionary, a: Vector2, b: Vector2) -> bool:
	for bld in map.get("buildings", []):
		if _segment_hits_rect(a, b, _rect(bld, MARGIN)):
			return true
	return false


static func building_at(map: Dictionary, p: Vector2) -> Dictionary:
	for bld in map.get("buildings", []):
		if _rect(bld, 0.0).has_point(p):
			return bld
	return {}


static func door_outside(bld: Dictionary) -> Vector2:
	return bld.pos + _door_dir(bld) * (_half_along(bld) + DOOR_OUTSIDE)


static func door_inside(bld: Dictionary) -> Vector2:
	return bld.pos + _door_dir(bld) * maxf(0.0, _half_along(bld) - DOOR_INSIDE)


static func _door_dir(bld: Dictionary) -> Vector2:
	match str(bld.door):
		"north":
			return Vector2(0, -1)
		"south":
			return Vector2(0, 1)
		"west":
			return Vector2(-1, 0)
	return Vector2(1, 0)


static func _half_along(bld: Dictionary) -> float:
	var half: Vector2 = bld.size * 0.5
	return half.y if str(bld.door) in ["north", "south"] else half.x


static func _rect(bld: Dictionary, margin: float) -> Rect2:
	var half: Vector2 = bld.size * 0.5 + Vector2(margin, margin)
	return Rect2(bld.pos - half, half * 2.0)


static func _segment_hits_rect(a: Vector2, b: Vector2, r: Rect2) -> bool:
	if r.has_point(a) or r.has_point(b):
		return true
	var corners := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a, b, corners[i], corners[(i + 1) % 4]) != null:
			return true
	return false
