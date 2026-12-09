class_name VillagePlaces
extends RefCounted
## Turns a village (VillagePlan) into the places the rest of the game asks MapDb for, as
## LayoutPlaces does for a tile layout: named buildings, containers with stable ids, zones, the
## ways in and out, captives, the boss and the director's anchors. What the village cannot say
## (exit rules, locks, quest items) comes from the map's own entry in MapDb; where each of those
## is comes from the village's named places.

## What kind of place each kind of building is, for what it holds (LootTables.PLACES).
const BUILDING_PLACES := {"cottage": "house", "smithy": "smithy", "chapel": "church", "hall": "hall", "barn": "barn",
	"mill": "mill", "undercroft": "undercroft", "strongroom": "strongroom", "store": "barn", "stables": "barn",
	"kennels": "house", "boathouse": "mill", "gatehouse": "hall", "keep": "keep", "castle": "castle", "abbey": "abbey",
	"infirmary": "abbey", "hold": "hold", "inn": "inn", "toll": "toll", "lodge": "lodge", "burners": "burners", "hermit": "hermit",
	"sheepfold": "sheepfold", "kiln": "kiln", "farm": "farm"}
const PATROL_STRIDE := 26.0   # a patrol's turning points along a road, about this far apart


static func build(plan: VillagePlan, layout: TileLayout, entry: Dictionary) -> Dictionary:
	var out := entry.duplicate(true)
	out.half_size = layout.half_size()
	out.bounds = plan.bounds
	out.village = plan.id
	out.buildings = _buildings(plan, layout)
	out.zones = plan.zones.duplicate(true)
	out.camps = []
	for z: Dictionary in out.zones:
		if str(z.id).ends_with("_camp"):
			out.camps.append({"id": z.id, "pos": z.pos})
	out.containers = _containers(plan, entry, out.zones)
	for list_name in ["starts", "exits", "captives", "roads_in"]:
		for e: Dictionary in out.get(list_name, []):
			e.pos = layout.nearest_walkable(plan.places[e.id])
	for hold: Dictionary in out.get("holds", []):
		hold.pos = layout.nearest_walkable(plan.places[hold.id])
		hold.gate = layout.nearest_walkable(plan.places[str(hold.id) + "_gate"])
		hold.house = layout.nearest_walkable(plan.places.get(str(hold.id) + "_house", plan.places[hold.id]))
		hold.radius = float(MapDb.zone_in(out, str(hold.id)).get("radius", 15.0))
	if out.has("castle"):
		var castle: Dictionary = out.castle
		castle.gate_pos = layout.nearest_walkable(plan.places[castle.gate])
		castle.ward_pos = layout.nearest_walkable(plan.places[castle.ward])
		castle.posts = (castle.garrison as Array).map(func(id: String) -> Vector2: return layout.nearest_walkable(plan.places[id]))
	if not out.get("boss", {}).is_empty():
		out.boss.pos = layout.nearest_walkable(plan.places["boss"])
	for side: String in out.get("war", {}):
		var base: Dictionary = out.war[side]
		for what: String in ["gate", "post", "way", "man"]:
			base[what + "_pos"] = layout.nearest_walkable(plan.places[base[what]])
	out.anchors = _anchors(plan, layout, out)
	return out


static func _buildings(plan: VillagePlan, layout: TileLayout) -> Array:
	var out := []
	for b in plan.buildings:
		var corners := VillagePlan.footprint(b)
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for c in corners:
			low = low.min(c)
			high = high.max(c)
		var rect := Rect2i(layout.to_tile(low), layout.to_tile(high) - layout.to_tile(low) + Vector2i.ONE)
		out.append({
			"id": b.id, "kind": b.kind, "rect": rect, "walled": true, "pos": b.at, "size": b.size, "turn": b.turn, "piece": b.piece,
			"roof": "thatch" if b.roofed else "rafters", "wall_kind": TileLayout.STONE_WALL if b.stone else TileLayout.TIMBER_WALL,
			"floor_kind": TileLayout.STONE if b.stone else TileLayout.WOOD, "wall_height": float(b.height),
			"doors": VillagePlan.doorsteps(b), "door_tiles": [],
		})
	return out


static func _containers(plan: VillagePlan, entry: Dictionary, zones: Array) -> Array:
	var out := []
	var used := {}
	var locks: Dictionary = entry.get("locks", {})
	var extras: Dictionary = entry.get("extras", {})
	var zone_places: Dictionary = entry.get("zone_places", {})
	var building_places: Dictionary = entry.get("building_places", {})
	for c in plan.containers():
		var at := _place(plan, c, zones, zone_places)
		if building_places.has(at.id):
			at.kind = building_places[at.id]
		var place := str(at.id)
		var id := "%s_%s" % [place, c.kind]
		var n := 2
		while used.has(id):
			id = "%s_%s_%d" % [place, c.kind, n]
			n += 1
		used[id] = true
		var def := {"id": id, "kind": str(c.kind), "pos": c.pos, "where": _where(plan, c, zones), "place": str(at.kind)}
		if locks.has(place):
			def.lock = locks[place]
		if extras.has(id):
			def.extra = extras[id]
		out.append(def)
	return out


## The building or zone a container is in ({"id", "kind"}): its id names the container, its kind
## of place (LootTables.PLACES) says what it holds. Out in the open is "wild".
static func _place(plan: VillagePlan, c: Dictionary, zones: Array, zone_places: Dictionary) -> Dictionary:
	if c.building != "":
		return {"id": c.building, "kind": str(BUILDING_PLACES.get(plan.building(c.building).kind, "wild"))}
	for z: Dictionary in zones:
		if (c.pos as Vector2).distance_to(z.pos) <= float(z.radius):
			return {"id": str(z.id), "kind": str(zone_places.get(z.id, z.id))}
	return {"id": "wild", "kind": "wild"}


## Where a container is, for the log: in a named place ("at the Smithy"), in a cottage, near a
## named place, or "" out in the open.
static func _where(plan: VillagePlan, c: Dictionary, zones: Array) -> String:
	var nearest := {}
	var best := INF
	for z: Dictionary in zones:
		var d := (c.pos as Vector2).distance_to(z.pos) / float(z.radius)
		if d < best:
			best = d
			nearest = z
	if best <= 1.0:
		return "at " + Wording.mid(str(nearest.name))
	if c.building != "" and plan.building(c.building).kind == "cottage":
		return "in a cottage"
	if best <= 2.5:
		return "near " + Wording.mid(str(nearest.name))
	return ""


## Where parties walk and stand: along the roads and through every zone; at the posts the
## village names, the camps and the door of each building that has a name.
static func _anchors(plan: VillagePlan, layout: TileLayout, map: Dictionary) -> Dictionary:
	var patrol: Array[Vector2] = []
	var posts: Array[Vector2] = []
	for road in plan.roads:
		var points: PackedVector2Array = road.points
		for k in points.size() - 1:
			var steps := maxi(1, roundi(points[k].distance_to(points[k + 1]) / PATROL_STRIDE))
			for n in steps + 1:
				var p := points[k].lerp(points[k + 1], float(n) / steps)
				if plan.bounds.grow(-4.0).has_point(p):
					_add_unique(patrol, layout.nearest_walkable(p))
	for z: Dictionary in map.zones:
		if z.get("patrol", true):   # nobody walks his rounds through a hold, the castle or the abbey
			_add_unique(patrol, layout.nearest_walkable(z.pos))
	for p in plan.posts:
		_add_unique(posts, layout.nearest_walkable(p))
	for camp: Dictionary in map.camps:
		_add_unique(posts, layout.nearest_walkable(camp.pos))
	return {"patrol": patrol, "posts": posts, "hub": layout.nearest_walkable(plan.hub), "roads": _roads(plan, layout)}


## Each road as the points a patrol walking it turns at, about PATROL_STRIDE apart, end to end.
static func _roads(plan: VillagePlan, layout: TileLayout) -> Array:
	var out := []
	for road in plan.roads:
		var walk: Array[Vector2] = []
		var points: PackedVector2Array = road.points
		for k in points.size() - 1:
			var steps := maxi(1, roundi(points[k].distance_to(points[k + 1]) / PATROL_STRIDE))
			for n in steps + 1:
				var p := points[k].lerp(points[k + 1], float(n) / steps)
				if plan.bounds.grow(-4.0).has_point(p):
					_add_unique(walk, layout.nearest_walkable(p))
		out.append({"name": str(road.get("name", "")), "points": walk})
	return out


static func _add_unique(list: Array[Vector2], p: Vector2) -> void:
	for q in list:
		if q.distance_to(p) < 4.0:
			return
	list.append(p)
