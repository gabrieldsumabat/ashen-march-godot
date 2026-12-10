class_name TraderDb
extends RefCounted
## The traders. They are fixed; each is unlocked either by time or by a quest:
##   time    arrives on a given day
##   rescue  free them on the map once and get out alive
##   ransom  pay whoever holds them
##   boss    kill the boss who holds them
## Things are bartered for goods the trader wants, which you go up into the ruins to find; only
## the basic goods themselves can also be had for silver ("silver"), so silver has somewhere to
## go. How well a trader can do for you is their work in the cellar ("works", CampWorks): each
## level of it is a level of trade (TradeBook.level), which makes their barters (and goods for
## silver) cheaper and opens new barters. Some barters a quest opens instead.
## stock entry: {"item", "n" (how many you get), "level" (trade level it opens at), "per_day",
##   "for": {good: n} (what it costs at that level), "quest" (opened by finishing that quest)}
## silver entry: {"item", "n", "per_day"}, priced by TradeOffer.price.
## services: what else they do for you, each a panel on their page (TradersTab): "tending" (wounds,
##   for silver), "church" (word of the holy war's two sides, and a blood price), "mending" (armour, for materials),
##   "retraining" (your talents back, for silver).
## arrives_says: the morning news the day a trader who comes by time arrives.

const TRADERS := {
	"maud": {
		"name": "Maud", "title": "keeps the survivors", "unlock": {"kind": "time", "day": 1}, "works": "kitchen",
		"blurb": "She kept the alehouse. Now she keeps the cellar under it, and everyone in it.",
		"wants": ["grain", "cloth", "tallow", "herbs", "leather", "rope"],
		"buys": ["food", "mat", "med", "pack", "belt", "tool"], "rate": 0.42,
		"silver": [{"item": "grain", "n": 1, "per_day": 3}, {"item": "cloth", "n": 1, "per_day": 4}, {"item": "tallow", "n": 1, "per_day": 3}, {"item": "rope", "n": 1, "per_day": 2}],
		"stock": [
			{"item": "bread", "n": 2, "level": 1, "per_day": 4, "for": {"grain": 1}},
			{"item": "ale", "n": 1, "level": 1, "per_day": 3, "for": {"grain": 1}},
			{"item": "waterskin", "n": 1, "level": 1, "per_day": 2, "for": {"leather": 1}},
			{"item": "bandage", "n": 1, "level": 1, "per_day": 4, "for": {"cloth": 3}},
			{"item": "willow", "n": 2, "level": 1, "per_day": 3, "for": {"herbs": 1}},
			{"item": "sack", "n": 1, "level": 1, "per_day": 2, "for": {"cloth": 3}},
			{"item": "rope_belt", "n": 1, "level": 1, "per_day": 2, "for": {"rope": 1}},
			{"item": "satchel", "n": 1, "level": 1, "per_day": 1, "for": {"cloth": 6, "rope": 1}},
			{"item": "cheese", "n": 1, "level": 2, "per_day": 3, "for": {"grain": 1, "tallow": 1}},
			{"item": "salt_pork", "n": 1, "level": 2, "per_day": 3, "for": {"grain": 1, "cloth": 1}},
			{"item": "salve", "n": 1, "level": 2, "per_day": 3, "for": {"herbs": 1, "tallow": 1}},
			{"item": "poultice", "n": 1, "level": 2, "per_day": 2, "for": {"herbs": 3, "cloth": 2}},
			{"item": "leather_belt", "n": 1, "level": 2, "per_day": 1, "for": {"leather": 2}},
			{"item": "honey", "n": 1, "level": 3, "per_day": 2, "for": {"grain": 2}},
			{"item": "rucksack", "n": 1, "level": 3, "per_day": 1, "for": {"leather": 4, "rope": 2, "cloth": 4}},
			{"item": "pouch_belt", "n": 1, "level": 3, "per_day": 1, "for": {"leather": 3, "rope": 1}},
			{"item": "pack_frame", "n": 1, "level": 2, "per_day": 1, "for": {"timber": 6, "leather": 4, "rope": 3}, "quest": "m_mouths"},
		],
	},
	"ysolde": {
		"name": "Ysolde", "title": "pedlar", "unlock": {"kind": "time", "day": 3}, "works": "shelves",
		"arrives_says": "A pedlar, Ysolde, has found the cellar. She can get things, and get rid of things.",
		"blurb": "She walked the March with a pack before the war. She deals in trinkets and keys, and takes tallies.",
		"wants": ["tally", "rosary", "comb", "silver_ring", "candlestick", "amber", "dispatch"],
		"buys": ["weapon", "shield", "head", "body", "legs", "mat", "tool", "food", "med", "pack", "belt", "valuable", "key", "case"],
		"rate": 0.36,
		"silver": [{"item": "leather", "n": 1, "per_day": 2}, {"item": "rope", "n": 1, "per_day": 2}, {"item": "tallow", "n": 1, "per_day": 2}],
		"stock": [
			{"item": "rope", "n": 1, "level": 1, "per_day": 2, "for": {"tally": 2}},
			{"item": "flint", "n": 1, "level": 1, "per_day": 1, "for": {"tally": 2}},
			{"item": "pitch", "n": 1, "level": 1, "per_day": 2, "for": {"tally": 1}},
			{"item": "leather", "n": 1, "level": 1, "per_day": 2, "for": {"tally": 2}},
			{"item": "needle", "n": 1, "level": 1, "per_day": 1, "for": {"rosary": 1}},
			{"item": "hammer", "n": 1, "level": 1, "per_day": 1, "for": {"tally": 4}},
			{"item": "undercroft_key", "n": 1, "level": 1, "per_day": 1, "for": {"silver_ring": 1}},
			{"item": "satchel", "n": 1, "level": 1, "per_day": 1, "for": {"tally": 6}},
			{"item": "saw", "n": 1, "level": 2, "per_day": 1, "for": {"candlestick": 1}},
			{"item": "tongs", "n": 1, "level": 2, "per_day": 1, "for": {"tally": 4}},
			{"item": "keyring", "n": 1, "level": 2, "per_day": 1, "for": {"comb": 2}},
			{"item": "reeve_key", "n": 1, "level": 2, "per_day": 1, "for": {"amber": 1, "tally": 2}},
			{"item": "pouch_belt", "n": 1, "level": 2, "per_day": 1, "for": {"tally": 8}},
			{"item": "sacristy_key", "n": 1, "level": 3, "per_day": 1, "for": {"silver_ring": 2, "rosary": 2}},
			{"item": "rucksack", "n": 1, "level": 1, "per_day": 1, "for": {"dispatch": 2, "tally": 4}, "quest": "y_tallies"},
		],
	},
	"osric": {
		"name": "Osric", "title": "the smith", "unlock": {"kind": "rescue", "quest": "m_free_osric"}, "works": "bench", "services": ["mending"],
		"blurb": "Dunmere's smith. The Host kept him roped in his own smithy to mend their kit.",
		"wants": ["iron_ingot", "charcoal", "timber", "leather", "nails"],
		"buys": ["weapon", "shield", "head", "body", "legs", "mat", "tool"], "rate": 0.45,
		"silver": [{"item": "timber", "n": 1, "per_day": 4}, {"item": "nails", "n": 1, "per_day": 4}, {"item": "charcoal", "n": 1, "per_day": 4}, {"item": "iron_ingot", "n": 1, "per_day": 1}],
		"stock": [
			{"item": "hatchet", "n": 1, "level": 1, "per_day": 2, "for": {"iron_ingot": 1}},
			{"item": "cudgel", "n": 1, "level": 1, "per_day": 2, "for": {"timber": 1}},
			{"item": "seax", "n": 1, "level": 1, "per_day": 2, "for": {"iron_ingot": 1}},
			{"item": "quarterstaff", "n": 1, "level": 1, "per_day": 1, "for": {"timber": 2}},
			{"item": "spear", "n": 1, "level": 1, "per_day": 2, "for": {"iron_ingot": 1, "timber": 2}},
			{"item": "coif", "n": 1, "level": 1, "per_day": 2, "for": {"leather": 1}},
			{"item": "leather_jack", "n": 1, "level": 1, "per_day": 2, "for": {"leather": 3}},
			{"item": "whetstone", "n": 1, "level": 1, "per_day": 2, "for": {"charcoal": 3}},
			{"item": "nails", "n": 3, "level": 1, "per_day": 3, "for": {"iron_ingot": 1}},
			{"item": "hammer", "n": 1, "level": 1, "per_day": 1, "for": {"iron_ingot": 1, "timber": 1}},
			{"item": "buckler", "n": 1, "level": 1, "per_day": 1, "for": {"iron_ingot": 2}},
			{"item": "falchion", "n": 1, "level": 2, "per_day": 1, "for": {"iron_ingot": 3, "charcoal": 2}},
			{"item": "flanged_mace", "n": 1, "level": 2, "per_day": 1, "for": {"iron_ingot": 3, "timber": 1}},
			{"item": "rondel_dagger", "n": 1, "level": 2, "per_day": 1, "for": {"iron_ingot": 2, "leather": 1}},
			{"item": "billhook", "n": 1, "level": 2, "per_day": 1, "for": {"iron_ingot": 2, "timber": 2}},
			{"item": "bearded_axe", "n": 1, "level": 2, "per_day": 1, "for": {"iron_ingot": 3, "timber": 1}},
			{"item": "nasal_helm", "n": 1, "level": 2, "per_day": 1, "for": {"iron_ingot": 2}},
			{"item": "gambeson", "n": 1, "level": 2, "per_day": 2, "for": {"leather": 2, "charcoal": 2}},
			{"item": "wheel", "n": 1, "level": 2, "per_day": 1, "for": {"timber": 3, "iron_ingot": 2}},
			{"item": "round_shield", "n": 1, "level": 2, "per_day": 1, "for": {"timber": 3, "iron_ingot": 1, "leather": 1}},
			{"item": "mail_chausses", "n": 1, "level": 3, "per_day": 1, "for": {"iron_ingot": 5, "leather": 1}},
			{"item": "boar_spear", "n": 1, "level": 3, "per_day": 1, "for": {"iron_ingot": 3, "timber": 2}},
			{"item": "war_hammer", "n": 1, "level": 3, "per_day": 1, "for": {"iron_ingot": 4, "charcoal": 2, "timber": 1}},
			{"item": "poleaxe", "n": 1, "level": 3, "per_day": 1, "for": {"iron_ingot": 5, "charcoal": 3, "timber": 2}},
			{"item": "estoc", "n": 1, "level": 3, "per_day": 1, "for": {"iron_ingot": 5, "charcoal": 4, "leather": 1}},
			{"item": "bascinet", "n": 1, "level": 3, "per_day": 1, "for": {"iron_ingot": 5, "leather": 1}},
			{"item": "plate_greaves", "n": 1, "level": 3, "per_day": 1, "for": {"iron_ingot": 7, "leather": 2}},
			{"item": "kite_shield", "n": 1, "level": 3, "per_day": 1, "for": {"timber": 4, "iron_ingot": 2, "leather": 2}},
			{"item": "heater_shield", "n": 1, "level": 3, "per_day": 1, "for": {"timber": 3, "iron_ingot": 3, "leather": 2}},
			{"item": "kettle_helm", "n": 1, "level": 1, "per_day": 1, "for": {"iron_ingot": 3}, "quest": "o_forge"},
			{"item": "arming_sword", "n": 1, "level": 2, "per_day": 1, "for": {"iron_ingot": 4, "charcoal": 3, "leather": 1}, "quest": "o_stragglers"},
		],
	},
	"anselm": {
		"name": "Brother Anselm", "title": "infirmarer", "unlock": {"kind": "ransom", "quest": "m_ransom_anselm"}, "works": "garden", "services": ["tending", "church"],
		"blurb": "The Order of the White Hart held him for ransom. He tends anyone for silver, and the dead for nothing.",
		"wants": ["herbs", "cloth", "honey", "tallow", "leather"],
		"buys": ["valuable", "med", "key"], "rate": 0.5,
		"silver": [{"item": "herbs", "n": 1, "per_day": 4}, {"item": "cloth", "n": 1, "per_day": 3}],
		"stock": [
			{"item": "bandage", "n": 1, "level": 1, "per_day": 3, "for": {"cloth": 2}},
			{"item": "ligature", "n": 1, "level": 1, "per_day": 2, "for": {"leather": 1}},
			{"item": "splint", "n": 1, "level": 1, "per_day": 2, "for": {"cloth": 2, "tallow": 1}},
			{"item": "willow", "n": 2, "level": 1, "per_day": 3, "for": {"herbs": 1}},
			{"item": "poultice", "n": 1, "level": 1, "per_day": 2, "for": {"herbs": 3, "cloth": 1}},
			{"item": "salve", "n": 1, "level": 1, "per_day": 2, "for": {"herbs": 1, "tallow": 1}},
			{"item": "tincture", "n": 1, "level": 2, "per_day": 2, "for": {"herbs": 4, "honey": 1}},
			{"item": "surgeon_roll", "n": 1, "level": 3, "per_day": 1, "for": {"cloth": 6, "leather": 2, "honey": 1}},
			{"item": "surgeon_roll", "n": 1, "level": 1, "per_day": 1, "for": {"cloth": 4, "leather": 1}, "quest": "a_physic"},
		],
	},
	"brand": {
		"name": "Sergeant Brand", "title": "your old quartermaster", "unlock": {"kind": "boss", "quest": "m_black_tom"}, "works": "door", "services": ["retraining"],
		"blurb": "The last of the Grey Company's sergeants. Black Tom kept him in chains to sell back to the Host.",
		"wants": ["tally", "iron_ingot", "leather", "dispatch", "writ"],
		"buys": ["weapon", "shield", "head", "body", "legs", "valuable"], "rate": 0.4,
		"silver": [{"item": "leather", "n": 1, "per_day": 2}, {"item": "iron_ingot", "n": 1, "per_day": 1}],
		"stock": [
			{"item": "arming_sword", "n": 1, "level": 1, "per_day": 1, "for": {"tally": 8, "iron_ingot": 2}},
			{"item": "falchion", "n": 1, "level": 1, "per_day": 1, "for": {"tally": 6, "iron_ingot": 1}},
			{"item": "gambeson", "n": 1, "level": 1, "per_day": 1, "for": {"tally": 4, "leather": 1}},
			{"item": "kettle_helm", "n": 1, "level": 1, "per_day": 1, "for": {"tally": 4, "iron_ingot": 2}},
			{"item": "round_shield", "n": 1, "level": 1, "per_day": 1, "for": {"tally": 4}},
			{"item": "leather_belt", "n": 1, "level": 1, "per_day": 1, "for": {"leather": 2}},
			{"item": "pouch_belt", "n": 1, "level": 2, "per_day": 1, "for": {"tally": 6, "leather": 2}},
			{"item": "boar_spear", "n": 1, "level": 2, "per_day": 1, "for": {"tally": 6, "iron_ingot": 2}},
			{"item": "longsword", "n": 1, "level": 3, "per_day": 1, "for": {"dispatch": 2, "iron_ingot": 4}},
			{"item": "brigandine", "n": 1, "level": 3, "per_day": 1, "for": {"iron_ingot": 6, "leather": 3}},
			{"item": "baldric", "n": 1, "level": 3, "per_day": 1, "for": {"leather": 4, "dispatch": 1}},
			{"item": "greatsword", "n": 1, "level": 3, "per_day": 1, "for": {"writ": 1, "iron_ingot": 5}},
			{"item": "mail_hauberk", "n": 1, "level": 2, "per_day": 1, "for": {"iron_ingot": 8, "leather": 2, "tally": 6}, "quest": "b_colours"},
			{"item": "plate_harness", "n": 1, "level": 3, "per_day": 1, "for": {"iron_ingot": 9, "leather": 4, "writ": 1}, "quest": "b_steel"},
		],
	},
}

const ORDER := ["maud", "ysolde", "osric", "anselm", "brand"]


static func get_trader(trader_id: String) -> Dictionary:
	return TRADERS.get(trader_id, {})


static func stock(trader_id: String) -> Array:
	return get_trader(trader_id).get("stock", [])


## Basic goods a trader also sells for silver ("silver"), so silver has somewhere to go.
static func silver_goods(trader_id: String) -> Array:
	return get_trader(trader_id).get("silver", [])


static func services(trader_id: String) -> Array:
	return get_trader(trader_id).get("services", [])


## The news of traders who come by time and arrive on this day.
static func arriving_on(day: int) -> Array[String]:
	var out: Array[String] = []
	for tid in ORDER:
		var t := get_trader(tid)
		if t.unlock.kind == "time" and int(t.unlock.day) == day and t.has("arrives_says"):
			out.append(str(t.arrives_says))
	return out


## The barters a quest opens: [[trader id, stock index], ...].
static func opened_by(quest_id: String) -> Array:
	var out := []
	for tid in ORDER:
		var list := stock(tid)
		for i in list.size():
			if str(list[i].get("quest", "")) == quest_id:
				out.append([tid, i])
	return out
