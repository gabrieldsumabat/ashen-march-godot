class_name TraderDb
extends RefCounted
## The traders. They are fixed; each is unlocked either by time or by a quest:
##   time    arrives on a given day
##   rescue  free them on the map once and get out alive
##   ransom  pay whoever holds them
##   boss    kill the boss who holds them
## stock entry: [item, standing level, quantity per purchase, limit per day, barter {item: n}]
## A barter entry is paid in goods from the stash instead of silver.

const TRADERS := {
	"maud": {
		"name": "Maud", "title": "keeps the survivors", "unlock": {"kind": "time", "day": 1},
		"blurb": "She kept the alehouse. Now she keeps the cellar under it, and everyone in it.",
		"buys": ["food", "mat", "med", "pack", "belt", "tool"], "rate": 0.42, "markup": 1.55,
		"stock": [["bread", 1, 1, 6], ["turnip", 1, 2, 4], ["apple", 1, 2, 4], ["ale", 1, 1, 4], ["waterskin", 1, 1, 2],
			["bandage", 1, 1, 4], ["salve", 1, 1, 3], ["willow", 1, 2, 3], ["cloth", 1, 2, 4], ["sack", 1, 1, 2], ["rope_belt", 1, 1, 2],
			["satchel", 1, 1, 1, {"cloth": 6, "rope": 1}], ["cheese", 2, 1, 3], ["salt_pork", 2, 1, 3], ["poultice", 2, 1, 2],
			["satchel", 2, 1, 1], ["leather_belt", 2, 1, 1], ["tallow", 2, 2, 3], ["rope", 2, 1, 2], ["grain", 3, 1, 2],
			["honey", 3, 1, 2], ["rucksack", 3, 1, 1], ["pouch_belt", 3, 1, 1], ["pack_frame", 4, 1, 1]],
	},
	"ysolde": {
		"name": "Ysolde", "title": "pedlar", "unlock": {"kind": "time", "day": 3},
		"blurb": "She walked the March with a pack before the war. She buys anything, cheaply, and can find keys.",
		"buys": ["weapon", "head", "body", "legs", "mat", "tool", "food", "med", "pack", "belt", "valuable", "key", "case"],
		"rate": 0.36, "markup": 1.7,
		"stock": [["rope", 1, 1, 2], ["flint", 1, 1, 1], ["needle", 1, 1, 1], ["hammer", 1, 1, 1], ["leather", 1, 1, 2],
			["pitch", 1, 1, 2], ["undercroft_key", 1, 1, 1], ["keyring", 1, 1, 1], ["satchel", 1, 1, 1, {"tally": 6}],
			["saw", 2, 1, 1], ["tongs", 2, 1, 1], ["reeve_key", 2, 1, 1], ["pouch_belt", 2, 1, 1, {"tally": 8}],
			["rucksack", 2, 1, 1, {"dispatch": 3, "tally": 6}], ["sacristy_key", 3, 1, 1], ["postern_key", 4, 1, 1]],
	},
	"osric": {
		"name": "Osric", "title": "the smith", "unlock": {"kind": "rescue", "quest": "m_free_osric"},
		"blurb": "Dunmere's smith. The Host kept him roped in his own smithy to mend their kit.",
		"buys": ["weapon", "head", "body", "legs", "mat", "tool"], "rate": 0.45, "markup": 1.6,
		"stock": [["hatchet", 1, 1, 2], ["spear", 1, 1, 2], ["coif", 1, 1, 2], ["leather_jack", 1, 1, 2], ["whetstone", 1, 1, 2],
			["nails", 1, 3, 3], ["kettle_helm", 1, 1, 1, {"iron_ingot": 3, "tally": 2}], ["falchion", 2, 1, 1],
			["bearded_axe", 2, 1, 1], ["nasal_helm", 2, 1, 1], ["gambeson", 2, 1, 2], ["iron_ingot", 2, 1, 2], ["hammer", 2, 1, 1],
			["wheel", 2, 1, 1, {"timber": 3, "iron_ingot": 2}], ["arming_sword", 3, 1, 1], ["mail_chausses", 3, 1, 1],
			["kettle_helm", 3, 1, 1], ["boar_spear", 3, 1, 1], ["wheel", 3, 1, 1], ["bascinet", 4, 1, 1], ["plate_greaves", 4, 1, 1]],
	},
	"anselm": {
		"name": "Brother Anselm", "title": "infirmarer", "unlock": {"kind": "ransom", "quest": "m_ransom_anselm"},
		"blurb": "The Order of the White Hart held him for ransom. He tends anyone for silver, and the dead for nothing.",
		"buys": ["valuable", "med", "key"], "rate": 0.5, "markup": 1.5,
		"stock": [["bandage", 1, 1, 3], ["ligature", 1, 1, 2], ["salve", 1, 1, 2], ["splint", 1, 1, 2], ["willow", 1, 2, 3],
			["herbs", 1, 2, 2], ["poultice", 1, 1, 2, {"herbs": 3, "cloth": 1}], ["poultice", 2, 1, 3], ["tincture", 2, 1, 1],
			["honey", 2, 1, 2], ["surgeon_roll", 2, 1, 1, {"needle": 1, "cloth": 4}], ["tincture", 3, 1, 3], ["surgeon_roll", 3, 1, 1]],
	},
	"brand": {
		"name": "Sergeant Brand", "title": "your old quartermaster", "unlock": {"kind": "boss", "quest": "m_black_tom"},
		"blurb": "The last of the Grey Company's sergeants. Black Tom kept him in chains to sell back to the Host.",
		"buys": ["weapon", "head", "body", "legs", "valuable"], "rate": 0.4, "markup": 1.6,
		"stock": [["arming_sword", 1, 1, 1], ["falchion", 1, 1, 1], ["gambeson", 1, 1, 1], ["kettle_helm", 1, 1, 1],
			["leather_belt", 1, 1, 1], ["pouch_belt", 2, 1, 1], ["mail_hauberk", 2, 1, 1], ["boar_spear", 2, 1, 1],
			["longsword", 3, 1, 1], ["brigandine", 3, 1, 1], ["baldric", 3, 1, 1], ["bascinet", 3, 1, 1],
			["greatsword", 4, 1, 1], ["plate_harness", 4, 1, 1, {"iron_ingot": 9, "leather": 4, "writ": 1}]],
	},
}

const ORDER := ["maud", "ysolde", "osric", "anselm", "brand"]


static func get_trader(trader_id: String) -> Dictionary:
	return TRADERS.get(trader_id, {})


static func stock(trader_id: String) -> Array:
	return get_trader(trader_id).get("stock", [])
