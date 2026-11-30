class_name MapDb
extends RefCounted
## The maps. Their layout is static. A map with a "village" is a village laid out off any grid
## (data/villages/<id>.json, read by VillagePlan): VillagePlaces fills in its buildings,
## containers, zones and anchors, and VillageGrid draws the grid its paths and sight are worked
## out on. A map with a "layout" is the browser version's tile map (data/maps/<id>.json, read by
## TileLayout), filled in by LayoutPlaces, with positions given in tiles ("at"). A map's entry
## here adds what neither can say: the ways in and out and their rules, locked places, quest
## items, the traders held captive there (only traders are ever held), and the boss, and what kind
## of place each zone is ("zone_places", for what its containers hold: LootTables.PLACES). What the
## containers hold is rolled fresh for every raid.
## Positions are metres on the ground plane: x east, y south (the 3D world's z).
##
## Exit rules:
##   boss_road   always open, but it runs past the map's boss
##   road        one road (not the one you came in by) is rolled open each raid
##   toll        open if you can pay the cost (taken from your purse at home)
##   key         open if you carry the key
##   dusk        open once dusk has fallen
##   no_heavy    open unless you wear heavy armour
## Raid length depends on the map (decided 2026-11-26).
##
## Also, optionally:
##   church_sides_from  the day the Order of the White Hart and the Sultan's men come (CampaignDirector)
##   church_called      how the news names its church (otherwise "the church at <map>")

const MAPS := {
	"dunmere": {
		"name": "Dunmere", "sub": "the burned village", "tier": 1, "minutes": 18, "built": true, "village": "dunmere",
		"blurb": "The village your company fled into. Bandits strip it house by house; the Host's tithe-takers camp in the east wood.",
		"presence": {"host": 0.55, "bandits": 0.7, "order": 0.0, "mamluks": 0.0},
		"church_sides_from": 5,
		"starts": [
			{"id": "south_ford", "name": "The South Ford"},
			{"id": "charcoal_trail", "name": "The Charcoal Trail"},
			{"id": "mill_road", "name": "The Mill Road"},
		],
		"exits": [
			{"id": "old_road", "name": "The Old Road", "rule": "boss_road"},
			{"id": "south_ford", "name": "The South Ford", "rule": "road"},
			{"id": "charcoal_trail", "name": "The Charcoal Trail", "rule": "road"},
			{"id": "mill_road", "name": "The Mill Road", "rule": "road"},
			{"id": "ferry", "name": "The Ferryman", "rule": "toll", "cost": 30},
			{"id": "undercroft_tunnel", "name": "The Undercroft Tunnel", "rule": "key", "key": "undercroft_key"},
			{"id": "drovers_gate", "name": "The Drovers' Gate", "rule": "dusk"},
			{"id": "mill_race", "name": "The Mill Race", "rule": "no_heavy"},
		],
		"zone_places": {"reeve_hall": "hall", "tithe_barn": "barn", "west_camp": "camp", "east_camp": "camp"},
		"locks": {"strongroom": "reeve_key", "undercroft": "undercroft_key"},
		"extras": {"strongroom_coffer": ["company_colours"], "church_chest": ["gilded_casket"], "undercroft_chest": ["tithe_ledger"], "smithy_toolbox": ["tongs"], "wild_courier": ["route_map"]},
		"captives": [{"id": "osric", "name": "Osric the smith"}],
		"boss": {"id": "black_tom"},
	},
	"abbey": {
		"name": "St Osyth's Abbey", "sub": "the fen", "tier": 2, "minutes": 24, "built": false, "opens_with_cart": 1, "half_size": 70.0,
		"blurb": "A walled abbey in the fen, held by the Order of the White Hart. Medicine in the infirmary, plate in the sacristy.",
		"presence": {"host": 0.3, "bandits": 0.25, "order": 0.75, "mamluks": 0.6},
		"starts": [{"id": "causeway", "name": "The Causeway", "pos": Vector2(0, 62)}, {"id": "west_dyke", "name": "The West Dyke", "pos": Vector2(-62, 0)}],
		"exits": [
			{"id": "alder_carr", "name": "Alder Carr", "pos": Vector2(0, -66), "rule": "boss_road"},
			{"id": "causeway", "name": "The Causeway", "pos": Vector2(0, 66), "rule": "road"},
			{"id": "west_dyke", "name": "The West Dyke", "pos": Vector2(-66, 0), "rule": "road"},
			{"id": "fen_boat", "name": "The Fen Boat", "pos": Vector2(50, 50), "rule": "toll", "cost": 60},
		],
		"buildings": [], "camps": [],
		"containers": [
			{"id": "infirmary_chest", "kind": "medchest", "pos": Vector2(-10, -10)},
			{"id": "sacristy_coffer", "kind": "coffer", "pos": Vector2(10, -20), "lock": "sacristy_key"},
			{"id": "church_altar", "kind": "altar", "pos": Vector2(0, -24)},
			{"id": "armoury", "kind": "armoury", "pos": Vector2(20, 0)},
		],
		"zones": [{"id": "church", "name": "The Abbey Church", "pos": Vector2(0, -22), "radius": 8.0}],
		"church_called": "the Abbey Church",
		"captives": [],
		"boss": {},
		"anchors": {"patrol": [Vector2(0, 0), Vector2(-20, -20), Vector2(20, 20)], "posts": [Vector2(0, -20)], "hub": Vector2(0, 0)},
	},
	"hold": {
		"name": "Aldric's Hold", "sub": "the castle", "tier": 3, "minutes": 30, "built": false, "opens_with_cart": 2, "half_size": 70.0,
		"blurb": "The castle the Host left a captain to hold. Mail and plate on every wall.",
		"presence": {"host": 0.9, "bandits": 0.0, "order": 0.3, "mamluks": 0.0},
		"starts": [{"id": "siege_lines", "name": "The Siege Lines", "pos": Vector2(0, 62)}],
		"exits": [
			{"id": "barbican", "name": "The Barbican", "pos": Vector2(0, -66), "rule": "boss_road"},
			{"id": "siege_lines", "name": "The Siege Lines", "pos": Vector2(0, 66), "rule": "road"},
			{"id": "mill_lane", "name": "The Mill Lane", "pos": Vector2(-66, 10), "rule": "road"},
			{"id": "postern", "name": "The Postern Gate", "pos": Vector2(60, 0), "rule": "key", "key": "postern_key"},
		],
		"buildings": [], "camps": [],
		"containers": [
			{"id": "armoury_1", "kind": "armoury", "pos": Vector2(-10, -10)},
			{"id": "keep_coffer", "kind": "coffer", "pos": Vector2(0, -30)},
		],
		"zones": [{"id": "bailey", "name": "The Outer Bailey", "pos": Vector2(0, 0), "radius": 12.0}],
		"captives": [],
		"boss": {},
		"anchors": {"patrol": [Vector2(0, 0), Vector2(-20, 0), Vector2(20, 0)], "posts": [Vector2(0, -30)], "hub": Vector2(0, 0)},
	},
}

const ORDER := ["dunmere", "abbey", "hold"]


static func has(map_id: String) -> bool:
	return MAPS.has(map_id)


## The maps you can raid (built in 3D), in ORDER.
static func built() -> Array[String]:
	var out: Array[String] = []
	for id in ORDER:
		if MAPS[id].get("built", false):
			out.append(id)
	return out


## The maps you can raid with the cart this far along: built, and opened by a stage the cart has
## (a map's "opens_with_cart"; deeper maps, richer pickings).
static func open_maps(cart_stage: int) -> Array[String]:
	var out: Array[String] = []
	for id in built():
		if cart_stage >= int(MAPS[id].get("opens_with_cart", 0)):
			out.append(id)
	return out


## Why a map cannot be raided yet, said as what to do: the cart's stage that opens it, and that its
## ground is not made yet if it is not. "" if it can be raided.
static func shut_because(map_id: String, cart_stage: int) -> String:
	var m := get_map(map_id)
	var need := int(m.get("opens_with_cart", 0))
	var why := ""
	if cart_stage < need:
		why = "Opens with the cart's %s" % str(Journey.CART_STAGES[need - 1].name).to_lower()
	if not m.get("built", false):
		why = "Not built yet" if why == "" else why + " (not built yet)"
	return why


## The maps a stage of the cart opens (0: the first stage).
static func opened_by_cart(stage: int) -> Array[String]:
	var out: Array[String] = []
	for id in ORDER:
		if int(MAPS[id].get("opens_with_cart", 0)) == stage + 1:
			out.append(id)
	return out


static var _built := {}
static var _layouts := {}
static var _villages := {}


static func get_map(map_id: String) -> Dictionary:
	var entry: Dictionary = MAPS.get(map_id, {})
	if not (entry.has("layout") or entry.has("village")):
		return entry
	if not _built.has(map_id):
		_built[map_id] = VillagePlaces.build(village(map_id), layout(map_id), entry) if entry.has("village") else LayoutPlaces.build(layout(map_id), entry)
	return _built[map_id]


## The village a map is laid out as, or null if it is a tile map or not laid out at all.
static func village(map_id: String) -> VillagePlan:
	var entry: Dictionary = MAPS.get(map_id, {})
	if not entry.has("village"):
		return null
	if not _villages.has(map_id):
		_villages[map_id] = VillagePlan.load_plan(str(entry.village))
	return _villages[map_id]


## The grid the game works paths, sight and sound out on: drawn from the map's village, or the
## browser version's tile map with this map's own tracks cut.
static func layout(map_id: String) -> TileLayout:
	var entry: Dictionary = MAPS.get(map_id, {})
	if entry.has("village"):
		if not _layouts.has(map_id):
			_layouts[map_id] = VillageGrid.build(village(map_id))
		return _layouts[map_id]
	if not entry.has("layout"):
		return null
	if not _layouts.has(map_id):
		var l := TileLayout.load_map(str(entry.layout))
		for track in entry.get("tracks", []):
			l.cut_track(track)
		_layouts[map_id] = l
	return _layouts[map_id]


static func exit_def(map_id: String, exit_id: String) -> Dictionary:
	return _entry(get_map(map_id).get("exits", []), exit_id)


static func start_def(map_id: String, start_id: String) -> Dictionary:
	return _entry(get_map(map_id).get("starts", []), start_id)


static func zone(map_id: String, zone_id: String) -> Dictionary:
	return zone_in(get_map(map_id), zone_id)


## A zone of a map already in hand (a raid's), or {} if it has none of that id.
static func zone_in(map: Dictionary, zone_id: String) -> Dictionary:
	return _entry(map.get("zones", []), zone_id)


static func zone_name(map_id: String, zone_id: String) -> String:
	return str(zone(map_id, zone_id).get("name", zone_id))


## The church the Order of the White Hart and the Sultan's men fight over (the zone "church"), or {}.
static func church_zone(map_id: String) -> Dictionary:
	return zone(map_id, "church")


## A captive's name, from whichever map keeps them.
static func captive_name(captive_id: String) -> String:
	for map_id in ORDER:
		var c := _entry(get_map(map_id).get("captives", []), captive_id)
		if not c.is_empty():
			return str(c.name)
	return captive_id


static func zone_at(map_id: String, pos: Vector2) -> String:
	for z in get_map(map_id).get("zones", []):
		if pos.distance_to(z.pos) <= float(z.radius):
			return z.id
	return ""


static func _entry(list: Array, id: String) -> Dictionary:
	for e: Dictionary in list:
		if str(e.get("id", "")) == id:
			return e
	return {}
