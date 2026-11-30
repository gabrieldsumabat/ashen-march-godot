class_name VillagePlan
extends RefCounted
## A village as it is laid out: which forged building stands where and which way it fronts, and
## the roads between them. Nothing here sits on a grid: a place is metres east (x) and south (y)
## of the village's middle, and a building is turned to face whatever its front should look at.
## Round the buildings it is dressed: trees scattered where the plan says there are woods, fences
## run along lines and broken in places, and things set down by hand (a well, a wrecked cart).
## Read from data/villages/<id>.json, with each building's footprint from the forge's book
## (assets/world/pieces.json).

const PIECES := "res://assets/world/pieces.json"

const TREES := ["oak_a", "oak_b", "ash_a", "oak_a", "fir_a", "fir_b", "sapling", "dead_a", "dead_b"]
const CHARRED := ["charred_a", "charred_b"]
const SCRUB := ["shrub_02", "shrub_04", "shrub_02", "rock_moss_set_01"]
const FENCE_LENGTH := 3.0
const FIRE_REACH := 9.0   # a tree this near a burnt building burnt with it

var id := ""
var seed := 1
var scatter: Array = []                 # {of: "trees" or "scrub", centre, radius, count}
var fences: Array = []                  # {points: PackedVector2Array, broken: the share of it down}
var set_down: Array = []                # {piece or model, at, turn in degrees}
var buildings: Array[Dictionary] = []   # {piece, at: Vector2, turn: radians about up, size: Vector2(along, across), burnt, astride}
var roads: Array[Dictionary] = []       # {width, points: PackedVector2Array}


static func load_plan(village: String) -> VillagePlan:
	var plan := VillagePlan.new()
	plan._read(_json("res://data/villages/%s.json" % village), _json(PIECES))
	return plan


static func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _read(laid: Dictionary, pieces: Dictionary) -> void:
	id = str(laid.id)
	seed = int(laid.get("seed", 1))
	for patch: Dictionary in laid.get("scatter", []):
		scatter.append({"of": str(patch.of), "centre": Vector2(patch.centre[0], patch.centre[1]), "radius": float(patch.radius), "count": int(patch.count)})
	for f: Dictionary in laid.get("fences", []):
		var line := PackedVector2Array()
		for p: Array in f.points:
			line.append(Vector2(p[0], p[1]))
		fences.append({"points": line, "broken": float(f.get("broken", 0.0))})
	for thing: Dictionary in laid.get("props", []):
		set_down.append({"piece": str(thing.get("piece", "")), "model": str(thing.get("model", "")), "at": Vector2(thing.at[0], thing.at[1]),
			"turn": deg_to_rad(float(thing.get("turn", 0.0)))})
	for r: Dictionary in laid.roads:
		var points := PackedVector2Array()
		for p: Array in r.points:
			points.append(Vector2(p[0], p[1]))
		roads.append({"width": float(r.width), "points": points})
	for b: Dictionary in laid.buildings:
		var piece: Dictionary = pieces[b.piece]
		var at := Vector2(b.at[0], b.at[1])
		buildings.append({
			"piece": str(b.piece), "at": at, "turn": turn_to(at, Vector2(b.faces[0], b.faces[1])),
			"size": Vector2(piece.length, piece.width), "burnt": bool(piece.burnt), "astride": bool(b.get("astride", false)),
		})


## The turn about the upright that points a building's front, which a forged piece has on its
## south side, from where it stands at a place it should look at.
static func turn_to(from: Vector2, toward: Vector2) -> float:
	return atan2(toward.x - from.x, toward.y - from.y)


## The way a turned building's front looks, on the ground.
static func front(turn: float) -> Vector2:
	return Vector2(sin(turn), cos(turn))


## The four corners of a building's walls on the ground, each pushed out by a margin.
static func footprint(building: Dictionary, margin := 0.0) -> PackedVector2Array:
	var across := front(building.turn)
	var along := Vector2(across.y, -across.x)
	var half: Vector2 = building.size / 2.0 + Vector2(margin, margin)
	var at: Vector2 = building.at
	return PackedVector2Array([at - along * half.x - across * half.y, at + along * half.x - across * half.y,
		at + along * half.x + across * half.y, at - along * half.x + across * half.y])


## Each pair of buildings (by their places in the list) standing closer than a gap to each other.
func crowded(gap := 1.5) -> Array:
	var out := []
	for i in buildings.size():
		for j in range(i + 1, buildings.size()):
			if not Geometry2D.intersect_polygons(footprint(buildings[i], gap / 2.0), footprint(buildings[j], gap / 2.0)).is_empty():
				out.append([i, j])
	return out


## The buildings a road runs into, but for those built astride one (a gatehouse).
func in_the_road() -> Array:
	var out := []
	for i in buildings.size():
		if buildings[i].astride:
			continue
		for road in roads:
			if not Geometry2D.intersect_polyline_with_polygon(road.points, footprint(buildings[i], float(road.width) / 2.0 + 0.5)).is_empty():
				out.append(i)
				break
	return out


## How far a place is from the nearest road's middle.
func to_the_road(place: Vector2) -> float:
	var nearest := INF
	for road in roads:
		var points: PackedVector2Array = road.points
		for k in points.size() - 1:
			nearest = minf(nearest, place.distance_to(Geometry2D.get_closest_point_to_segment(place, points[k], points[k + 1])))
	return nearest


## Whether a place is clear of every building (by a margin) and of every road (by a verge).
func open_ground(place: Vector2, margin: float, verge: float) -> bool:
	for b in buildings:
		if Geometry2D.is_point_in_polygon(place, footprint(b, margin)):
			return false
	for road in roads:
		var points: PackedVector2Array = road.points
		for k in points.size() - 1:
			if place.distance_to(Geometry2D.get_closest_point_to_segment(place, points[k], points[k + 1])) < float(road.width) / 2.0 + verge:
				return false
	return true


## Whether a fire that took a building would have reached a place.
func scorched(place: Vector2) -> bool:
	for b in buildings:
		if b.burnt and Geometry2D.is_point_in_polygon(place, footprint(b, FIRE_REACH)):
			return true
	return false


## The trees, each {piece, at, turn, scale}: scattered through the plan's woods, the same way
## every time, none in a house or a road, and those a fire reached left charred.
func trees() -> Array[Dictionary]:
	return _scattered("trees", 3.0, 1.6)


## Shrubs and mossy stones, each {model, at, turn, scale}.
func scrub() -> Array[Dictionary]:
	return _scattered("scrub", 1.0, 0.6)


func _scattered(of: String, margin: float, verge: float) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + of.hash()
	var out: Array[Dictionary] = []
	for patch: Dictionary in scatter:
		if patch.of != of:
			continue
		for n in int(patch.count):
			var place: Vector2 = patch.centre + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * float(patch.radius)
			var pick := rng.randi()
			var turn := rng.randf() * TAU
			var scale := rng.randf_range(0.8, 1.25)
			if not open_ground(place, margin, verge):
				continue
			if of == "trees":
				out.append({"piece": CHARRED[pick % CHARRED.size()] if scorched(place) else TREES[pick % TREES.size()], "at": place, "turn": turn, "scale": scale})
			else:
				out.append({"model": SCRUB[pick % SCRUB.size()], "at": place, "turn": turn, "scale": scale})
	return out


## The fences as lengths of post and rail, each {piece, at, turn}: set end to end along each
## line, some of them broken, and none where a road or a house is (a way through is left).
func fence_lengths() -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 101
	var out: Array[Dictionary] = []
	for fence: Dictionary in fences:
		var points: PackedVector2Array = fence.points
		for k in points.size() - 1:
			var way := (points[k + 1] - points[k]).normalized()
			var count := int(points[k].distance_to(points[k + 1]) / FENCE_LENGTH)
			for n in count:
				var middle := points[k] + way * FENCE_LENGTH * (n + 0.5)
				var down := rng.randf() < float(fence.broken)
				if open_ground(middle, 0.6, 0.8):
					out.append({"piece": "fence_broken" if down else "fence", "at": middle, "turn": atan2(-way.y, way.x)})
	return out


## The things set down by hand that stand clear of every building.
func props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for thing: Dictionary in set_down:
		if open_ground(thing.at, 0.3, -100.0):
			out.append(thing)
	return out
