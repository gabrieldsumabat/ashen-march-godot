class_name MapDb
extends RefCounted
## The map: Dunmere and the land round it, the one ground every raid is played on (the user,
## 2026-12-06; docs/world-redesign.md). Its layout is a village laid out off any grid
## (data/villages/<id>.json, read by VillagePlan): VillagePlaces fills in its buildings,
## containers, zones and anchors, and VillageGrid draws the grid its paths and sight are worked
## out on. Its entry here adds what the village cannot say: the way in and out, locked places,
## quest items, the traders held captive there (only traders are ever held), the boss, the bandits'
## holds, the Duke's castle, and what kind of place each zone is ("zone_places", for what its
## containers hold: LootTables.PLACES; "building_places" for a building that is not the kind of
## place its kind says). What the containers hold is rolled fresh for every raid.
## Positions are metres on the ground plane: x east, y south (the 3D world's z).
##
## Exit rules:
##   cellar      always open: the alehouse cellar you came up from, the only way out. Nobody holds
##               it, nobody comes or goes by it, and nobody follows you down
##   key, toll, dusk, no_heavy, road, boss_road   the old ways out (RaidState keeps their rules; no map uses them now)
##
## Also:
##   roads_in    where the roads leave the map: the Order and the Sultan's men, and a guest's
##               reinforcements, come in by them ("church_road": the one the church's sides use)
##   holds       the bandits' holds, each {"id": its zone and its leader's place, "name", "income":
##               silver every RaidGangs.INCOME_EVERY of a raid}; parties set out from and come home
##               to "<id>_gate"
##   castle      the Duke's: "gate" where his patrols come out, "ward" where they form up, "garrison"
##               the posts his men at home keep, "zone" its ground
##   war         the holy war's two bases (RaidWar), by side: "zone" its ground, "gate" where its
##               gate's guard stands, "post" its commander's place, "way" where its parties set out
##               from and come home to, "man" where the man who deals with you stands
##   church_zone        the abbey church (the zone bandits and patrols keep out of)
##   church_sides_from  the day they come (CampaignDirector)
##   church_called      how the news names it

const MAPS := {
	"dunmere": {
		"name": "Dunmere", "sub": "the burned village and the land round it", "tier": 1, "minutes": 30, "built": true, "village": "dunmere",
		"blurb": "The village your company fled into, and everything within half a mile of its green: the Duke's castle on the hill, the abbey, four bandit holds. You come up from the alehouse cellar and go back down it.",
		"presence": {"host": 0.55, "bandits": 0.7, "order": 0.0, "mamluks": 0.0},
		"church_sides_from": 5,
		"church_zone": "abbey_church",
		"church_called": "St Osyth's Abbey",
		"church_road": "heath_road",
		"war": {
			"order": {"zone": "abbey", "gate": "abbey_court", "post": "preceptor", "way": "abbey_gate", "man": "quartermaster"},
			"mamluks": {"zone": "sultan_lines", "gate": "sultan_gate", "post": "emir", "way": "sultan_way", "man": "dragoman"},
		},
		"starts": [{"id": "cellar", "name": "The Alehouse Cellar"}],
		"exits": [{"id": "cellar", "name": "The Alehouse Cellar", "rule": "cellar"}],
		"roads_in": [
			{"id": "heath_road", "name": "The Heath Road"},
			{"id": "west_road", "name": "The West Road"},
			{"id": "north_road", "name": "The Old Road North"},
			{"id": "south_road", "name": "The South Road"},
		],
		"holds": [
			{"id": "rock_woods", "name": "Rock Woods", "income": 400},
			{"id": "forest_camp", "name": "the Forest Camp", "income": 300},
			{"id": "outpost", "name": "the Fortified Outpost", "income": 500},
			{"id": "refugee_camp", "name": "the Refugee Camp", "income": 200},
			{"id": "abbey", "name": "St Osyth's Abbey", "income": 600, "after_war": true},   # once the holy war's two sides have left it (Gangs.open_hold): richer than the four
		],
		"castle": {"zone": "castle", "gate": "castle_gate", "ward": "castle_ward", "garrison": ["garrison_gate", "garrison_inner", "garrison_keep"]},
		"host_holds": ["mayor", "west_bar", "church", "tithe_barn", "smithy", "mill", "inn"],   # the places worth most, which the Duke's guards keep, the first first
		"zone_places": {"reeve_hall": "hall", "tithe_barn": "barn", "castle": "castle", "abbey": "abbey", "abbey_church": "church",
			"rock_woods": "hold", "forest_camp": "hold", "outpost": "hold", "refugee_camp": "hold", "mayor": "hall", "inn": "inn",
			"west_bar": "toll", "lodge": "lodge", "burners": "burners", "hermit": "hermit", "sheepfold": "sheepfold", "lime_kiln": "kiln",
			"windmill": "mill", "farm": "farm", "wagons": "wagons", "alehouse": "house", "church": "church", "smithy": "smithy", "mill": "mill",
			"sultan_lines": "warcamp"},
		"building_places": {"boathouse": "hold"},   # the old boathouse is the Refugee Camp's store now
		"locks": {"strongroom": "reeve_key", "undercroft": "undercroft_key", "sacristy": "sacristy_key"},
		"extras": {"strongroom_coffer": ["company_colours"], "undercroft_chest": ["tithe_ledger"],
			"smithy_toolbox": ["tongs"], "wild_courier": ["route_map"], "rock_shed_crate": ["cart_axle"], "outpost_hall_crate": ["cart_wheels"],
			"abbey_barn_crate": ["cart_frame"], "castle_smithy_toolbox": ["cart_fittings"]},
		"captives": [{"id": "osric", "name": "Osric the smith"}],
		"boss": {"id": "black_tom"},
	},
}

const ORDER := ["dunmere"]

static var _built := {}
static var _layouts := {}
static var _villages := {}


## The maps you can raid (built in 3D), in ORDER.
static func built() -> Array[String]:
	var out: Array[String] = []
	for id in ORDER:
		if MAPS[id].get("built", false):
			out.append(id)
	return out


static func get_map(map_id: String) -> Dictionary:
	var entry: Dictionary = MAPS.get(map_id, {})
	if not entry.has("village"):
		return entry
	if not _built.has(map_id):
		_built[map_id] = VillagePlaces.build(village(map_id), layout(map_id), entry)
	return _built[map_id]


## The village a map is laid out as, or null if it is not laid out yet.
static func village(map_id: String) -> VillagePlan:
	var entry: Dictionary = MAPS.get(map_id, {})
	if not entry.has("village"):
		return null
	if not _villages.has(map_id):
		_villages[map_id] = VillagePlan.load_plan(str(entry.village))
	return _villages[map_id]


## The grid the game works paths, sight and sound out on, drawn from the map's village; null if
## the map is not laid out yet.
static func layout(map_id: String) -> TileLayout:
	if village(map_id) == null:
		return null
	if not _layouts.has(map_id):
		_layouts[map_id] = VillageGrid.build(village(map_id))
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


## The church the Order of the White Hart and the Sultan's men fight over (the map's "church_zone",
## or the zone "church"), or {}.
static func church_zone(map_id: String) -> Dictionary:
	return church_zone_in(get_map(map_id))


## The same of a map already in hand (a raid's).
static func church_zone_in(map: Dictionary) -> Dictionary:
	return zone_in(map, str(map.get("church_zone", "church")))


## A bandits' hold of a map in hand ({"id", "name", "income", "pos", "gate", "radius"}), or {}.
static func hold_in(map: Dictionary, hold_id: String) -> Dictionary:
	return _entry(map.get("holds", []), hold_id)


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
