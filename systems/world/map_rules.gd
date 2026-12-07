class_name MapRules
extends RefCounted
## The rules any map must keep for men to get about it, checked against where a man can really
## stand (NavGrid) so that a new map is put right in its data, not patched in the game:
##   ways_in     every way into every building can be walked through, from the ground outside to
##               the floor inside
##   rooms       no part of a building's floor is cut off (a chest set across an aisle, a room
##               with no door)
##   squeezes    no building is entered only by brushing past something (a bench across its door)
##   searchable  everything that can be searched can be come up to
##   places      every place the game sends anyone (the ways in and out, the boss, a captive, a
##               guard's post, a patrol's turning point, where the roads meet) is open ground
##   platforms   no floor is a step up that a walker cannot climb (a dais, a raised threshold)
##   bridges     every bridge runs square to the compass: the walk grid is square, and a bridge
##               set askew to it has edges men catch on and stand at
##   level       where the land rises and falls (Relief), every building, every length of wall and
##               every bridge stands on level ground: a house on a hillside has a corner in the air
##   indoors     a place that is to be inside a building (a band's leader sits in his hold's main
##               house) is inside one
## Each rule answers with what breaks it: {"rule", "at": where, "text": what is wrong, in words}.
## check() runs them all; RaidScene's --rules runs it on a map stood up, and prints them.

const SEARCH_REACH := 1.6      # a thing to search is come up to within this, m
const PLACE_REACH := 1.0       # a place is open ground if some is within this of it, m
const ROOM_CUT := 4.0          # this much floor cut off is a room cut off, m² (less is a nook behind a bed)
const STEP_LOW := 0.1          # a floor this far above the one beside it stops a walker...
const STEP_HIGH := 0.6         # ...and above this it is a table, not a floor
const PLATFORM_ACROSS := 5     # a floor is this many cells square, flat (a bench is not)
const FLAT := 0.02             # heights within this are one floor, m
const WELL_INSIDE := 0.75      # a building is entered once a man is this far inside its walls, m
const SQUARE := 0.996          # the cosine of the most a bridge may be turned from the compass (5 degrees)
const LEVEL := 0.06            # the ground under a building or a length of wall may fall this much from end to end, m
const LEVEL_ROOM := 0.3        # and is level this far out from a building's walls, m


## Everything a map breaks. plan: the village; places: [{"what", "at", "indoors": it is to be inside
## a building}] every place anyone is sent (places_of); containers: [{"id", "pos"}]; heights: cell -> how high the floor or what stands
## on it is there (may be empty: platforms are then not looked for).
static func check(nav: NavGrid, plan: VillagePlan, places: Array, containers: Array, heights := {}) -> Array[Dictionary]:
	var ground := nav.ground_from(plan.hub)
	var easy := nav.ground_from(plan.hub, true)
	var out: Array[Dictionary] = []
	for b in plan.buildings:
		out.append_array(ways_in(nav, ground, b))
		out.append_array(rooms(nav, ground, b))
		out.append_array(squeezes(nav, ground, easy, b))
		out.append_array(platforms(nav, heights, b))
	out.append_array(bridges(plan))
	out.append_array(level(plan))
	out.append_array(indoors(plan, places))
	out.append_array(searchable(nav, ground, containers, plan.buildings))
	out.append_array(places_open(nav, ground, places))
	return out


## The places a map sends anyone to (MapDb.get_map's dictionary), each {"what", "at"}.
static func places_of(map: Dictionary) -> Array:
	var out := []
	for list_name: String in ["starts", "exits", "captives", "roads_in"]:
		for e: Dictionary in map.get(list_name, []):
			out.append({"what": "%s (%s)" % [str(e.get("name", e.id)), list_name.trim_suffix("s")], "at": e.pos})
	for hold: Dictionary in map.get("holds", []):
		out.append({"what": "the middle of %s" % str(hold.name), "at": hold.pos})
		out.append({"what": "the way into %s" % str(hold.name), "at": hold.gate})
		out.append({"what": "the leader's place in the main house of %s" % str(hold.name), "at": hold.get("house", hold.pos), "indoors": true})
	if map.has("castle"):
		out.append({"what": "the castle's gate", "at": map.castle.gate_pos})
		out.append({"what": "the castle's ward", "at": map.castle.ward_pos})
		for p: Vector2 in map.castle.posts:
			out.append({"what": "a post of the castle's garrison", "at": p})
	if not (map.get("boss", {}) as Dictionary).is_empty():
		out.append({"what": "the boss's place", "at": map.boss.pos})
	var anchors: Dictionary = map.get("anchors", {})
	for p: Vector2 in anchors.get("posts", []):
		out.append({"what": "a guard's post", "at": p})
	for p: Vector2 in anchors.get("patrol", []):
		out.append({"what": "a patrol's turning point", "at": p})
	if anchors.has("hub"):
		out.append({"what": "where the roads meet", "at": anchors.hub})
	return out


## Whether any ground a man can walk to (ground: NavGrid.ground_from) is within reach of a place.
## fits: a test of such ground's place, if only some of it will do (the same side of a wall).
static func near_ground(nav: NavGrid, ground: PackedByteArray, at: Vector2, reach: float, fits := Callable()) -> bool:
	var from := nav.cell_of(at - Vector2.ONE * reach)
	var to := nav.cell_of(at + Vector2.ONE * reach)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var c := Vector2i(x, y)
			if not nav.inside(c) or ground[x + y * nav.side] == 0 or nav.middle_of(c).distance_to(at) > reach:
				continue
			if not fits.is_valid() or fits.call(nav.middle_of(c)):
				return true
	return false


## Which building a place is in (its place in the list), or -1 out of doors.
static func building_at(buildings: Array, at: Vector2) -> int:
	for i in buildings.size():
		if Geometry2D.is_point_in_polygon(at, VillagePlan.footprint(buildings[i])):
			return i
	return -1


## A building's ways in that cannot be walked through: an end of one (a stride outside, a stride
## inside) with no ground a man can walk to beside it.
static func ways_in(nav: NavGrid, ground: PackedByteArray, b: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var walls := VillagePlan.footprint(b)
	for way: Array in VillagePlan.ways_through(b):
		for end: Vector2 in way:
			if near_ground(nav, ground, end, PLACE_REACH):
				continue
			var side := "inside" if Geometry2D.is_point_in_polygon(end, walls) else "outside"
			out.append(_broken("ways_in", end, "a way into %s is blocked %s it" % [_called(b), side]))
			break
	return out


## The floor of a building that is open but cannot be walked to, if it is a room's worth.
static func rooms(nav: NavGrid, ground: PackedByteArray, b: Dictionary) -> Array[Dictionary]:
	var cut := 0
	var middle := Vector2.ZERO
	for c in _floor(nav, b):
		if nav.open(c) and ground[c.x + c.y * nav.side] == 0:
			cut += 1
			middle += nav.middle_of(c)
	var area := cut * nav.cell * nav.cell
	var out: Array[Dictionary] = []
	if area >= ROOM_CUT:
		out.append(_broken("rooms", middle / cut, "%.0f m² of the floor of %s cannot be walked to" % [area, _called(b)]))
	return out


## A building a man gets into, but only by brushing past something (easy: the ground walked to
## without any squeeze).
static func squeezes(nav: NavGrid, ground: PackedByteArray, easy: PackedByteArray, b: Dictionary) -> Array[Dictionary]:
	var reached := false
	var at := Vector2.ZERO
	for c in _floor(nav, b, WELL_INSIDE):
		var i := c.x + c.y * nav.side
		if easy[i] == 1:
			return []
		if ground[i] == 1 and not reached:
			reached = true
			at = nav.middle_of(c)
	var out: Array[Dictionary] = []
	if reached:
		out.append(_broken("squeezes", at, "the only way into %s is a squeeze past something" % _called(b)))
	return out


## Things to search that nobody can come up to: from inside the building a thing is in, or from
## out of doors if it is out of doors (ground on the far side of a wall does not count).
static func searchable(nav: NavGrid, ground: PackedByteArray, containers: Array, buildings: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Dictionary in containers:
		var home := building_at(buildings, c.pos)
		var same_side := func(p: Vector2) -> bool: return building_at(buildings, p) == home
		if not near_ground(nav, ground, c.pos, SEARCH_REACH, same_side):
			out.append(_broken("searchable", c.pos, "%s cannot be come up to" % str(c.id)))
	return out


## Places anyone is sent that are not open ground a man can walk to.
static func places_open(nav: NavGrid, ground: PackedByteArray, places: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Dictionary in places:
		if not near_ground(nav, ground, p.at, PLACE_REACH):
			out.append(_broken("places", p.at, "%s is not on ground a man can walk to" % str(p.what)))
	return out


## Bridges that cross askew to the compass (by more than SQUARE allows).
static func bridges(plan: VillagePlan) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bridge in plan.bridges():
		var along: Vector2 = bridge.along
		if maxf(absf(along.x), absf(along.y)) < SQUARE:
			out.append(_broken("bridges", bridge.at, "the bridge at (%.0f, %.0f) crosses askew: the road should meet the water or the ditch running north, south, east or west" % [bridge.at.x, bridge.at.y]))
	return out


## Buildings, lengths of wall and bridges that stand where the ground is not level (Relief).
static func level(plan: VillagePlan) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var land := plan.relief
	if land.flat:
		return out
	for b in plan.buildings:
		var span := land.span_under(VillagePlan.footprint(b, LEVEL_ROOM))
		if span.y - span.x > LEVEL:
			out.append(_broken("level", b.at, "%s stands on ground that falls %.2f m under it" % [_called(b), span.y - span.x]))
	for length in plan.wall_lengths() + plan.bridges():
		var way := Vector2(cos(float(length.turn)), -sin(float(length.turn))) * float(length.long) / 2.0
		var at: Vector2 = length.at
		var heights := [land.height_at(at - way), land.height_at(at), land.height_at(at + way)]
		if float(heights.max()) - float(heights.min()) > LEVEL:
			out.append(_broken("level", at, "a length of %s at (%.0f, %.0f) stands on ground that falls %.2f m along it" % [str(length.get("of", "bridge")), at.x, at.y, float(heights.max()) - float(heights.min())]))
	return out


## Places that are to be inside a building and are not.
static func indoors(plan: VillagePlan, places: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Dictionary in places:
		if bool(p.get("indoors", false)) and plan.building_over(p.at) == "":
			out.append(_broken("indoors", p.at, "%s is not inside any building" % str(p.what)))
	return out


## Floors in a building raised a step that no walker climbs: wide and flat, and between a hand
## and a table high above the lowest floor of the building. heights: cell -> metres.
static func platforms(nav: NavGrid, heights: Dictionary, b: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if heights.is_empty():
		return out
	var cells := _floor(nav, b)
	var lowest := INF
	for c in cells:
		lowest = minf(lowest, float(heights.get(c, INF)))
	var raised := 0
	var middle := Vector2.ZERO
	var up := 0.0
	for c in cells:
		var h := float(heights.get(c, INF))
		if h - lowest < STEP_LOW or h - lowest > STEP_HIGH or not _flat_about(heights, c, h):
			continue
		raised += 1
		middle += nav.middle_of(c)
		up = maxf(up, h - lowest)
	if raised > 0:
		out.append(_broken("platforms", middle / raised, "a floor in %s is a step of %.2f m that no walker climbs" % [_called(b), up]))
	return out


## Whether the cells about one, PLATFORM_ACROSS square, are all at its height.
static func _flat_about(heights: Dictionary, c: Vector2i, h: float) -> bool:
	var half := PLATFORM_ACROSS / 2
	for y in range(c.y - half, c.y + half + 1):
		for x in range(c.x - half, c.x + half + 1):
			if absf(float(heights.get(Vector2i(x, y), INF)) - h) > FLAT:
				return false
	return true


## The cells of a building's floor: those whose middles are inside its walls (by so much more).
static func _floor(nav: NavGrid, b: Dictionary, deeper := 0.0) -> Array[Vector2i]:
	var inside := VillagePlan.footprint(b, -float(b.get("thick", 0.16)) - deeper)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner in inside:
		low = low.min(corner)
		high = high.max(corner)
	var out: Array[Vector2i] = []
	var from := nav.cell_of(low)
	var to := nav.cell_of(high)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			if nav.inside(Vector2i(x, y)) and Geometry2D.is_point_in_polygon(nav.middle_of(Vector2i(x, y)), inside):
				out.append(Vector2i(x, y))
	return out


static func _called(b: Dictionary) -> String:
	return "the %s at (%.0f, %.0f)" % [str(b.get("id", b.get("piece", "building"))), b.at.x, b.at.y]


static func _broken(rule: String, at: Vector2, text: String) -> Dictionary:
	return {"rule": rule, "at": at, "text": text}
