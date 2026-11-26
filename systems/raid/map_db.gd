class_name MapDb
extends RefCounted
## The maps. Their layout is static, decided here: buildings, containers, exits, zones and the
## director's anchors. What the containers hold is rolled fresh for every raid (RaidSetup).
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

const MAPS := {
	"dunmere": {
		"name": "Dunmere", "sub": "the burned village", "tier": 1, "minutes": 18, "built": true, "half_size": 70.0,
		"blurb": "The village your company fled into. Bandits strip it house by house; the Host's tithe-takers camp in the east wood.",
		"presence": {"host": 0.45, "bandits": 0.7, "order": 0.0, "beasts": 0.25},
		"starts": [
			{"id": "south_ford", "name": "The South Ford", "pos": Vector2(0, 62)},
			{"id": "charcoal_trail", "name": "The Charcoal Trail", "pos": Vector2(-62, 6)},
			{"id": "mill_road", "name": "The Mill Road", "pos": Vector2(62, 6)},
		],
		"exits": [
			{"id": "old_road", "name": "The Old Road", "pos": Vector2(14, -66), "rule": "boss_road"},
			{"id": "south_ford", "name": "The South Ford", "pos": Vector2(0, 66), "rule": "road"},
			{"id": "charcoal_trail", "name": "The Charcoal Trail", "pos": Vector2(-66, 6), "rule": "road"},
			{"id": "mill_road", "name": "The Mill Road", "pos": Vector2(66, 6), "rule": "road"},
			{"id": "ferry", "name": "The Ferryman", "pos": Vector2(56, 52), "rule": "toll", "cost": 30},
			{"id": "undercroft_tunnel", "name": "The Undercroft Tunnel", "pos": Vector2(-58, 44), "rule": "key", "key": "undercroft_key"},
			{"id": "drovers_gate", "name": "The Drovers' Gate", "pos": Vector2(-32, -62), "rule": "dusk"},
			{"id": "mill_race", "name": "The Mill Race", "pos": Vector2(60, 30), "rule": "no_heavy"},
		],
		"buildings": [
			{"id": "reeve_hall", "kind": "hall", "pos": Vector2(0, -38), "size": Vector2(18, 12), "door": "south"},
			{"id": "cottage_1", "kind": "cottage", "pos": Vector2(-20, -14), "size": Vector2(8, 7), "door": "east"},
			{"id": "cottage_2", "kind": "cottage", "pos": Vector2(20, -14), "size": Vector2(8, 7), "door": "west"},
			{"id": "cottage_3", "kind": "cottage", "pos": Vector2(-22, 16), "size": Vector2(7, 6), "door": "east"},
			{"id": "cottage_4", "kind": "cottage", "pos": Vector2(22, 18), "size": Vector2(8, 7), "door": "west"},
			{"id": "cottage_5", "kind": "cottage", "pos": Vector2(-8, 32), "size": Vector2(7, 6), "door": "north"},
			{"id": "cottage_6", "kind": "cottage", "pos": Vector2(12, 34), "size": Vector2(8, 6), "door": "north"},
			{"id": "cottage_7", "kind": "cottage", "pos": Vector2(-40, -4), "size": Vector2(7, 6), "door": "east"},
			{"id": "smithy", "kind": "smithy", "pos": Vector2(-36, 14), "size": Vector2(8, 7), "door": "east"},
			{"id": "tithe_barn", "kind": "barn", "pos": Vector2(-42, 34), "size": Vector2(11, 8), "door": "north"},
			{"id": "undercroft", "kind": "undercroft", "pos": Vector2(-54, 40), "size": Vector2(6, 5), "door": "east"},
			{"id": "church", "kind": "church", "pos": Vector2(38, -20), "size": Vector2(9, 13), "door": "west"},
			{"id": "mill", "kind": "mill", "pos": Vector2(36, 36), "size": Vector2(8, 7), "door": "north"},
		],
		"camps": [
			{"id": "west_camp", "pos": Vector2(-44, -40)},
			{"id": "east_camp", "pos": Vector2(44, -44)},
		],
		"containers": [
			{"id": "hall_chest", "kind": "chest", "pos": Vector2(-6, -40)},
			{"id": "hall_desk", "kind": "desk", "pos": Vector2(-6, -36)},
			{"id": "hall_crate", "kind": "crate", "pos": Vector2(-2, -42)},
			{"id": "hall_barrel", "kind": "barrel", "pos": Vector2(2, -42)},
			{"id": "strongroom_coffer", "kind": "coffer", "pos": Vector2(7, -41), "lock": "reeve_key", "extra": ["company_colours"]},
			{"id": "strongroom_rack", "kind": "rack", "pos": Vector2(7, -36), "lock": "reeve_key"},
			{"id": "c1_sack", "kind": "sack", "pos": Vector2(-21, -15)},
			{"id": "c1_chest", "kind": "chest", "pos": Vector2(-18, -12)},
			{"id": "c2_crate", "kind": "crate", "pos": Vector2(21, -15)},
			{"id": "c2_barrel", "kind": "barrel", "pos": Vector2(18, -12)},
			{"id": "c3_sack", "kind": "sack", "pos": Vector2(-23, 15)},
			{"id": "c3_remains", "kind": "remains", "pos": Vector2(-20, 17)},
			{"id": "c4_crate", "kind": "crate", "pos": Vector2(23, 17)},
			{"id": "c4_sack", "kind": "sack", "pos": Vector2(20, 20)},
			{"id": "c5_chest", "kind": "chest", "pos": Vector2(-9, 33)},
			{"id": "c6_sack", "kind": "sack", "pos": Vector2(13, 35)},
			{"id": "c6_barrel", "kind": "barrel", "pos": Vector2(10, 33)},
			{"id": "c7_crate", "kind": "crate", "pos": Vector2(-41, -5)},
			{"id": "smithy_rack", "kind": "rack", "pos": Vector2(-38, 12)},
			{"id": "smithy_toolbox", "kind": "toolbox", "pos": Vector2(-38, 16), "extra": ["tongs"]},
			{"id": "smithy_crate", "kind": "crate", "pos": Vector2(-34, 16)},
			{"id": "barn_crate_1", "kind": "crate", "pos": Vector2(-46, 33)},
			{"id": "barn_crate_2", "kind": "crate", "pos": Vector2(-38, 36)},
			{"id": "barn_sack", "kind": "sack", "pos": Vector2(-42, 36)},
			{"id": "barn_woodpile", "kind": "woodpile", "pos": Vector2(-35, 30)},
			{"id": "undercroft_barrel", "kind": "barrel", "pos": Vector2(-55, 39), "lock": "undercroft_key"},
			{"id": "undercroft_chest", "kind": "chest", "pos": Vector2(-53, 41), "lock": "undercroft_key", "extra": ["tithe_ledger"]},
			{"id": "church_altar", "kind": "altar", "pos": Vector2(38, -25)},
			{"id": "church_desk", "kind": "desk", "pos": Vector2(40, -16)},
			{"id": "church_chest", "kind": "chest", "pos": Vector2(36, -16)},
			{"id": "churchyard_remains", "kind": "remains", "pos": Vector2(28, -28)},
			{"id": "mill_crate", "kind": "crate", "pos": Vector2(35, 37)},
			{"id": "mill_sack", "kind": "sack", "pos": Vector2(38, 35)},
			{"id": "mill_barrel", "kind": "barrel", "pos": Vector2(34, 34)},
			{"id": "green_crate", "kind": "crate", "pos": Vector2(-4, 2)},
			{"id": "green_barrel", "kind": "barrel", "pos": Vector2(5, 8)},
			{"id": "gallows_remains", "kind": "remains", "pos": Vector2(6, 0)},
			{"id": "west_camp_crate", "kind": "crate", "pos": Vector2(-46, -38)},
			{"id": "west_camp_rack", "kind": "rack", "pos": Vector2(-42, -42)},
			{"id": "east_camp_crate", "kind": "crate", "pos": Vector2(42, -42)},
			{"id": "east_camp_rack", "kind": "rack", "pos": Vector2(46, -46)},
			{"id": "east_camp_courier", "kind": "desk", "pos": Vector2(47, -41), "extra": ["route_map"]},
			{"id": "wood_cache_1", "kind": "cache", "pos": Vector2(-26, -48)},
			{"id": "wood_cache_2", "kind": "cache", "pos": Vector2(50, 12)},
			{"id": "wood_remains_1", "kind": "remains", "pos": Vector2(-54, -18)},
			{"id": "wood_remains_2", "kind": "remains", "pos": Vector2(28, 54)},
			{"id": "herbs_1", "kind": "herbpatch", "pos": Vector2(-30, 50)},
			{"id": "herbs_2", "kind": "herbpatch", "pos": Vector2(30, -36)},
			{"id": "herbs_3", "kind": "herbpatch", "pos": Vector2(-14, -52)},
			{"id": "cartwreck_1", "kind": "cartwreck", "pos": Vector2(4, 50)},
			{"id": "cartwreck_2", "kind": "cartwreck", "pos": Vector2(-50, 8)},
		],
		"zones": [
			{"id": "green", "name": "The Green", "pos": Vector2(0, 4), "radius": 10.0},
			{"id": "reeve_hall", "name": "The Reeve's Hall", "pos": Vector2(0, -38), "radius": 10.0},
			{"id": "smithy", "name": "The Smithy", "pos": Vector2(-36, 14), "radius": 5.0},
			{"id": "church", "name": "The Parish Church", "pos": Vector2(38, -20), "radius": 7.0},
			{"id": "tithe_barn", "name": "The Tithe Barn", "pos": Vector2(-42, 34), "radius": 7.0},
			{"id": "mill", "name": "The Mill", "pos": Vector2(36, 36), "radius": 6.0},
			{"id": "west_camp", "name": "The West Camp", "pos": Vector2(-44, -40), "radius": 7.0},
			{"id": "east_camp", "name": "The East Camp", "pos": Vector2(44, -44), "radius": 7.0},
		],
		"captives": [
			{"id": "osric", "name": "Osric the smith", "pos": Vector2(-35, 13), "named": true},
			{"id": "", "name": "", "pos": Vector2(-40, -37)},
			{"id": "", "name": "", "pos": Vector2(45, -40)},
			{"id": "", "name": "", "pos": Vector2(-5, -35)},
			{"id": "", "name": "", "pos": Vector2(33, -18)},
			{"id": "", "name": "", "pos": Vector2(-40, 30)},
		],
		"boss": {"id": "black_tom", "pos": Vector2(0, -40)},
		"anchors": {
			"patrol": [Vector2(0, 4), Vector2(0, -24), Vector2(-20, -4), Vector2(20, -4), Vector2(-14, 24), Vector2(16, 26), Vector2(-36, 6), Vector2(30, -12), Vector2(-40, 26), Vector2(36, 28), Vector2(-36, -32), Vector2(38, -36), Vector2(0, 44)],
			"posts": [Vector2(0, -30), Vector2(31, -20), Vector2(44, -44), Vector2(-44, -40), Vector2(36, 30), Vector2(-42, 28), Vector2(-31, 14)],
			"hub": Vector2(0, 4),
		},
	},
	"abbey": {
		"name": "St Osyth's Abbey", "sub": "the fen", "tier": 2, "minutes": 24, "built": false, "half_size": 70.0,
		"blurb": "A walled abbey in the fen, held by the Order of the White Hart. Physic in the infirmary, plate in the sacristy.",
		"presence": {"host": 0.3, "bandits": 0.25, "order": 0.75, "beasts": 0.3},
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
		"captives": [{"id": "", "name": "", "pos": Vector2(-12, 8)}],
		"boss": {},
		"anchors": {"patrol": [Vector2(0, 0), Vector2(-20, -20), Vector2(20, 20)], "posts": [Vector2(0, -20)], "hub": Vector2(0, 0)},
	},
	"hold": {
		"name": "Aldric's Hold", "sub": "the castle", "tier": 3, "minutes": 30, "built": false, "half_size": 70.0,
		"blurb": "The castle the Host left a captain to hold. Mail and plate on every wall.",
		"presence": {"host": 0.9, "bandits": 0.0, "order": 0.3, "beasts": 0.1},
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


static func get_map(map_id: String) -> Dictionary:
	return MAPS.get(map_id, {})


static func exit_def(map_id: String, exit_id: String) -> Dictionary:
	for e in get_map(map_id).get("exits", []):
		if e.id == exit_id:
			return e
	return {}


static func start_def(map_id: String, start_id: String) -> Dictionary:
	for s in get_map(map_id).get("starts", []):
		if s.id == start_id:
			return s
	return {}


static func zone_at(map_id: String, pos: Vector2) -> String:
	for z in get_map(map_id).get("zones", []):
		if pos.distance_to(z.pos) <= float(z.radius):
			return z.id
	return ""
