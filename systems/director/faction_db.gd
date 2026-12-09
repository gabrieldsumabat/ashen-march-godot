class_name FactionDb
extends RefCounted
## The factions, the units they field, the party templates they send, and the bosses.
## Every faction is hostile to every other and to the player. Bandit bands are their own: two
## bands that meet will fight.
##   aggression: an Aggression level, raised by blood and dusk
##   wants:      what the faction's looting bands come for (see WANTS)
##   drill:      times its strength when a fight is settled off the map (drilled men win more often)
##   livery:     the colour its men wear
##   shield:     the colour of its shields' faces, if not its livery; shield_mark: their device (ShieldModel)
##   line_spacing: metres between its men in a line (Formation), if not the usual
##   guard_bonus: how much better its men are at raising a guard and turning a blow
## Units map onto the 3D roster in RaiderRoster.TYPES; "built" says whether a body exists yet.
##   view:  metres he sees a standing man by day (Senses); skill: how quick he is to swing again
##   side:  the one faction that fields him, if he is that side's own (the bandits', the Order's, the Sultan's men's)
##   carry: cells of loot he carries off (his pockets, and the sack or satchel his kind brings; the
##          bandits' doubled with your own bags, 2026-12-06, and again but for the thrall, who has
##          a third more, 2026-12-07: "the pouch size for the bandits should be increased ... to
##          allow them to meaningfully carry looted items and fight over a long period")
##   leads: he is a leader by what he is (a bandit lieutenant or boss, a knight, a royal mamluk): his own kit and rank
##   fights:   whom he goes at in a fight between parties (FoeChoice intent): team (a foe a fellow is
##             on), pair (a foe one of his fellows is on,
##             or one drawn off from his own), duel (the strongest of them, from the start)
##   role:     his part whatever his party's tactic (CombatRole): second, press
##   centre:   he stands in the middle of his party's line, and his men keep near him (Raider.anchor)
##   parry:    added to his parry odds (and he parries whatever his rank); parry_time: seconds added to
##             his parry window; guard: added to how often his guard comes up
##   patience: times the pause before his next blow (more: a defensive man; less: an aggressive one)
##   dodges:   after a light blow that was not parried he springs back, and he meets blows by
##             springing back or parrying, not by blocking
const UNITS := {
	"levy": {"name": "Levy", "pool": "fodder", "strength": 1.0, "view": 30.0, "skill": 0.25, "loot": "pockets_poor", "built": true},
	"thrall": {"name": "Thrall", "pool": "fodder", "strength": 1.4, "view": 31.0, "skill": 0.4, "loot": "pockets_poor", "built": true},
	"marauder": {"name": "Marauder", "pool": "fodder", "strength": 2.0, "view": 33.0, "skill": 0.45, "loot": "pockets", "built": true},
	"raider": {"name": "Raider", "pool": "elite", "strength": 3.5, "view": 36.0, "skill": 0.6, "loot": "pockets", "built": true},
	"halberdier": {"name": "Halberdier", "pool": "elite", "strength": 4.0, "view": 37.0, "skill": 0.6, "loot": "pockets_rich", "built": true},
	"knight": {"name": "Knight", "pool": "elite", "strength": 7.0, "view": 38.0, "skill": 0.7, "loot": "pockets_rich", "built": true},
	# the bandits' own men (2026-12-02), from the poorest to the boss
	"bandit_levy": {"name": "Levy", "side": "bandits", "pool": "fodder", "strength": 1.0, "view": 30.0, "skill": 0.25, "loot": "pockets_poor", "built": true, "carry": 16},
	"bandit_thrall": {"name": "Thrall", "side": "bandits", "pool": "fodder", "strength": 1.2, "view": 32.0, "skill": 0.3, "loot": "pockets_poor", "built": true, "carry": 32},
	"bandit_marauder": {"name": "Marauder", "side": "bandits", "pool": "fodder", "strength": 1.6, "view": 32.0, "skill": 0.35, "loot": "pockets", "built": true, "carry": 24},
	"bandit_raider": {"name": "Raider", "side": "bandits", "pool": "elite", "strength": 2.6, "view": 35.0, "skill": 0.45, "loot": "pockets", "built": true, "carry": 24},
	"bandit_lieutenant": {"name": "Lieutenant", "side": "bandits", "pool": "elite", "strength": 4.0, "view": 37.0, "skill": 0.55, "loot": "pockets_rich", "built": true, "carry": 16, "leads": true, "role": "second"},
	"bandit_boss": {"name": "Boss", "side": "bandits", "pool": "elite", "strength": 6.0, "view": 38.0, "skill": 0.7, "loot": "pockets_rich", "built": true, "carry": 16, "leads": true, "centre": true},
	# the Order of the White Hart's own men (2026-12-02): a knight in the middle, a man-at-arms either
	# side of him on the guard, a halberdier striking over them
	"order_man_at_arms": {"name": "Man-at-Arms", "side": "order", "pool": "elite", "strength": 3.5, "view": 36.0, "skill": 0.6, "loot": "pockets", "built": true, "carry": 6,
		"parry": 0.35, "guard": 0.15},
	"order_halberdier": {"name": "Halberdier", "side": "order", "pool": "elite", "strength": 4.0, "view": 37.0, "skill": 0.55, "loot": "pockets", "built": true, "carry": 6,
		"fights": "team", "role": "second", "patience": 0.8},
	"order_knight": {"name": "Knight", "side": "order", "pool": "elite", "strength": 7.0, "view": 38.0, "skill": 0.7, "loot": "pockets_rich", "built": true, "carry": 6,
		"leads": true, "centre": true, "patience": 0.7},
	# the Duke's Host's own men (2026-12-03): its levies and footmen from the bandits' pools, its
	# men-at-arms and knights from the Order's; each kind's kit is fixed (UnitKits), so a party of them
	# is what it says it is
	"host_levy": {"name": "Levy", "side": "host", "pool": "fodder", "strength": 1.0, "view": 30.0, "skill": 0.25, "loot": "pockets_poor", "built": true},
	"host_footman": {"name": "Footman", "side": "host", "pool": "fodder", "strength": 1.8, "view": 33.0, "skill": 0.4, "loot": "pockets", "built": true},
	"host_sergeant": {"name": "Sergeant", "side": "host", "pool": "elite", "strength": 3.0, "view": 35.0, "skill": 0.55, "loot": "pockets", "built": true, "leads": true},
	"host_man_at_arms": {"name": "Man-at-Arms", "side": "host", "pool": "elite", "strength": 3.5, "view": 36.0, "skill": 0.6, "loot": "pockets", "built": true,
		"parry": 0.35, "guard": 0.15},
	"host_halberdier": {"name": "Halberdier", "side": "host", "pool": "elite", "strength": 4.0, "view": 37.0, "skill": 0.55, "loot": "pockets", "built": true,
		"fights": "team", "role": "second", "patience": 0.8},
	"host_captain": {"name": "Captain", "side": "host", "pool": "elite", "strength": 6.0, "view": 38.0, "skill": 0.7, "loot": "pockets_rich", "built": true,
		"leads": true, "centre": true},
	"host_knight": {"name": "Knight", "side": "host", "pool": "elite", "strength": 7.0, "view": 38.0, "skill": 0.7, "loot": "pockets_rich", "built": true,
		"leads": true, "centre": true, "patience": 0.7},
	# the Sultan's men's own (2026-12-02): the halqa strike and spring back, the royal mamluk goes
	# straight at the best of the foe and duels him
	"halqa": {"name": "Halqa", "side": "mamluks", "pool": "fodder", "strength": 3.0, "view": 36.0, "skill": 0.55, "loot": "pockets", "built": true, "carry": 6,
		"fights": "pair", "parry": 0.25, "parry_time": 0.08, "dodges": true, "breath": 1.15},
	"royal_mamluk": {"name": "Royal Mamluk", "side": "mamluks", "pool": "elite", "strength": 6.5, "view": 38.0, "skill": 0.7, "loot": "pockets_rich", "built": true, "carry": 6,
		"leads": true, "fights": "duel", "role": "press", "patience": 0.8},
}
const CARRY_CELLS := 4             # what a man carries off in his pockets, if his kind does not say

const HOST := "host"
const BANDITS := "bandits"
const THE_ORDER := "order"
const MAMLUKS := "mamluks"

const FACTIONS := {
	"host": {"name": "The Duke's Host", "called": "the Duke's Host", "aggression": Aggression.BOLD, "drill": 1.35, "livery": "7c2420", "shield_mark": "fess", "infights": false, "wants": ["silver", "iron"],
		"blurb": "The army that broke your company and burned the village. Small squads, the best armed men in the ruins, holding places and gates. They come looking for their dead.",
		# what the Duke sends into a raid and what each party costs him (RaidHost, HostBudget; the user,
		# 2026-12-03); "extra": men each as likely as not to come too. Its leader first.
		"templates": [
			{"id": "patrol", "level": 1, "units": ["host_levy", "host_levy"], "extra": ["host_levy"], "cost": 2, "tiers": [1, 3], "weight": 1.0},
			{"id": "guarding", "level": 2, "units": ["host_footman", "host_levy"], "extra": ["host_levy"], "cost": 3, "tiers": [1, 3], "weight": 1.0},
			{"id": "hunting", "level": 2, "units": ["host_footman", "host_levy", "host_levy"], "cost": 3, "tiers": [1, 3], "weight": 1.0},
			{"id": "combat", "level": 3, "units": ["host_sergeant", "host_footman", "host_levy", "host_levy"], "cost": 5, "tiers": [1, 3], "weight": 1.0},
			{"id": "linemen", "level": 4, "units": ["host_man_at_arms", "host_man_at_arms", "host_man_at_arms"], "cost": 7, "tiers": [1, 3], "weight": 1.0},
			{"id": "captain_squad", "level": 5, "units": ["host_captain", "host_man_at_arms", "host_man_at_arms", "host_halberdier"], "cost": 12, "tiers": [1, 3], "weight": 1.0},
			{"id": "lance", "level": 6, "units": ["host_knight", "host_captain", "host_man_at_arms", "host_man_at_arms", "host_halberdier"], "cost": 20, "tiers": [1, 3], "weight": 1.0},
		]},
	"bandits": {"name": "Hill Bandits", "called": "the Hill Bandits", "aggression": Aggression.WARY, "infights": true, "wants": ["food", "iron", "silver", "physic"],
		"blurb": "Here for the same reason you are. They pick the village clean and fight anyone over it.",
		"templates": [
			{"id": "pickers", "units": ["bandit_thrall", "bandit_levy"], "tiers": [1, 3], "weight": 3.0},
			{"id": "band", "units": ["bandit_marauder", "bandit_thrall", "bandit_thrall"], "tiers": [1, 3], "weight": 2.0},
			{"id": "cutthroats", "units": ["bandit_marauder", "bandit_marauder"], "tiers": [1, 3], "weight": 1.5},
			{"id": "bravos", "units": ["bandit_raider", "bandit_thrall"], "tiers": [1, 3], "weight": 1.0},
		]},
	"order": {"name": "Order of the White Hart", "called": "the Order of the White Hart", "aggression": Aggression.WARY, "drill": 1.2, "livery": "d6dbe0", "shield": "e4e7ea", "shield_mark": "cross", "line_spacing": 1.15, "guard_bonus": 0.2, "infights": false, "wants": ["silver"],
		"blurb": "Knights who came to claim the March for their abbey. They hold the churches and do not wander; they warn you off, hold a line and never run. Fall to them and they ransom you.",
		"templates": [
			{"id": "lance", "units": ["order_knight", "order_man_at_arms", "order_man_at_arms", "order_halberdier"], "tiers": [1, 3], "weight": 1.0},
		]},
	"mamluks": {"name": "The Sultan's Mamluks", "called": "the Sultan's men", "aggression": Aggression.WARY, "drill": 1.3, "livery": "c9a227", "infights": false, "wants": ["silver"],
		"blurb": "Soldiers bought as boys and raised as the Sultan's guard. They have chased the Order of the White Hart across half the world for a relic it carried off, and they will not stop at its church door. Light men who strike and fall back, with a few heavy ones to break a line.",
		"templates": [
			{"id": "four_halqa", "units": ["royal_mamluk", "halqa", "halqa", "halqa", "halqa"], "tiers": [1, 3], "weight": 1.0},
		]},
}

const ORDER := [HOST, BANDITS, THE_ORDER, MAMLUKS]
## The two sides that fight over the churches (the Order holds them, the Sultan's men come for its relic).
const CHURCH_SIDES := [THE_ORDER, MAMLUKS]
## Whether the church sides come to the March at all: left out while they were redone, back with their
## own men since (the user, 2026-12-02). A test may turn it off to see a raid without them.
static var church_war := true

## What a looting band takes, by what it came for, and the kinds of place that keep it
## (LootTables.PLACES: where the village kept such things), first where it is surest to be. A gang's
## party goes through the nearest of them, whichever kind it is (LootObjective); anyone else through
## the first kind, then the next. Set to what Dunmere holds (tools/loot_by_place.gd, 2026-12-07).
const WANTS := {
	"food": {"label": "food", "seeking": "food", "categories": ["food"],
		"places": ["farm", "mill", "barn", "inn", "undercroft", "abbey", "house", "sheepfold", "lodge", "hall", "camp", "green"]},
	"iron": {"label": "iron", "seeking": "arms and iron", "categories": ["weapon", "shield", "head", "body", "legs", "mat", "tool"],
		"places": ["smithy", "camp", "strongroom", "kiln", "burners", "lodge", "wagons"]},
	"silver": {"label": "silver", "seeking": "anything worth silver", "categories": ["valuable"], "places": ["church", "strongroom", "hall", "abbey", "toll", "inn"]},
	"physic": {"label": "physic", "seeking": "medicine", "categories": ["med"], "places": ["abbey", "hermit", "camp", "church", "house"]},
	# the bandit gangs' agendas (GangStyles "wants")
	"anything": {"label": "anything", "seeking": "anything they can carry", "categories": ["food", "weapon", "shield", "head", "body", "legs", "mat", "tool", "valuable", "med", "pack", "belt"],
		"places": ["house", "camp", "smithy", "hall", "mill", "barn", "church", "green", "abbey", "inn", "toll", "farm", "strongroom", "undercroft", "lodge", "burners",
			"hermit", "sheepfold", "kiln", "wagons"]},
	"provisions": {"label": "provisions", "seeking": "food and anything worth silver", "categories": ["food", "valuable"],
		"places": ["hall", "inn", "abbey", "farm", "mill", "church", "strongroom", "undercroft", "toll", "house", "barn"]},
	"kit": {"label": "kit", "seeking": "arms, armour and medicine", "categories": ["weapon", "shield", "head", "body", "legs", "med"],
		"places": ["smithy", "abbey", "hermit", "strongroom", "lodge", "camp"]},
	"forage": {"label": "forage", "seeking": "food and stores", "categories": ["food", "mat"],
		"places": ["barn", "farm", "mill", "undercroft", "burners", "kiln", "sheepfold", "wagons", "lodge", "green"]},
	"pickings": {"label": "pickings", "seeking": "silver and medicine", "categories": ["valuable", "med"], "places": ["church", "abbey", "hall", "strongroom", "hermit", "toll", "inn"]},
	# the Order, having beaten the Sultan's men, takes what is the church's and goes (RaidChurch)
	"church": {"label": "the church's goods", "seeking": "the church's goods", "categories": ["valuable", "med"], "places": ["church"], "only": true},
}

const BOSSES := {
	"black_tom": {"name": "Black Tom", "faction": "bandits", "unit": "bandit_boss", "guard": ["bandit_raider", "bandit_marauder"], "style": "deserters",
		"loot": "pockets_rich", "extra": ["reeve_key", "tom_seal"]},
	# the holy war's named men (RaidWar): each side's commander in his base, and the man who leads its errands
	"preceptor": {"name": "The Preceptor", "faction": "order", "unit": "order_knight", "guard": ["order_knight", "order_man_at_arms", "order_man_at_arms"], "loot": "pockets_rich", "extra": []},
	"emir": {"name": "The Emir", "faction": "mamluks", "unit": "royal_mamluk", "guard": ["royal_mamluk", "halqa", "halqa", "halqa"], "loot": "pockets_rich", "extra": []},
	"order_marshal": {"name": "The Marshal", "faction": "order", "unit": "order_knight", "guard": ["order_man_at_arms", "order_man_at_arms", "order_halberdier"], "loot": "pockets_rich", "extra": []},
	"emir_captain": {"name": "The Emir's Captain", "faction": "mamluks", "unit": "royal_mamluk", "guard": ["halqa", "halqa", "halqa"], "loot": "pockets_rich", "extra": []},
}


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


static func is_elite(unit_id: String) -> bool:
	return UNITS.get(unit_id, {}).get("pool", "") == "elite"


## Whether he is a leader by what he is (a bandit lieutenant or boss), with his own kit and rank.
static func leads(unit_id: String) -> bool:
	return bool(UNITS.get(unit_id, {}).get("leads", false))


## One of his kind's traits (UNITS: fights, role, centre, parry, guard, patience, dodges), or the fallback.
static func trait_of(unit_id: String, key: String, fallback: Variant = null) -> Variant:
	return UNITS.get(unit_id, {}).get(key, fallback)


## Cells of loot a man of this kind carries off.
static func carry_of(unit_id: String) -> int:
	return int(UNITS.get(unit_id, {}).get("carry", CARRY_CELLS))


static func strength(unit: String) -> float:
	return float(UNITS.get(unit, {}).get("strength", 1.0))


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


## Whether two sides that are hostile come to blows when they meet (the user, 2026-12-03): the Order
## and the Sultan's men fight each other and nobody else, and nobody else falls on them; they are left
## to their quarrel over the church.
static func will_quarrel(faction_a: String, faction_b: String) -> bool:
	if faction_a in CHURCH_SIDES or faction_b in CHURCH_SIDES:
		return faction_a in CHURCH_SIDES and faction_b in CHURCH_SIDES
	return true
