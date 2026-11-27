class_name FactionDb
extends RefCounted
## The factions, the units they field, the party templates they send, and the bosses.
## Every faction is hostile to every other and to the player. Bandit bands are their own: two
## bands that meet will fight.
##   aggression: 0 timid, 1 wary (warns you off, fights if you close in), 2 bold (fights on
##               sight), 3 savage (never breaks). Blood and dusk raise it.
##   wants:      what the faction's looting bands come for (see WANTS)
##   drill:      times its strength when a fight is settled off the map (drilled men win more often)
##   livery:     the colour its men wear
##   shield:     the colour of its shields' faces, if not its livery; shield_mark: their device (ShieldModel)
##   line_spacing: metres between its men in a line (Formation), if not the usual
##   guard_bonus: how much better its men are at raising a guard and turning a blow
## Units map onto the 3D roster in Raider.TYPES (beasts onto Wolf); "built" says whether a body
## exists yet; "beast": it bites rather than carrying a weapon.
##   view:  metres he sees a standing man by day (Senses); skill: how quick he is to swing again

const UNITS := {
	"levy": {"name": "Levy", "pool": "fodder", "strength": 1.0, "view": 30.0, "skill": 0.25, "loot": "pockets_poor", "built": true},
	"thrall": {"name": "Thrall", "pool": "fodder", "strength": 1.4, "view": 31.0, "skill": 0.4, "loot": "pockets_poor", "built": true},
	"marauder": {"name": "Marauder", "pool": "fodder", "strength": 2.0, "view": 33.0, "skill": 0.45, "loot": "pockets", "built": true},
	"raider": {"name": "Raider", "pool": "elite", "strength": 3.5, "view": 36.0, "skill": 0.6, "loot": "pockets", "built": true},
	"halberdier": {"name": "Halberdier", "pool": "elite", "strength": 4.0, "view": 37.0, "skill": 0.6, "loot": "pockets_rich", "built": true},
	"knight": {"name": "Knight", "pool": "elite", "strength": 7.0, "view": 38.0, "skill": 0.7, "loot": "pockets_rich", "built": true},
	"wolf": {"name": "Wolf", "pool": "fodder", "strength": 1.2, "view": 40.0, "skill": 0.5, "loot": "wolf", "built": true, "beast": true},
	"hound": {"name": "War Hound", "pool": "fodder", "strength": 1.3, "view": 40.0, "skill": 0.5, "loot": "", "built": true, "beast": true},
}

const FACTIONS := {
	"host": {"name": "The Duke's Host", "called": "the Duke's Host", "aggression": 2, "drill": 1.35, "livery": "7c2420", "shield_mark": "fess", "answers_alarm": false, "infights": false, "wants": ["silver", "iron"],
		"blurb": "The army that broke your company and burned the village. Small squads, the best armed men in the ruins, holding places and gates. They come looking for their dead.",
		# what it sends follows how far you have made it notice you (HostNotice "notice", mostly the men
		# of it you kill): a levy or two roaming at first; its squads once it is armed against you; its
		# patrols and hounds once it watches for you; its household knights once it hunts you
		"templates": [
			{"id": "levy", "units": ["levy"], "tiers": [1, 3], "weight": 2.0, "notice": "unknown"},
			{"id": "levy_pair", "units": ["levy", "levy"], "tiers": [1, 3], "weight": 3.0, "notice": "unknown"},
			{"id": "squad", "units": ["raider", "marauder"], "tiers": [1, 3], "weight": 3.0, "notice": "armed"},
			{"id": "halberd_pair", "units": ["halberdier", "marauder"], "tiers": [1, 3], "weight": 2.0, "notice": "armed"},
			{"id": "patrol", "units": ["raider", "raider", "marauder"], "tiers": [1, 3], "weight": 1.5, "notice": "watched"},
			{"id": "kennel", "units": ["raider", "hound", "hound"], "tiers": [1, 3], "weight": 1.0, "notice": "watched"},
			{"id": "household", "units": ["knight", "halberdier"], "tiers": [1, 3], "weight": 1.0, "notice": "hunted"},
		]},
	"bandits": {"name": "Hill Bandits", "called": "the Hill Bandits", "aggression": 1, "answers_alarm": false, "infights": true, "wants": ["food", "iron", "silver", "physic"],
		"blurb": "Here for the same reason you are. They pick the village clean and fight anyone over it.",
		"templates": [
			{"id": "pickers", "units": ["thrall", "levy"], "tiers": [1, 3], "weight": 3.0},
			{"id": "band", "units": ["marauder", "thrall", "thrall"], "tiers": [1, 3], "weight": 2.0},
			{"id": "cutthroats", "units": ["marauder", "marauder"], "tiers": [1, 3], "weight": 1.5},
			{"id": "bravos", "units": ["raider", "thrall"], "tiers": [1, 3], "weight": 1.0},
		]},
	"order": {"name": "Order of the White Hart", "called": "the Order of the White Hart", "aggression": 1, "answers_alarm": false, "drill": 1.2, "livery": "d6dbe0", "shield": "e4e7ea", "shield_mark": "cross", "line_spacing": 1.15, "guard_bonus": 0.2, "infights": false, "wants": ["silver"],
		"blurb": "Knights who came to claim the March for their abbey. They hold the churches and do not wander; they warn you off, hold a line and never run. Fall to them and they ransom you.",
		"templates": [
			{"id": "lance", "units": ["knight", "halberdier"], "tiers": [1, 3], "weight": 1.0},
			{"id": "brothers", "units": ["halberdier", "raider", "marauder"], "tiers": [1, 3], "weight": 2.0},
		]},
	"mamluks": {"name": "The Sultan's Mamluks", "called": "the Sultan's men", "aggression": 1, "answers_alarm": false, "drill": 1.3, "livery": "c9a227", "infights": false, "wants": ["silver"],
		"blurb": "Soldiers bought as boys and raised as the Sultan's guard. They have chased the Order of the White Hart across half the world for a relic it carried off, and they will not stop at its church door. Light men who strike and fall back, with a few heavy ones to break a line.",
		"templates": [
			{"id": "harriers", "units": ["raider", "thrall", "thrall"], "tiers": [1, 3], "weight": 2.0},
			{"id": "skirmishers", "units": ["raider", "raider", "thrall"], "tiers": [1, 3], "weight": 1.5},
			{"id": "emirs_guard", "units": ["marauder", "raider", "raider", "thrall"], "tiers": [1, 3], "weight": 1.0},
			{"id": "spears", "units": ["halberdier", "raider", "thrall"], "tiers": [2, 3], "weight": 1.0},
		]},
	"beasts": {"name": "Wolves", "called": "the wolves", "aggression": 2, "answers_alarm": false, "infights": false, "wants": [],
		"blurb": "They follow every war. They circle closer as the light goes.",
		"templates": [{"id": "pack", "units": ["wolf", "wolf", "wolf"], "tiers": [1, 3], "weight": 1.0}]},
}

const ORDER := ["host", "bandits", "order", "mamluks", "beasts"]
## The two sides that fight over the churches (the Order holds them, the Sultan's men come for its relic).
const CHURCH_SIDES := ["order", "mamluks"]

## What a looting band takes, by what it came for, and the kinds of place it goes through for it,
## first where it is surest to be (LootTables.PLACES: where the village kept such things).
const WANTS := {
	"food": {"label": "food", "seeking": "food", "categories": ["food"], "places": ["house", "undercroft", "mill", "barn", "hall", "camp", "green"]},
	"iron": {"label": "iron", "seeking": "arms and iron", "categories": ["weapon", "shield", "head", "body", "legs", "mat", "tool"], "places": ["smithy", "camp", "strongroom"]},
	"silver": {"label": "silver", "seeking": "anything worth silver", "categories": ["valuable"], "places": ["church", "strongroom", "hall"]},
	"physic": {"label": "physic", "seeking": "medicine", "categories": ["med"], "places": ["camp", "church", "house"]},
}

const BOSSES := {
	"black_tom": {"name": "Black Tom", "faction": "bandits", "unit": "raider", "guard": ["marauder", "thrall"],
		"loot": "pockets_rich", "extra": ["reeve_key", "tom_seal"], "hp_mult": 1.5},
}

## Named arrivals that may come in partway through a raid. (The bandits' named men are the gangs'
## bosses and lieutenants: Gangs.)
const NOTABLES := [
	{"id": "greymane", "name": "Old Greymane", "faction": "beasts", "unit": "wolf", "with": ["wolf", "wolf"], "hp_mult": 3.0,
		"say": "A howl deeper than the rest. Old Greymane is down from the hill."},
]


static func unit_name(unit_id: String) -> String:
	return UNITS.get(unit_id, {}).get("name", unit_id)


static func faction_name(faction_id: String) -> String:
	return FACTIONS.get(faction_id, {}).get("name", faction_id)


## The faction as named in the middle of a sentence: "the Hill Bandits".
static func called(faction_id: String) -> String:
	return str(FACTIONS.get(faction_id, {}).get("called", Wording.mid(faction_name(faction_id))))


## What a party that came for this is looking for, in words: "medicine", "arms and iron".
static func seeking(want: String) -> String:
	return str(WANTS.get(want, {}).get("seeking", want))


static func boss_name(boss_id: String) -> String:
	return BOSSES.get(boss_id, {}).get("name", boss_id)


static func is_beast(unit_id: String) -> bool:
	return UNITS.get(unit_id, {}).get("beast", false)


static func is_elite(unit_id: String) -> bool:
	return UNITS.get(unit_id, {}).get("pool", "") == "elite"


static func strength_of(units: Array) -> float:
	var s := 0.0
	for u in units:
		s += float(UNITS.get(u, {}).get("strength", 1.0))
	return s


## band ids matter only for factions that fight among themselves.
## How much harder its men fight than their numbers say, in fights settled off the map.
static func drill(faction_id: String) -> float:
	return float(FACTIONS.get(faction_id, {}).get("drill", 1.0))


## The face of a side's shields: its own colour (the Order's white), or the man's shirt.
static func shield_paint(faction_id: String, shirt: Color) -> Color:
	var side: Dictionary = FACTIONS.get(faction_id, {})
	return Color(str(side.shield)) if side.has("shield") else shirt


static func shield_mark(faction_id: String) -> String:
	return str(FACTIONS.get(faction_id, {}).get("shield_mark", ""))


## Metres between a side's men in a line: its own (the Order's shoulder to shoulder), or usual.
static func line_spacing(faction_id: String, usual: float) -> float:
	return float(FACTIONS.get(faction_id, {}).get("line_spacing", usual))


static func are_hostile(faction_a: String, faction_b: String, band_a := -1, band_b := -1) -> bool:
	if faction_a != faction_b:
		return true
	return FACTIONS.get(faction_a, {}).get("infights", false) and band_a != band_b


static func item_wanted(want: String, item: Item) -> bool:
	return item.category() in WANTS.get(want, {}).get("categories", [])


## The kinds of place a party that came for this goes through, first where it is surest to be.
static func places_for(want: String) -> Array:
	return WANTS.get(want, {}).get("places", [])
