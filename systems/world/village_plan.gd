class_name VillagePlan
extends RefCounted
## A village as it is laid out: which forged building stands where and which way it fronts, and
## the roads between them. Nothing here sits on a grid: a place is metres east (x) and south (y)
## of the village's middle, and a building is turned to face whatever its front should look at.
## Round the buildings it is dressed: trees scattered where the plan says there are woods, fences
## run along lines and broken in places, and things set down by hand (a well, a wrecked cart).
## Round a village stand its works: walls of forged lengths set end to end along a line (a castle's
## curtain, a stockade, a yard's wall, a quarry's face), broken wherever a road or a building is, and
## dry ditches, which are streams with no water in them. The ground men walk is its bounds: the grid
## it is drawn on is square, and whatever of the square lies beyond the bounds is forest. The land
## need not be flat: its "relief" names the hills, pits and ramps (Relief), and everything is stood
## at the height of the ground under it.
## Read from data/villages/<id>.json, with each building's footprint from the forge's book
## (assets/world/pieces.json).

const PIECES := "res://assets/world/pieces.json"

const TREES := ["oak_a", "oak_b", "ash_a", "oak_a", "fir_a", "fir_b", "sapling", "dead_a", "dead_b"]
const CHARRED := ["charred_a", "charred_b"]
const SCRUB := ["shrub_02", "shrub_04", "shrub_02", "rock_moss_set_01"]
const FENCE_LENGTH := 3.0
const WAY_CLEAR := 6.0     # metres round a way in or out kept clear of scattered stones and shrubs
const STONES_REACH := 4.0   # a set of mossy stones spreads this far round the place it is put
const FIRE_REACH := 9.0   # a tree this near a burnt building burnt with it

const BRIDGE_LONG := 12.0   # the forged bridge (forge/props.py), end to end
const BRIDGE_WIDE := 3.0    # and the width of its deck between the rails
const DRAWBRIDGE_LONG := 8.0   # the bridge over a ditch (forge/works.py)
const WAYS_IN := ["door", "gate", "bay", "arch"]   # the openings a man can walk through
const CAMP_GLADE := 8.0   # no tree stands this near the middle of a camp
const WALL_TREES := 3.5   # nor this near a wall or the lip of a ditch
## What a line of wall is made of (forge/works.py): its pieces by their length, longest first, and how
## far each side of its middle it stops a man ("reach").
const WALLS := {
	"curtain": {"pieces": [["curtain", 6.0], ["curtain_half", 3.0], ["curtain_quarter", 1.5]], "reach": 0.7},
	"palisade": {"pieces": [["palisade", 4.0], ["palisade_half", 2.0], ["palisade_quarter", 1.0]], "reach": 0.2},
	"stakes": {"pieces": [["stakes", 4.0], ["stakes_half", 2.0], ["stakes_quarter", 1.0]], "reach": 0.55},
	"yard": {"pieces": [["yard_wall", 4.0], ["yard_wall_half", 2.0], ["yard_wall_quarter", 1.0]], "reach": 0.25},
	"precinct": {"pieces": [["precinct_wall", 6.0], ["precinct_wall_half", 3.0], ["precinct_wall_quarter", 1.5]], "reach": 0.35},
	"rock": {"pieces": [["rock_face", 6.0], ["rock_face_half", 3.0]], "reach": 1.7},
	"spoil": {"pieces": [["spoil", 4.0], ["spoil_half", 2.0]], "reach": 1.0},
}
const WALL_STEP := 0.25      # a wall's line is looked along this finely for what breaks it
const WALL_ROAD_ROOM := 0.5  # a wall stops this far short of a road's edge
const WALL_LAP := 0.012      # lengths of wall that overlap are set this far out of line by turns, so their faces never lie in one plane

var id := ""
var seed := 1
var half := 90.0                        # from the middle to the edge of the square it is drawn on, metres
var bounds := Rect2(-90, -90, 180, 180) # the ground men walk: beyond it is forest ("edges" in its file; the whole square without)
var tile := 0.5                         # the tile of the grid drawn from it (VillageGrid)
var hub := Vector2.ZERO                 # where the roads meet
var streams: Array = []                 # {width, deep: the width too deep to wade, points, dry: a ditch}
var walls: Array = []                   # {of: a kind in WALLS, points: PackedVector2Array}
var fields: Array = []                  # {rect: Rect2, north: whether its strips run north and south}
var zones: Array = []                   # {id, name, pos, radius, glade: no tree stands this near its middle, patrol: whether parties walk their rounds through it}
var places := {}                        # name -> Vector2: the ways in and out, the boss, the captives
var posts: Array[Vector2] = []          # where a guard would stand
var old_props: Array = []               # {type, at, turn}: props with no forged kind yet (Props)
var fires: Array = []                   # {kind, at}
var stores: Array = []                  # {kind, in: a building id or "", spot or at}: what can be searched
var scatter: Array = []                 # {of: "trees" or "scrub", centre, radius, count}
var fences: Array = []                  # {points: PackedVector2Array, broken: the share of it down}
var set_down: Array = []                # {piece or model, at, turn in degrees, of: the side whose it is (gone when that side goes), name}
var buildings: Array[Dictionary] = []   # {piece, at: Vector2, turn: radians about up, size: Vector2(along, across), burnt, astride}
var roads: Array[Dictionary] = []       # {width, points: PackedVector2Array}
var relief := Relief.new()              # the lie of the land: flat, unless its file names hills and pits ("relief")


static func load_plan(village: String) -> VillagePlan:
	var plan := VillagePlan.new()
	plan._read(_json("res://data/villages/%s.json" % village), _json(PIECES))
	return plan


static func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _read(laid: Dictionary, pieces: Dictionary) -> void:
	id = str(laid.id)
	seed = int(laid.get("seed", 1))
	half = float(laid.get("half", 90.0))
	tile = float(laid.get("tile", 0.5))
	hub = _point(laid.get("hub", [0, 0]))
	bounds = Rect2(-half, -half, half * 2.0, half * 2.0)
	if laid.has("edges"):
		var e: Dictionary = laid.edges
		bounds = Rect2(float(e.west), float(e.north), float(e.east) - float(e.west), float(e.south) - float(e.north))
	for st: Dictionary in laid.get("streams", []):
		streams.append({"width": float(st.width), "deep": float(st.deep), "points": _points(st.points), "dry": false})
	for ditch: Dictionary in laid.get("ditches", []):
		streams.append({"width": float(ditch.width), "deep": float(ditch.width), "points": _points(ditch.points), "dry": true})
	for w: Dictionary in laid.get("walls", []):
		walls.append({"of": str(w.of), "points": _points(w.points)})
	for fl: Dictionary in laid.get("fields", []):
		fields.append({"rect": Rect2(_point(fl.from), _point(fl.to) - _point(fl.from)).abs(), "north": str(fl.strips) == "north"})
	for z: Dictionary in laid.get("zones", []):
		zones.append({"id": str(z.id), "name": str(z.name), "pos": _point(z.at), "radius": float(z.radius),
			"glade": float(z.get("glade", CAMP_GLADE if str(z.id).ends_with("_camp") else 0.0)), "patrol": bool(z.get("patrol", true))})
	for name: String in laid.get("places", {}):
		places[name] = _point(laid.places[name])
	for p: Array in laid.get("posts", []):
		posts.append(_point(p))
	for op: Dictionary in laid.get("old_props", []):
		old_props.append({"type": str(op.type), "at": _point(op.at), "turn": deg_to_rad(float(op.get("turn", 0.0)))})
	for f: Dictionary in laid.get("fires", []):
		fires.append({"kind": str(f.kind), "at": _point(f.at), "of": str(f.get("of", ""))})
	stores = laid.get("containers", [])
	for patch: Dictionary in laid.get("scatter", []):
		scatter.append({"of": str(patch.of), "centre": Vector2(patch.centre[0], patch.centre[1]), "radius": float(patch.radius), "count": int(patch.count)})
	for f: Dictionary in laid.get("fences", []):
		var line := PackedVector2Array()
		for p: Array in f.points:
			line.append(Vector2(p[0], p[1]))
		fences.append({"points": line, "broken": float(f.get("broken", 0.0))})
	for thing: Dictionary in laid.get("props", []):
		set_down.append({"piece": str(thing.get("piece", "")), "model": str(thing.get("model", "")), "at": Vector2(thing.at[0], thing.at[1]),
			"turn": deg_to_rad(float(thing.get("turn", 0.0))), "of": str(thing.get("of", "")), "name": str(thing.get("name", ""))})
	for r: Dictionary in laid.roads:
		var points := PackedVector2Array()
		for p: Array in r.points:
			points.append(Vector2(p[0], p[1]))
		roads.append({"name": str(r.get("name", "")), "width": float(r.width), "points": points})
	var forms := []
	for form: Dictionary in laid.get("relief", []):
		var read := form.duplicate()
		for line: String in ["outline", "points"]:
			if form.has(line):
				read[line] = _points(form[line])
		forms.append(read)
	if not forms.is_empty():
		relief = Relief.build(forms, half, roads)
	var cottages := 0
	for b: Dictionary in laid.buildings:
		var piece: Dictionary = pieces[b.piece]
		var at := Vector2(b.at[0], b.at[1])
		var kind := str(b.get("kind", "cottage"))
		if kind == "cottage" and not b.has("id"):
			cottages += 1
		buildings.append({
			"piece": str(b.piece), "at": at, "turn": turn_to(at, Vector2(b.faces[0], b.faces[1])),
			"size": Vector2(piece.length, piece.width), "burnt": bool(piece.burnt), "astride": bool(b.get("astride", false)),
			"id": str(b.get("id", "c%d" % cottages)), "kind": kind, "height": float(piece.get("height", 2.6)),
			"stone": bool(piece.get("stone", false)), "thick": float(piece.get("thick", 0.16)), "roofed": bool(piece.get("roofed", true)),
			"chimney": bool(piece.get("chimney", false)), "openings": piece.get("openings", {}),
		})


static func _point(p: Array) -> Vector2:
	return Vector2(p[0], p[1])


static func _points(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in list:
		out.append(_point(p))
	return out


func building(building_id: String) -> Dictionary:
	for b in buildings:
		if b.id == building_id:
			return b
	return {}


## A place in a building's own frame (metres along it from its middle, and across it toward its
## front) as a place on the ground.
## The id of the building a place is inside the walls of, or "".
func building_over(place: Vector2) -> String:
	for b in buildings:
		if Geometry2D.is_point_in_polygon(place, footprint(b)):
			return str(b.id)
	return ""


static func out_of(b: Dictionary, along: float, across: float) -> Vector2:
	var ahead := front(b.turn)
	return (b.at as Vector2) + Vector2(ahead.y, -ahead.x) * along + ahead * across


## A spot inside a building, given as shares of its room (-1 to 1 along it and across it, 1
## across being hard against its front wall), kept a pace off the walls.
static func spot_in(b: Dictionary, spot: Vector2) -> Vector2:
	var room: Vector2 = (b.size as Vector2) / 2.0 - Vector2.ONE * (float(b.thick) + 0.55)
	return out_of(b, spot.x * room.x, spot.y * room.y)


## A building's walls as they stand on the ground: "walls" the solid runs and "ways" the openings
## a man walks through, each run [from, to] along the wall's middle.
static func wall_runs(b: Dictionary) -> Dictionary:
	var hx: float = b.size.x / 2.0
	var hy: float = b.size.y / 2.0
	# each wall as the forge builds it: from its left end as you face it from outside
	var sides := {"front": [Vector2(-hx, hy), Vector2(1, 0), b.size.x], "back": [Vector2(hx, -hy), Vector2(-1, 0), b.size.x],
		"left": [Vector2(-hx, -hy), Vector2(0, 1), b.size.y], "right": [Vector2(hx, hy), Vector2(0, -1), b.size.y]}
	var walls := []
	var ways := []
	for side: String in sides:
		var start: Vector2 = sides[side][0]
		var way: Vector2 = sides[side][1]
		var span: float = sides[side][2]
		var gaps := []
		for o: Array in (b.openings as Dictionary).get(side, []):
			if str(o[0]) in WAYS_IN:
				gaps.append([float(o[1]) - float(o[2]) / 2.0, float(o[1]) + float(o[2]) / 2.0])
		gaps.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var from := 0.0
		for gap: Array in gaps:
			walls.append([out_of(b, start.x + way.x * from, start.y + way.y * from), out_of(b, start.x + way.x * gap[0], start.y + way.y * gap[0])])
			ways.append([out_of(b, start.x + way.x * gap[0], start.y + way.y * gap[0]), out_of(b, start.x + way.x * gap[1], start.y + way.y * gap[1])])
			from = gap[1]
		walls.append([out_of(b, start.x + way.x * from, start.y + way.y * from), out_of(b, start.x + way.x * span, start.y + way.y * span)])
	return {"walls": walls, "ways": ways}


## A pace outside the middle of each way into a building.
static func doorsteps(b: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for way: Array in wall_runs(b).ways:
		var middle: Vector2 = (way[0] + way[1]) / 2.0
		var across: Vector2 = (way[1] - way[0]).normalized().orthogonal()
		out.append(middle + across * (1.4 if across.dot(middle - (b.at as Vector2)) > 0.0 else -1.4))
	return out


## The line a man walks through each way into a building, from a stride outside it to a stride
## inside: each [from, to].
static func ways_through(b: Dictionary, stride := 1.3) -> Array:
	var out := []
	for way: Array in wall_runs(b).ways:
		var middle: Vector2 = (way[0] + way[1]) / 2.0
		var across: Vector2 = (way[1] - way[0]).normalized().orthogonal()
		out.append([middle - across * stride, middle + across * stride])
	return out


## Where each road meets a stream or a ditch, a bridge carries it over: each {piece, at, turn,
## along: the way the road runs there, long: the bridge from end to end}.
func bridges() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for road in roads:
		var way: PackedVector2Array = road.points
		for stream: Dictionary in streams:
			var water: PackedVector2Array = stream.points
			for i in way.size() - 1:
				for k in water.size() - 1:
					var met: Variant = Geometry2D.segment_intersects_segment(way[i], way[i + 1], water[k], water[k + 1])
					if met != null:
						var along := (way[i + 1] - way[i]).normalized()
						out.append({"piece": "drawbridge" if stream.dry else "bridge", "at": met, "turn": atan2(-along.y, along.x), "along": along,
							"long": DRAWBRIDGE_LONG if stream.dry else BRIDGE_LONG})
	return out


## Whether a place is on the deck of a bridge.
func on_a_bridge(place: Vector2) -> bool:
	for bridge in bridges():
		var from: Vector2 = place - bridge.at
		if absf(from.dot(bridge.along)) <= float(bridge.long) / 2.0 and absf(from.dot((bridge.along as Vector2).orthogonal())) <= BRIDGE_WIDE / 2.0:
			return true
	return false


func in_water(place: Vector2, bank := 0.0) -> bool:
	for stream: Dictionary in streams:
		var points: PackedVector2Array = stream.points
		for k in points.size() - 1:
			if place.distance_to(Geometry2D.get_closest_point_to_segment(place, points[k], points[k + 1])) < float(stream.width) / 2.0 + bank:
				return true
	return false


func in_a_field(place: Vector2) -> bool:
	for field: Dictionary in fields:
		if (field.rect as Rect2).has_point(place):
			return true
	return false


## Whether a place is in the glade of a camp, a yard or a ward, where no tree stands.
func in_a_glade(place: Vector2) -> bool:
	for z: Dictionary in zones:
		if place.distance_to(z.pos) < float(z.glade):
			return true
	return false


## What can be searched, each {kind, pos, building: the id of the building it is in or ""}.
func containers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Dictionary in stores:
		var within := str(c.get("in", ""))
		var pos: Vector2 = spot_in(building(within), _point(c.spot)) if within != "" else _point(c.at)
		out.append({"kind": str(c.kind), "pos": pos, "building": within})
	return out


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
	if in_water(place, 0.4):
		return false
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
			if not open_ground(place, margin, verge) or not bounds.grow(-2.0).has_point(place):
				continue
			if of == "trees" and (in_a_field(place) or in_a_glade(place) or _by_a_store(place) or by_a_wall(place, WALL_TREES)):
				continue
			var stones := of != "trees" and str(SCRUB[pick % SCRUB.size()]).begins_with("rock")
			if of != "trees" and _by_a_way(place, STONES_REACH if stones else 0.0):
				continue
			if stones and not open_ground(place, margin + STONES_REACH, verge + STONES_REACH):   # a set of stones lies wide of where it is put
				continue
			if of == "trees":
				out.append({"piece": CHARRED[pick % CHARRED.size()] if scorched(place) else TREES[pick % TREES.size()], "at": place, "turn": turn, "scale": scale})
			else:
				out.append({"model": SCRUB[pick % SCRUB.size()], "at": place, "turn": turn, "scale": scale})
	return out


## Whether a place is where people come in, go out or are found (the ways in and out, the boss,
## a captive): no stone or shrub is scattered there to be stood in or caught on. reach: how far
## the thing lies from where it is put.
func _by_a_way(place: Vector2, reach := 0.0) -> bool:
	for name: String in places:
		if place.distance_to(places[name]) < WAY_CLEAR + reach:
			return true
	return false


## Whether something to be searched lies out of doors within a few paces of a place.
func _by_a_store(place: Vector2) -> bool:
	for c: Dictionary in stores:
		if c.has("at") and place.distance_to(_point(c.at)) < 2.5:
			return true
	for name: String in places:
		if place.distance_to(places[name]) < 2.5:
			return true
	return false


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


## The lengths of every wall, each {piece, at, turn}: laid end to end along each line wherever no
## road crosses it and no building stands in it (a gatehouse astride the road is the way through),
## in the longest pieces that fit, the last of a run lapped over its neighbour rather than left short.
func wall_lengths() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for wall: Dictionary in walls:
		var points: PackedVector2Array = wall.points
		for k in points.size() - 1:
			for run: Array in _free_runs(points[k], points[k + 1]):
				_lay(out, str(wall.of), run[0], run[1])
	return out


## The stretches of a line from a to b that no road crosses and no building stands in: each [from, to].
func _free_runs(a: Vector2, b: Vector2) -> Array:
	var runs := []
	var long := a.distance_to(b)
	var way := (b - a) / maxf(long, 0.001)
	var began := -1.0
	var n := ceili(long / WALL_STEP)
	for i in n + 2:
		var gone := minf(i * WALL_STEP, long)
		var free := i <= n and _wall_may_stand(a + way * gone)
		if free and began < 0.0:
			began = gone
		elif not free and began >= 0.0:
			var ended := maxf(began, (i - 1) * WALL_STEP)
			if ended - began >= WALL_STEP * 2.0:
				runs.append([a + way * began, a + way * ended])
			began = -1.0
	return runs


func _wall_may_stand(place: Vector2) -> bool:
	for b in buildings:
		if Geometry2D.is_point_in_polygon(place, footprint(b, 0.1)):
			return false
	for road in roads:
		var points: PackedVector2Array = road.points
		for k in points.size() - 1:
			if place.distance_to(Geometry2D.get_closest_point_to_segment(place, points[k], points[k + 1])) < float(road.width) / 2.0 + WALL_ROAD_ROOM:
				return false
	return true


## Pieces of a kind of wall from a to b: the longest first, then the shorter ones, and if what is
## left is shorter than the shortest, one more of those, the run lapped so it ends where it should.
func _lay(out: Array[Dictionary], of: String, a: Vector2, b: Vector2) -> void:
	var pieces: Array = WALLS[of].pieces
	var long := a.distance_to(b)
	var way := (b - a).normalized()
	var chosen := []
	var left := long
	for piece: Array in pieces:
		while left >= float(piece[1]) - 0.01:
			chosen.append(piece)
			left -= float(piece[1])
	if left > 0.05:
		chosen.append(pieces[-1])
		left -= float(pieces[-1][1])
	var lap := -left / maxf(1.0, chosen.size() - 1.0) if chosen.size() > 1 else 0.0   # left < 0: the run is too long by that much
	var gone := left / 2.0 if chosen.size() == 1 else 0.0
	var across := way.orthogonal()
	for i in chosen.size():
		var length := float(chosen[i][1])
		var middle := a + way * (gone + length / 2.0) + across * (WALL_LAP if i % 2 == 1 and lap > 0.0 else 0.0)
		out.append({"piece": str(chosen[i][0]), "at": middle, "turn": atan2(-way.y, way.x), "long": length, "of": of})
		gone += length - lap


## Whether a place is within reach of a wall's line or of a ditch's lip.
func by_a_wall(place: Vector2, reach: float) -> bool:
	for wall: Dictionary in walls:
		var points: PackedVector2Array = wall.points
		for k in points.size() - 1:
			if place.distance_to(Geometry2D.get_closest_point_to_segment(place, points[k], points[k + 1])) < reach + float(WALLS[wall.of].reach):
				return true
	return in_water(place, reach)


## The things set down by hand that stand clear of every building.
func props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for thing: Dictionary in set_down:
		if open_ground(thing.at, 0.3, -100.0):
			out.append(thing)
	return out
