class_name RaidSnapshot
extends RefCounted
## A raid as the host sends it to a guest (PartyWire "raid", "box", "clock"): the map and the way in,
## the clock, every container with what it holds, the captives, the roads rolled open and the ways
## out held. The guest builds its own RaidState from it, to draw the same world and keep its own
## ledger; the host's stays the one that counts.


## The raid for a guest (PartyWire "raid", without "men" and "fallen": the game adds them).
static func of(raid: RaidState, member_id: int) -> Dictionary:
	var boxes := []
	for c: RaidContainer in raid.containers.values():
		boxes.append(box(c))
	var captives := []
	for c: Dictionary in raid.captives.values():
		captives.append({"key": str(c.key), "id": str(c.id), "name": str(c.name), "x": float(c.pos.x), "z": float(c.pos.y), "by": int(c.freed_by)})
	return {"member": member_id, "map": raid.map_id, "start": raid.start_id, "seed": raid.seed_value, "day": raid.day,
		"duration": raid.duration, "elapsed": raid.elapsed, "road": raid.road_open, "turned": raid.turned.keys(),
		"boxes": boxes, "captives": captives, "held": held(raid), "men": [], "fallen": []}


## A guest's RaidState from what the host sent (a decoded "raid").
static func build(d: Dictionary) -> RaidState:
	var map_id := str(d.map)
	var raid := RaidState.new()
	raid.map_id = map_id
	raid.map = MapDb.get_map(map_id)
	raid.tier = int(raid.map.get("tier", 1))
	raid.day = int(d.day)
	raid.seed_value = int(d.seed)
	raid.start_id = str(d.start)
	raid.duration = maxf(60.0, float(d.duration))
	raid.elapsed = clampf(float(d.elapsed), 0.0, raid.duration)
	raid.weather = Weather.for_day(map_id, raid.day)
	raid.event = Weather.event_for_day(map_id, raid.day)
	raid.road_open = str(d.road)
	for k in d.turned:
		raid.turned[str(k)] = true
	for b in d.boxes:
		take_box(raid, b)
	for c in d.captives:
		raid.captives[str(c.key)] = {"key": str(c.key), "id": str(c.id), "name": str(c.name), "pos": Vector2(float(c.x), float(c.z)), "freed_by": int(c.by)}
	take_held(raid, d.held)
	return raid


## A container as the wire carries it (PartyWire.BOX).
static func box(c: RaidContainer) -> Dictionary:
	var g := PartyWire.gear_out(c.gear)
	return {"id": c.id, "kind": c.kind, "x": c.pos.x, "z": c.pos.y, "lock": c.lock_key, "where": c.where, "place": c.place,
		"label": c.label, "searched": c.searched, "unlocked": c.unlocked, "rifled": c.rifled, "born": c.born,
		"grid": c.grid.to_dict(), "slots": g.slots, "gear": g.kit}


## Puts a container from the wire into the raid, new or over the one there. Returns it.
static func take_box(raid: RaidState, d: Dictionary) -> RaidContainer:
	var c: RaidContainer = raid.containers.get(str(d.id))
	if c == null:
		c = RaidContainer.make(str(d.id), str(d.kind), Vector2(float(d.x), float(d.z)), str(d.lock))
		raid.containers[c.id] = c
	c.label = str(d.label)
	c.where = str(d.where)
	c.place = str(d.place)
	c.searched = bool(d.searched)
	c.unlocked = bool(d.unlocked)
	c.rifled = bool(d.rifled)
	c.born = float(d.born)
	take_contents(c, d.grid, d.slots, d.gear)
	return c


## What a container holds, from the wire (its grid and, for a body, what he wore).
static func take_contents(c: RaidContainer, grid: Dictionary, slots: Array, gear: Array) -> void:
	c.grid = ItemGrid.new(clampi(int(grid.get("w", c.grid.width)), 1, 40), clampi(int(grid.get("h", c.grid.height)), 1, 60))
	c.grid.load_from(grid)
	c.gear = PartyWire.gear_in(slots, gear)
	c.changes += 1


## The ways out a party holds (PartyWire.HELD).
static func held(raid: RaidState) -> Array:
	var out := []
	for e in raid.held_exits:
		out.append({"exit": str(e), "by": str(raid.held_exits[e])})
	return out


static func take_held(raid: RaidState, list: Array) -> void:
	raid.held_exits = {}
	for h in list:
		raid.held_exits[str(h.exit)] = str(h.by)
