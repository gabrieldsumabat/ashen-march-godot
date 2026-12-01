class_name RoadSigns
extends RefCounted
## Where a village's signposts stand and what each arm says. A post stands beside every place
## where roads meet inside the village, and has an arm along each road that leaves it, naming the
## place that road leads to: a way out of the village, or a part of it (the hall, the mill).
## The user (2026-12-01): "I want to make the map feel more alive with ... road signs", to "help
## guide players".
##
## named: the places an arm may name, each {"name", "at": Vector2}.
## A post: {"at": Vector2, "arms": [{"name", "toward": Vector2 (a unit, the way the arm points)}]}.

const JOIN := 2.5       # metres: a road's end this near another road meets it
const SAME := 7.0       # metres: meetings this near each other share one post
const EDGE := 10.0      # metres from the map's edge: a road ending nearer has left the village
const LEADS_TO := 24.0  # metres: a road ending this near a named place leads to it
const HERE := 14.0      # metres: a place this near the post is not signed from it
const STAND_OFF := 1.3  # metres from a road's edge to the post
const ARMS_MOST := 4
const HOPS := 3         # how many roads on from one road's end an arm may follow


## Every signpost of a village.
static func posts(plan: VillagePlan, named: Array) -> Array:
	var out: Array = []
	for meeting in meetings(plan):
		var arms := arms_at(plan, meeting, named)
		if arms.size() < 2:
			continue
		out.append({"at": beside(plan, meeting), "arms": arms})
	return out


## Where roads meet inside the village: each road's end that lies on another road, near ones
## counted once.
static func meetings(plan: VillagePlan) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for which in plan.roads.size():
		var points: PackedVector2Array = plan.roads[which].points
		for end: Vector2 in [points[0], points[points.size() - 1]]:
			if maxf(absf(end.x), absf(end.y)) > plan.half - EDGE:
				continue
			if not _on_another(plan, end, which):
				continue
			var known := false
			for other in found:
				known = known or other.distance_to(end) < SAME
			if not known:
				found.append(end)
	return found


## The arms of a post at a meeting of roads: one along each way a road leaves it, for each that
## leads somewhere with a name, the nearest first by the way it points round from north.
static func arms_at(plan: VillagePlan, meeting: Vector2, named: Array) -> Array:
	var arms: Array = []
	var said := {}
	for which in plan.roads.size():
		var points: PackedVector2Array = plan.roads[which].points
		var nearest := _nearest_on(points, meeting)
		if (nearest.at as Vector2).distance_to(meeting) > SAME:
			continue
		for forward: bool in [true, false]:
			var rest := _rest(points, nearest, forward)
			if _length(rest) < HERE:
				continue
			var leads := _leads_to(plan, rest[rest.size() - 1], which, named, meeting, HOPS)
			if leads == "" or said.has(leads):
				continue
			said[leads] = true
			arms.append({"name": leads, "toward": _way_along(rest)})
	arms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.toward as Vector2).angle() < (b.toward as Vector2).angle())
	return arms.slice(0, ARMS_MOST)


## Where the post stands for a meeting of roads: off every road's edge, on open ground, as near
## the meeting as that allows.
static func beside(plan: VillagePlan, meeting: Vector2) -> Vector2:
	var best := meeting
	var best_clear := -INF
	for ring in 4:
		var reach := 3.0 + ring * 1.5
		for step in 16:
			var place := meeting + Vector2.RIGHT.rotated(TAU * step / 16.0) * reach
			if not plan.open_ground(place, 1.0, STAND_OFF):
				continue
			var clear := plan.to_the_road(place)
			if clear > best_clear:
				best_clear = clear
				best = place
		if best_clear > -INF:
			return best
	return best


static func _on_another(plan: VillagePlan, place: Vector2, but: int) -> bool:
	for which in plan.roads.size():
		if which != but and (_nearest_on(plan.roads[which].points, place).at as Vector2).distance_to(place) < JOIN:
			return true
	return false


## The named place a road's end leads to: one near that end, or failing that wherever a road
## that goes on from there leads.
static func _leads_to(plan: VillagePlan, end: Vector2, along: int, named: Array, from: Vector2, hops: int) -> String:
	var best := ""
	var best_d := LEADS_TO
	for place: Dictionary in named:
		var d := (place.at as Vector2).distance_to(end)
		if d < best_d and (place.at as Vector2).distance_to(from) > HERE:
			best_d = d
			best = str(place.name)
	if best != "" or hops <= 0:
		return best
	for which in plan.roads.size():
		if which == along:
			continue
		var points: PackedVector2Array = plan.roads[which].points
		if points[0].distance_to(end) < JOIN:
			return _leads_to(plan, points[points.size() - 1], which, named, from, hops - 1)
		if points[points.size() - 1].distance_to(end) < JOIN:
			return _leads_to(plan, points[0], which, named, from, hops - 1)
	return ""


## The point of a line nearest a place: {"at", "leg": the leg of the line it is on}.
static func _nearest_on(points: PackedVector2Array, place: Vector2) -> Dictionary:
	var out := {"at": points[0], "leg": 0}
	var best := INF
	for k in points.size() - 1:
		var at := Geometry2D.get_closest_point_to_segment(place, points[k], points[k + 1])
		if at.distance_to(place) < best:
			best = at.distance_to(place)
			out = {"at": at, "leg": k}
	return out


## What is left of a line from a point on it to one of its ends.
static func _rest(points: PackedVector2Array, from: Dictionary, forward: bool) -> PackedVector2Array:
	var rest := PackedVector2Array([from.at])
	if forward:
		for k in range(int(from.leg) + 1, points.size()):
			rest.append(points[k])
	else:
		for k in range(int(from.leg), -1, -1):
			rest.append(points[k])
	return rest


static func _length(line: PackedVector2Array) -> float:
	var total := 0.0
	for k in line.size() - 1:
		total += line[k].distance_to(line[k + 1])
	return total


## The way a line sets off, taken over its first few metres so a kink at its start does not
## turn the arm.
static func _way_along(line: PackedVector2Array) -> Vector2:
	var gone := 0.0
	for k in line.size() - 1:
		gone += line[k].distance_to(line[k + 1])
		if gone >= 8.0:
			return (line[k + 1] - line[0]).normalized()
	return (line[line.size() - 1] - line[0]).normalized()
