class_name LootTables
extends RefCounted
## What each kind of container, body and corpse can hold.
##   rolls: [min, max] items drawn
##   items: [id, weight, min count, max count, min tier, max tier]  (id "" = nothing)
## Tier 1 is the beginner map, 3 the expert one.

const TABLES := {
	"chest": {"rolls": [2, 4], "items": [["coin", 6, 5, 25], ["silver_ring", 1.2], ["goblet", 1.5], ["candlestick", 2], ["rosary", 2], ["spice", 0.6], ["silk", 0.4], ["falchion", 1], ["tincture", 0.6], ["comb", 0.6], ["amber", 0.8, 1, 1, 2], ["psalter", 0.3, 1, 1, 2], ["saffron", 0.4, 1, 1, 2], ["leather_belt", 0.8], ["cloth", 1.5, 1, 2], ["", 2]]},
	"crate": {"rolls": [1, 3], "items": [["bandage", 5, 1, 2], ["salve", 3.5], ["poultice", 1.5], ["splint", 1.5], ["ligature", 1.5], ["salt_pork", 3], ["bread", 3, 1, 2], ["ale", 2.5], ["nails", 3, 1, 3], ["iron_ingot", 2], ["tallow", 2], ["hatchet", 1], ["timber", 3, 1, 2], ["cloth", 3, 1, 3], ["rope", 1.5], ["grain", 1.2], ["leather", 1.2], ["pitch", 1], ["charcoal", 1.5, 1, 3], ["waterskin", 1]]},
	"sack": {"rolls": [1, 2], "items": [["bread", 4, 1, 2], ["turnip", 4, 1, 3], ["salt_pork", 2], ["tallow", 2], ["nails", 2], ["coin", 2, 1, 6], ["rosary", 1], ["grain", 2], ["cloth", 2, 1, 2], ["herbs", 1], ["apple", 3, 1, 3], ["dried_fish", 2, 1, 2], ["cheese", 1.5], ["", 2]]},
	"barrel": {"rolls": [1, 2], "items": [["ale", 4, 1, 2], ["salt_pork", 3], ["dried_fish", 3, 1, 3], ["apple", 3, 1, 4], ["grain", 2], ["pitch", 1], ["cheese", 1.5], ["", 2]]},
	"rack": {"rolls": [1, 2], "items": [["hatchet", 3], ["cudgel", 2], ["quarterstaff", 1.5], ["seax", 1.5], ["rusty_knife", 1], ["flanged_mace", 0.8], ["billhook", 1], ["pitchfork", 0.8], ["spear", 2], ["falchion", 1.5], ["arming_sword", 1], ["bearded_axe", 1, 1, 1, 2], ["coif", 1.5], ["wool_hood", 1], ["skull_cap", 1], ["nasal_helm", 1.2], ["kettle_helm", 1, 1, 1, 2], ["padded_jack", 1], ["gambeson", 1], ["leg_wraps", 0.8], ["leather_greaves", 0.6], ["whetstone", 1], ["boar_spear", 0.6, 1, 1, 2], ["buckler", 1.5], ["round_shield", 1.5], ["kite_shield", 0.8, 1, 1, 2]]},
	"armoury": {"rolls": [2, 3], "items": [["arming_sword", 2], ["flanged_mace", 1.5], ["war_hammer", 1, 1, 1, 2], ["estoc", 0.7, 1, 1, 3], ["poleaxe", 0.5, 1, 1, 3], ["billhook", 0.8], ["rondel_dagger", 1], ["longsword", 1.2], ["greatsword", 0.5, 1, 1, 3], ["bearded_axe", 1.5], ["boar_spear", 1], ["mail_hauberk", 0.8], ["brigandine", 0.6, 1, 1, 3], ["breastplate", 0.3, 1, 1, 3], ["mail_coif", 1], ["kettle_helm", 1.5], ["bascinet", 0.7], ["barbute", 0.6], ["great_helm", 0.25, 1, 1, 3], ["mail_chausses", 0.8], ["plate_greaves", 0.3, 1, 1, 3], ["heater_shield", 1], ["kite_shield", 1], ["whetstone", 1.5], ["pouch_belt", 0.8]]},
	"toolbox": {"rolls": [2, 3], "items": [["seax", 0.8], ["nails", 4, 2, 5], ["hammer", 1.5], ["saw", 1], ["tongs", 1], ["needle", 1.2], ["whetstone", 1.5], ["flint", 1.5], ["rope", 2], ["pitch", 1.5], ["leather", 2], ["iron_ingot", 2, 1, 2], ["charcoal", 2, 1, 3], ["timber", 2, 1, 2]]},
	"desk": {"rolls": [1, 3], "items": [["coin", 3, 4, 16], ["dispatch", 2], ["writ", 0.4, 1, 1, 2], ["rosary", 1], ["tallow", 2], ["psalter", 0.5, 1, 1, 2], ["silver_ring", 0.5], ["comb", 0.8], ["keyring", 0.3, 1, 1, 2], ["", 2]]},
	"medchest": {"rolls": [2, 3], "items": [["bandage", 4, 1, 3], ["ligature", 2.5], ["salve", 3], ["poultice", 2], ["splint", 2], ["willow", 3, 1, 3], ["tincture", 1], ["surgeon_roll", 0.5], ["herbs", 2, 1, 3], ["honey", 1], ["cloth", 2, 1, 3]]},
	"altar": {"rolls": [1, 3], "items": [["candlestick", 3], ["rosary", 3], ["goblet", 1], ["chalice", 0.8, 1, 1, 2], ["gold_cross", 0.4, 1, 1, 2], ["psalter", 0.4], ["reliquary", 0.25], ["coin", 2, 2, 10], ["tallow", 2, 1, 3]]},
	"coffer": {"rolls": [2, 3], "items": [["coin", 5, 25, 80], ["silver_ring", 2], ["amber", 2], ["chalice", 1, 1, 1, 2], ["gold_cross", 0.8, 1, 1, 2], ["silver_dish", 0.6], ["saffron", 0.6], ["silk", 0.8], ["spice", 1], ["psalter", 0.8], ["tapestry", 0.3], ["writ", 0.6], ["goblet", 1], ["reliquary", 0.4]]},
	"cache": {"rolls": [1, 2], "items": [["coin", 4, 6, 24], ["silver_ring", 1.2], ["amber", 0.8], ["tincture", 1], ["spice", 0.6], ["comb", 0.6], ["goblet", 0.5], ["whetstone", 1], ["", 2]]},
	"remains": {"rolls": [1, 2], "items": [["coin", 4, 1, 8], ["rosary", 2], ["bandage", 2.5], ["salve", 1.2], ["ligature", 0.6], ["hatchet", 1], ["rusty_knife", 1.5], ["cudgel", 0.8], ["silver_ring", 0.5], ["bread", 1], ["cloth", 2, 1, 2], ["rope", 1], ["willow", 1], ["", 2]]},
	"woodpile": {"rolls": [2, 3], "items": [["timber", 5, 1, 3], ["pitchfork", 0.6], ["cudgel", 0.6], ["nails", 1, 1, 3], ["charcoal", 1, 1, 2]]},
	"courier": {"rolls": [1, 3], "items": [["dispatch", 3], ["coin", 3, 2, 12], ["bread", 2], ["waterskin", 1.5], ["writ", 0.5, 1, 1, 2], ["bandage", 1], ["salve", 0.6], ["", 1]]},
	"herbpatch": {"rolls": [1, 2], "items": [["herbs", 3, 1, 3], ["willow", 1, 1, 2]]},
	"cartwreck": {"rolls": [1, 2], "items": [["wheel", 2], ["timber", 3, 1, 2], ["nails", 2, 1, 3], ["rope", 1.5], ["iron_ingot", 1]]},
	"pockets_poor": {"rolls": [0, 2], "items": [["coin", 4, 1, 5], ["bread", 3], ["turnip", 2], ["bandage", 2.5], ["salve", 1.5], ["tallow", 1], ["nails", 1], ["rosary", 1], ["ale", 1], ["cloth", 1], ["apple", 2], ["willow", 1]]},
	"pockets": {"rolls": [1, 3], "items": [["coin", 5, 2, 10], ["bandage", 3], ["bread", 2], ["ale", 2], ["salt_pork", 2], ["salve", 2.5], ["splint", 0.9], ["silver_ring", 0.4], ["spice", 0.3], ["tally", 4, 1, 2], ["cloth", 1], ["rope", 0.5], ["ligature", 1.5], ["dispatch", 0.5], ["whetstone", 0.6], ["cheese", 1]]},
	"pockets_rich": {"rolls": [2, 4], "items": [["coin", 5, 8, 28], ["bandage", 2, 1, 2], ["poultice", 2.5], ["salve", 1], ["tincture", 1], ["silver_ring", 0.8], ["goblet", 0.4], ["spice", 0.5], ["tally", 4, 2, 4], ["ligature", 1.5], ["amber", 0.4], ["dispatch", 1], ["whetstone", 1], ["keyring", 0.25]]},
	"hoard": {"rolls": [0, 0], "items": [["", 1]]},   # a hold's hoard holds its band's silver, not a roll (RaidGangs)
	"none": {"rolls": [0, 0], "items": [["", 1]]},
}

## Where things lie, as the village kept them: iron at the smithy, food and firewood in the houses,
## grain at the barn and the mill, silver in the church. Every store (STORES) in a place draws from
## its own table and from what the place "keeps" (rows as above), so a crate in the smithy holds
## iron and one in a cottage holds bread; "sure" ([id, min, max]) is found there every raid, in one
## of its stores. What KEPT_ONLY names is found in a store only where it is kept (on the dead and in
## woodpiles, caches and the like, wherever they hold it). The director sends a looting party where
## its goods are kept (FactionDb.WANTS "places"), and the camp tells you where to look (found_at).
const PLACES := {
	"smithy": {"name": "the smithy", "keeps": [["iron_ingot", 4, 1, 2], ["nails", 4, 2, 4], ["charcoal", 4, 1, 3], ["leather", 1.5], ["whetstone", 1.5], ["hammer", 0.6]],
		"sure": [["iron_ingot", 1, 2], ["nails", 2, 4], ["charcoal", 1, 2]]},
	"house": {"name": "the houses", "keeps": [["bread", 3, 1, 2], ["turnip", 2.5, 1, 3], ["apple", 2, 1, 3], ["cheese", 1.2], ["dried_fish", 1.2, 1, 2], ["ale", 1.5],
		["timber", 5, 1, 2], ["cloth", 2.5, 1, 2], ["tallow", 1.5], ["bandage", 1.5], ["willow", 0.8]]},
	"church": {"name": "the church", "keeps": [["coin", 4, 3, 12], ["candlestick", 2], ["goblet", 1], ["silver_dish", 0.25], ["rosary", 2], ["psalter", 0.2],
		["tallow", 2, 1, 3], ["bandage", 1.2], ["salve", 1]],
		"sure": [["goblet", 1, 1], ["coin", 6, 15]]},
	"hall": {"name": "the hall", "keeps": [["coin", 3, 3, 12], ["silver_ring", 0.6], ["goblet", 0.5], ["candlestick", 1], ["writ", 0.4, 1, 1, 2],
		["salt_pork", 1.5], ["cheese", 1], ["bread", 1], ["ale", 1.5]]},
	"strongroom": {"name": "the strongroom", "keeps": [["coin", 4, 12, 40], ["silver_dish", 0.6], ["silver_ring", 1], ["goblet", 0.6], ["amber", 0.6]]},
	"barn": {"name": "the barn", "keeps": [["grain", 4], ["timber", 3, 1, 3], ["rope", 2], ["leather", 1.5], ["nails", 1, 1, 2], ["pitch", 1], ["apple", 1, 1, 3]]},
	"mill": {"name": "the mill", "keeps": [["grain", 5], ["bread", 2, 1, 2], ["timber", 2, 1, 2], ["rope", 1.5], ["cloth", 1, 1, 2]]},
	"undercroft": {"name": "the undercroft", "keeps": [["salt_pork", 2], ["dried_fish", 2, 1, 3], ["ale", 2], ["cheese", 1.5], ["grain", 1], ["rope", 1.5], ["tallow", 1.5], ["pitch", 1]]},
	"camp": {"name": "the soldiers' camps", "keeps": [["salt_pork", 2], ["bread", 2, 1, 2], ["ale", 1.5], ["bandage", 2, 1, 2], ["salve", 1.5], ["ligature", 1],
		["splint", 0.6], ["leather", 1], ["rope", 1], ["whetstone", 1]]},
	"green": {"name": "the green", "keeps": [["apple", 2, 1, 3], ["cheese", 1], ["cloth", 1.5, 1, 2], ["ale", 1], ["rope", 0.8], ["timber", 1]]},
	# the places round the village (the user, 2026-12-06)
	"keep": {"name": "the castle's keep", "keeps": [["coin", 4, 15, 50], ["silver_dish", 1], ["goblet", 1], ["silver_ring", 1], ["amber", 0.8], ["writ", 0.8],
		["candlestick", 1], ["spice", 0.6]]},
	"castle": {"name": "the castle's wards", "keeps": [["salt_pork", 3, 1, 2], ["grain", 3], ["bread", 2, 1, 2], ["cheese", 1.5], ["ale", 2, 1, 2],
		["leather", 1.5], ["whetstone", 1], ["bandage", 1.5, 1, 2], ["rope", 1]]},
	"abbey": {"name": "the abbey", "keeps": [["ale", 2.5, 1, 2], ["grain", 2.5], ["dried_fish", 2.5, 1, 3], ["cheese", 2], ["bread", 2, 1, 2], ["honey", 1],
		["herbs", 1.5, 1, 2], ["bandage", 1.5, 1, 2], ["salve", 1.2], ["candlestick", 1], ["psalter", 0.3], ["tallow", 2, 1, 3], ["cloth", 1.5, 1, 2]]},
	"warcamp": {"name": "the Sultan's camp", "keeps": [["dried_fish", 2, 1, 2], ["bread", 2, 1, 2], ["honey", 1.5], ["spice", 1], ["bandage", 2, 1, 2], ["salve", 1.5],
		["tincture", 0.5], ["leather", 1], ["whetstone", 1], ["coin", 2, 4, 18]]},
	"hold": {"name": "the bandits' holds", "keeps": [["salt_pork", 2], ["bread", 2, 1, 2], ["ale", 1.5], ["bandage", 2, 1, 2], ["salve", 1.5], ["ligature", 1],
		["leather", 1], ["rope", 1], ["whetstone", 1], ["coin", 2, 3, 15]]},
	"inn": {"name": "the inn", "keeps": [["ale", 4, 1, 2], ["bread", 2.5, 1, 2], ["cheese", 2], ["salt_pork", 2], ["apple", 1.5, 1, 3], ["coin", 2.5, 3, 14],
		["tallow", 1.5], ["cloth", 1.5, 1, 2]]},
	"toll": {"name": "the toll house", "keeps": [["coin", 4, 4, 16], ["tally", 1.5], ["rope", 1], ["whetstone", 1], ["bread", 1], ["ale", 1]]},
	"lodge": {"name": "the forester's lodge", "keeps": [["venison", 4, 1, 2], ["leather", 3, 1, 2], ["rope", 1.5], ["whetstone", 1.5], ["salt_pork", 1.5], ["tallow", 1]]},
	"burners": {"name": "the charcoal burners' huts", "keeps": [["charcoal", 6, 2, 4], ["timber", 3, 1, 2], ["bread", 1.5], ["turnip", 1.5, 1, 3], ["pitch", 1.5]]},
	"hermit": {"name": "the hermit's cell", "keeps": [["herbs", 3, 1, 3], ["honey", 1.5], ["tallow", 2, 1, 2], ["bandage", 1.5], ["salve", 1.5], ["bread", 1]]},
	"sheepfold": {"name": "the sheepfold", "keeps": [["cloth", 4, 1, 3], ["leather", 3, 1, 2], ["cheese", 2.5], ["tallow", 1.5], ["bread", 1.5]]},
	"kiln": {"name": "the lime kiln", "keeps": [["nails", 2.5, 1, 3], ["rope", 2], ["pitch", 1.5], ["timber", 2, 1, 2], ["charcoal", 2.5, 1, 3], ["coin", 2, 3, 12],
		["hammer", 0.8]]},
	"farm": {"name": "the farm", "keeps": [["grain", 4], ["cheese", 2.5], ["apple", 2.5, 1, 3], ["turnip", 2.5, 1, 3], ["salt_pork", 2], ["bread", 2, 1, 2],
		["timber", 1.5, 1, 2], ["rope", 1.5], ["leather", 1]]},
	"wagons": {"name": "the waylaid wagons", "keeps": [["cloth", 4, 1, 3], ["nails", 2, 1, 3], ["rope", 2], ["leather", 2], ["spice", 0.8], ["tallow", 1.5, 1, 2],
		["ale", 1.5], ["coin", 1.5, 3, 12]]},
}
## Containers whose contents depend on where they stand; the rest (woodpiles, altars, the dead,
## caches, arms racks) hold what they are.
const STORES := ["crate", "sack", "barrel", "chest", "toolbox", "desk"]
## Found in a store only where it is kept.
const KEPT_ONLY := ["iron_ingot", "charcoal", "nails", "timber", "grain", "bread", "turnip", "apple", "cheese", "dried_fish", "salt_pork",
	"candlestick", "goblet", "chalice", "gold_cross", "silver_dish", "reliquary", "psalter"]


static func has(table_id: String) -> bool:
	return TABLES.has(table_id)


## The rows a container draws from: its table's, and in a store, its place's goods in place of
## what is not kept there.
static func rows_in(table_id: String, place := "") -> Array:
	var rows: Array = TABLES.get(table_id, {}).get("items", [])
	if place == "" or not table_id in STORES:
		return rows
	var keeps: Array = PLACES.get(place, {}).get("keeps", [])
	var kept := keeps.map(func(r: Array) -> String: return str(r[0]))
	var out := rows.filter(func(r: Array) -> bool: return not str(r[0]) in KEPT_ONLY or str(r[0]) in kept)
	out.append_array(keeps)
	return out


## What is found in a place every raid: [[id, min, max]].
static func sure_in(place: String) -> Array:
	return PLACES.get(place, {}).get("sure", [])


## The places that keep an item, most first.
static func kept_at(item_id: String) -> Array[String]:
	var weights := {}
	for p: String in PLACES:
		for r: Array in PLACES[p].keeps:
			if str(r[0]) == item_id:
				weights[p] = float(r[1]) + (10.0 if sure_in(p).any(func(s: Array) -> bool: return str(s[0]) == item_id) else 0.0)
	var out: Array[String] = []
	out.assign(weights.keys())
	out.sort_custom(func(a: String, b: String) -> bool: return float(weights[a]) > float(weights[b]))
	return out


## Where to look for an item, in words: "in the smithy", "in the houses, the barn or the mill";
## "" for what is kept nowhere in particular.
static func found_at(item_id: String) -> String:
	var names := kept_at(item_id).slice(0, 3).map(func(p: String) -> String: return str(PLACES[p].name))
	if names.is_empty():
		return ""
	if names.size() == 1:
		return "in " + str(names[0])
	return "in " + ", ".join(names.slice(0, names.size() - 1)) + " or " + str(names[-1])
