class_name LayoutPlaces
extends RefCounted
## Turns a tile layout into the places the rest of the game asks MapDb for: named buildings,
## containers with stable ids, zones, ways in and out, captives, the boss and the director's
## anchors. What the layout cannot say (exit rules, locks, quest items) comes from the map's
## own entry in MapDb, which names positions in tiles ("at") rather than metres.

const BUILDING_NAMES := {"hall": "hall", "chapel": "church", "barn": "barn", "smithy": "smithy",
	"undercroft": "undercroft", "mill": "mill", "cottage": "c"}
## What kind of place each building is, for what it holds (LootTables.PLACES).
const BUILDING_PLACES := {"cottage": "house", "smithy": "smithy", "chapel": "church", "hall": "hall", "barn": "barn",
	"mill": "mill", "undercroft": "undercroft", "camp": "camp"}


static func build(layout: TileLayout, entry: Dictionary) -> Dictionary:
	var out := entry.duplicate(true)
	out.half_size = layout.half_size()
	out.buildings = _buildings(layout)
	out.camps = []
	for b in out.buildings:
		if b.kind == "camp":
			out.camps.append({"id": b.id, "pos": b.pos})
	out.zones = _zones(layout, entry.get("zone_ids", {}))
	out.containers = _containers(layout, entry, out.buildings, out.zones)
	for list_name in ["starts", "exits", "captives", "dens"]:
		for e in out.get(list_name, []):
			e.pos = _at(layout, e.at)
	if out.get("boss", {}).has("at"):
		out.boss.pos = _at(layout, out.boss.at)
	out.anchors = _anchors(layout, out.buildings, out.zones)
	return out


static func _at(layout: TileLayout, tile: Vector2i) -> Vector2:
	return layout.nearest_walkable(layout.tile_centre(tile))


static func _buildings(layout: TileLayout) -> Array:
	var out := []
	var counts := {}
	for b in layout.buildings():
		var kind := str(b.kind)
		var id := ""
		if kind == "camp":
			id = "west_camp" if float(b.x) + float(b.w) * 0.5 < layout.width * 0.5 else "east_camp"
		elif kind == "cottage":
			counts[kind] = int(counts.get(kind, 0)) + 1
			id = "c%d" % counts[kind]
		else:
			id = str(BUILDING_NAMES.get(kind, kind))
		var rect := Rect2i(int(b.x), int(b.y), int(b.w), int(b.h))
		var doors := []
		var door_tiles := []
		for d in b.get("doors", []):
			doors.append(layout.to_world(Vector2(float(d.x) + 0.5, float(d.y) + 0.5)))
			if d.get("tx") != null:
				door_tiles.append(Vector2i(int(d.tx), int(d.ty)))
		out.append({
			"id": id, "kind": kind, "rect": rect, "walled": b.get("wall") != null,
			"pos": layout.to_world(Vector2(rect.position) + Vector2(rect.size) * 0.5),
			"size": Vector2(rect.size) * TileLayout.TILE,
			"roof": b.get("roof"), "wall_kind": b.get("wall"), "floor_kind": b.get("floor"), "wall_height": float(b.get("wallH", 0.0)),
			"doors": doors, "door_tiles": door_tiles,
		})
	return out


static func _zones(layout: TileLayout, ids: Dictionary) -> Array:
	var out := []
	for z in layout.data.get("zones", []):
		out.append({"id": str(ids.get(z.id, z.id)), "name": str(z.name),
			"pos": layout.to_world(Vector2(float(z.x), float(z.y))), "radius": float(z.r) * TileLayout.TILE})
	return out


static func _containers(layout: TileLayout, entry: Dictionary, buildings: Array, zones: Array) -> Array:
	var out := []
	var used := {}
	var rooms: Array = entry.get("rooms", [])
	var locks: Dictionary = entry.get("locks", {})
	var extras: Dictionary = entry.get("extras", {})
	var zone_places: Dictionary = entry.get("zone_places", {})
	for c in layout.data.get("containers", []):
		var tile_units := Vector2(float(c.x), float(c.y))
		var tile := Vector2i(floori(tile_units.x), floori(tile_units.y))
		var pos := layout.to_world(tile_units)
		var at := _place(tile, pos, rooms, buildings, zones, zone_places)
		var place := str(at.id)
		var id := "%s_%s" % [place, c.kind]
		var n := 2
		while used.has(id):
			id = "%s_%s_%d" % [place, c.kind, n]
			n += 1
		used[id] = true
		var def := {"id": id, "kind": str(c.kind), "pos": pos, "where": _where(tile, pos, buildings, zones), "place": str(at.kind)}
		if locks.has(place):
			def.lock = locks[place]
		if extras.has(id):
			def.extra = extras[id]
		out.append(def)
	return out


## Where a container is, for the log: in a named place ("at the Smithy"), in a cottage, near a
## named place, or "" out in the open.
static func _where(tile: Vector2i, pos: Vector2, buildings: Array, zones: Array) -> String:
	var nearest := {}
	var best := INF
	for z in zones:
		var d := pos.distance_to(z.pos) / float(z.radius)
		if d < best:
			best = d
			nearest = z
	if best <= 1.0:
		return "at " + Wording.mid(str(nearest.name))
	for b in buildings:
		if (b.rect as Rect2i).has_point(tile) and str(b.kind) == "cottage":
			return "in a cottage"
	if best <= 2.5:
		return "near " + Wording.mid(str(nearest.name))
	return ""


## The room, building or zone a container stands in ({"id", "kind"}): its id names the container,
## its kind of place (LootTables.PLACES) says what it holds. A zone is the kind its map entry
## gives it in "zone_places", else its own id; out in the open is "wild".
static func _place(tile: Vector2i, pos: Vector2, rooms: Array, buildings: Array, zones: Array, zone_places: Dictionary) -> Dictionary:
	for r in rooms:
		if (r.rect as Rect2i).has_point(tile):
			return {"id": str(r.id), "kind": str(r.get("place", r.id))}
	for b in buildings:
		if (b.rect as Rect2i).has_point(tile):
			return {"id": str(b.id), "kind": str(BUILDING_PLACES.get(b.kind, "wild"))}
	for z in zones:
		if pos.distance_to(z.pos) <= float(z.radius):
			return {"id": str(z.id), "kind": str(zone_places.get(z.id, z.id))}
	return {"id": "wild", "kind": "wild"}


## Where parties walk and stand: the browser version's patrol routes and posts, every zone, the
## doors of buildings and the camps. The hub is where the roads meet.
static func _anchors(layout: TileLayout, buildings: Array, zones: Array) -> Dictionary:
	var patrol: Array[Vector2] = []
	var posts: Array[Vector2] = []
	for s in layout.data.get("spawns", []):
		if s.get("patrol") != null:
			for p in s.patrol:
				_add_unique(patrol, layout.nearest_walkable(layout.to_world(Vector2(float(p[0]), float(p[1])))))
		if s.get("post", false):
			_add_unique(posts, layout.nearest_walkable(layout.to_world(Vector2(float(s.x), float(s.y)))))
	for z in zones:
		_add_unique(patrol, z.pos)
	for b in buildings:
		if b.kind == "camp":
			_add_unique(posts, b.pos)
		elif b.walled and not (b.doors as Array).is_empty():
			_add_unique(posts, b.doors[0])
	var hub: Array = layout.data.get("hub", [layout.width / 2, layout.height / 2])
	return {"patrol": patrol, "posts": posts, "hub": layout.tile_centre(Vector2i(int(hub[0]), int(hub[1])))}


static func _add_unique(list: Array[Vector2], p: Vector2) -> void:
	for q in list:
		if q.distance_to(p) < 4.0:
			return
	list.append(p)
