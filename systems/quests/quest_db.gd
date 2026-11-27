class_name QuestDb
extends RefCounted
## The story quests. Objectives are icon-led in the UI; each kind has an icon (see QuestLog).
## Objective kinds:
##   kill       faction and/or units, optional map, n         kill_boss  boss
##   hand       item, n, found (only found-in-raid counts)     visit      map, zone
##   extract    optional map, n                               rescue     captive id or any, n
##   ransom     coin (paid when you claim)                    larder     portions in store
##   day        reach day n                                   cart       cart stages built
## Rewards: items [[id, n]] (mostly what the cellar is built from and what traders barter for),
## coin, flag (campaign flag set). Some quests also open a barter (TraderDb stock "quest").

const QUESTS := [
	# ---------------------------------------------------------------- Maud
	{"id": "m_mouths", "by": "maud", "name": "Mouths to Feed",
		"text": "There are children under this floor. Fifteen portions in the larder and I'll stop counting heads at night.",
		"objectives": [{"kind": "larder", "n": 15}], "reward": {"items": [["timber", 4], ["nails", 4], ["bandage", 2]]}},
	{"id": "m_teeth", "by": "maud", "name": "Teeth",
		"text": "Hill bandits are picking through our houses before the ash is cold. Put three in the ground in Dunmere.",
		"objectives": [{"kind": "kill", "faction": "bandits", "map": "dunmere", "n": 3}], "reward": {"items": [["iron_ingot", 1], ["flint", 1], ["salve", 1]]}},
	{"id": "m_free_osric", "by": "maud", "name": "The Smith",
		"text": "Osric the smith is alive. The Host keep him roped in his own smithy, mending their kit. Cut him loose and bring him home.",
		"objectives": [{"kind": "rescue", "captive": "osric", "n": 1}], "reward": {"items": [["nails", 4], ["timber", 2]]}},
	{"id": "m_ransom_anselm", "by": "maud", "after": "m_mouths", "name": "The Infirmarer",
		"text": "The Order of the White Hart holds Brother Anselm and wants silver for him. Two hundred. We need a healer more than we need silver.",
		"objectives": [{"kind": "ransom", "coin": 200}], "reward": {"items": [["poultice", 2], ["herbs", 3]]}},
	{"id": "m_our_own", "by": "maud", "name": "Our Own",
		"text": "Some of ours were roped and kept, to carry and dig. Cut three loose and get them out.",
		"objectives": [{"kind": "rescue", "captive": "", "n": 3}], "reward": {"items": [["timber", 4], ["rope", 1], ["salve", 2]]}},
	{"id": "m_black_tom", "by": "maud", "after": "m_teeth", "name": "Black Tom",
		"text": "The bandits answer to Black Tom in the Reeve's Hall. He has a prisoner too, one of yours, a sergeant. Kill Tom and the rest are a rabble.",
		"objectives": [{"kind": "kill_boss", "boss": "black_tom", "n": 1}], "reward": {"coin": 150, "items": [["pouch_belt", 1], ["iron_ingot", 2]]}},
	{"id": "m_ten_dawns", "by": "maud", "name": "Ten Dawns",
		"text": "Any fool can last a night. See the tenth dawn.",
		"objectives": [{"kind": "day", "n": 10}], "reward": {"items": [["kettle_helm", 1], ["charcoal", 3], ["rope", 1]]}},
	# ---------------------------------------------------------------- Osric
	{"id": "o_forge", "by": "osric", "name": "My Forge",
		"text": "Stand in my smithy and see what they left. My tongs hung by the hearth. Bring a pair out of the ruins.",
		"objectives": [{"kind": "visit", "map": "dunmere", "zone": "smithy"}, {"kind": "hand", "item": "tongs", "n": 1, "found": true}],
		"reward": {"items": [["whetstone", 2], ["charcoal", 3]]}},
	{"id": "o_wheels", "by": "osric", "after": "o_forge", "name": "Iron for the Wheels",
		"text": "A cart wants iron-shod wheels. Four blooms of iron and I'll shoe one for you.",
		"objectives": [{"kind": "hand", "item": "iron_ingot", "n": 4}], "reward": {"items": [["wheel", 1]]}},
	{"id": "o_stragglers", "by": "osric", "name": "The Duke's Stragglers",
		"text": "The Host's tithe-takers hold the east wood. Kill five of the Host, anywhere.",
		"objectives": [{"kind": "kill", "faction": "host", "n": 5}], "reward": {"items": [["iron_ingot", 2], ["leather", 1]]}},
	# ---------------------------------------------------------------- Anselm
	{"id": "a_physic", "by": "anselm", "name": "Yarrow and Linen",
		"text": "I have nothing to work with. Four bundles of yarrow and four of linen and I can keep people alive.",
		"objectives": [{"kind": "hand", "item": "herbs", "n": 4}, {"kind": "hand", "item": "cloth", "n": 4}],
		"reward": {"items": [["poultice", 2], ["ligature", 2]]}},
	{"id": "a_ledger", "by": "anselm", "after": "a_physic", "name": "What Was Owed",
		"text": "The tithe ledger proves whose land this is. It was in the undercroft by the barn. Stand in the church first, and pray for them.",
		"objectives": [{"kind": "visit", "map": "dunmere", "zone": "church"}, {"kind": "hand", "item": "tithe_ledger", "n": 1, "found": true}],
		"reward": {"coin": 150, "items": [["tincture", 2], ["honey", 1]]}},
	# ---------------------------------------------------------------- Ysolde
	{"id": "y_tallies", "by": "ysolde", "name": "Tallies",
		"text": "The Host's paymasters give every man a notched stick. Six of them, taken off the dead yourself.",
		"objectives": [{"kind": "hand", "item": "tally", "n": 6, "found": true}], "reward": {"items": [["leather_belt", 1], ["leather", 2]]}},
	{"id": "y_route", "by": "ysolde", "name": "The Drove Roads",
		"text": "You want to go south with a cart and a crowd of villagers? You'll need the drovers' roads. The Host's courier in the east camp carries a map.",
		"objectives": [{"kind": "hand", "item": "route_map", "n": 1, "found": true}], "reward": {"items": [["leather", 2]], "flag": "route_known"}},
	# ---------------------------------------------------------------- Brand
	{"id": "b_colours", "by": "brand", "name": "The Colours",
		"text": "Tom hung our colours in his strongroom like a hunting trophy. Bring them back. I'll not leave the March without them.",
		"objectives": [{"kind": "hand", "item": "company_colours", "n": 1, "found": true}], "reward": {"items": [["longsword", 1], ["iron_ingot", 2]]}},
	{"id": "b_steel", "by": "brand", "after": "b_colours", "name": "Proof of Steel",
		"text": "The Host's elites wear mail and know their trade. Kill three and I'll know you still do.",
		"objectives": [{"kind": "kill", "units": ["raider", "halberdier", "knight"], "n": 3}], "reward": {"items": [["mail_hauberk", 1]]}},
]


static func find(quest_id: String) -> Dictionary:
	for q in QUESTS:
		if q.id == quest_id:
			return q
	return {}


## The quests a quest item serves: those that ask for it by hand, and those that kill the boss who
## carries it (FactionDb "extra": Black Tom's seal is proof he is dead).
static func quests_for_item(item_id: String) -> Array[String]:
	var out: Array[String] = []
	for q in QUESTS:
		for o in q.objectives:
			var serves: bool = (o.kind == "hand" and str(o.get("item", "")) == item_id) \
				or (o.kind == "kill_boss" and item_id in FactionDb.BOSSES.get(str(o.get("boss", "")), {}).get("extra", []))
			if serves and not q.id in out:
				out.append(q.id)
	return out


## Whether a quest rolled at camp and saved whole (a daily contract, a bounty) has the shape every
## one of them has: posted by a trader there is, one objective, and a reward of real items. Each
## kind checks its own id and objective besides (DailyContracts.is_valid, Bounties.is_valid).
static func is_rolled(q: Variant) -> bool:
	if not q is Dictionary or not TraderDb.TRADERS.has(str(q.get("by", ""))) or not q.get("reward") is Dictionary:
		return false
	if not q.get("objectives") is Array or (q.objectives as Array).size() != 1 or not q.objectives[0] is Dictionary:
		return false
	for pair in q.reward.get("items", []):
		if not pair is Array or (pair as Array).size() != 2 or not ItemDb.has(str(pair[0])):
			return false
	return true
