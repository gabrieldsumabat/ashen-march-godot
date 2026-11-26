class_name QuestDb
extends RefCounted
## The story quests. Objectives are icon-led in the UI; each kind has an icon (see QuestLog).
## Objective kinds:
##   kill       faction and/or units, optional map, n         kill_boss  boss
##   hand       item, n, found (only found-in-raid counts)     visit      map, zone
##   extract    optional map, n                               rescue     captive id or any, n
##   ransom     coin (paid when you claim)                    larder     portions in store
##   day        reach day n                                   cart       cart stages built
## Rewards: coin, items [[id, n]], rep (standing with the giver), flag (campaign flag set).

const QUESTS := [
	# ---------------------------------------------------------------- Maud
	{"id": "m_mouths", "by": "maud", "name": "Mouths to Feed",
		"text": "There are children under this floor. Fifteen portions in the larder and I'll stop counting heads at night.",
		"objectives": [{"kind": "larder", "n": 15}], "reward": {"coin": 60, "items": [["bandage", 2]], "rep": 0.08}},
	{"id": "m_teeth", "by": "maud", "name": "Teeth",
		"text": "Hill bandits are picking through our houses before the ash is cold. Put three in the ground in Dunmere.",
		"objectives": [{"kind": "kill", "faction": "bandits", "map": "dunmere", "n": 3}], "reward": {"coin": 80, "items": [["salve", 1]], "rep": 0.08}},
	{"id": "m_free_osric", "by": "maud", "name": "The Smith",
		"text": "Osric the smith is alive. The Host keep him roped in his own smithy, mending their kit. Cut him loose and bring him home.",
		"objectives": [{"kind": "rescue", "captive": "osric", "n": 1}], "reward": {"coin": 50, "rep": 0.1}},
	{"id": "m_ransom_anselm", "by": "maud", "after": "m_mouths", "name": "The Infirmarer",
		"text": "The Order of the White Hart holds Brother Anselm and wants silver for him. Two hundred. We need a healer more than we need silver.",
		"objectives": [{"kind": "ransom", "coin": 200}], "reward": {"items": [["poultice", 2]], "rep": 0.1}},
	{"id": "m_our_own", "by": "maud", "name": "Our Own",
		"text": "Some of ours were roped and kept, to carry and dig. Cut three loose and get them out.",
		"objectives": [{"kind": "rescue", "captive": "", "n": 3}], "reward": {"coin": 120, "items": [["salve", 2]], "rep": 0.12}},
	{"id": "m_black_tom", "by": "maud", "after": "m_teeth", "name": "Black Tom",
		"text": "The bandits answer to Black Tom in the Reeve's Hall. He has a prisoner too, one of yours, a sergeant. Kill Tom and the rest are a rabble.",
		"objectives": [{"kind": "kill_boss", "boss": "black_tom", "n": 1}], "reward": {"coin": 300, "items": [["pouch_belt", 1]], "rep": 0.15}},
	{"id": "m_ten_dawns", "by": "maud", "name": "Ten Dawns",
		"text": "Any fool can last a night. See the tenth dawn.",
		"objectives": [{"kind": "day", "n": 10}], "reward": {"coin": 150, "items": [["kettle_helm", 1]], "rep": 0.1}},
	# ---------------------------------------------------------------- Osric
	{"id": "o_forge", "by": "osric", "name": "My Forge",
		"text": "Stand in my smithy and see what they left. My tongs hung by the hearth. Bring a pair out of the ruins.",
		"objectives": [{"kind": "visit", "map": "dunmere", "zone": "smithy"}, {"kind": "hand", "item": "tongs", "n": 1, "found": true}],
		"reward": {"coin": 120, "items": [["whetstone", 2]], "rep": 0.1}},
	{"id": "o_wheels", "by": "osric", "after": "o_forge", "name": "Iron for the Wheels",
		"text": "A cart wants iron-shod wheels. Four blooms of iron and I'll shoe one for you.",
		"objectives": [{"kind": "hand", "item": "iron_ingot", "n": 4}], "reward": {"coin": 60, "items": [["wheel", 1]], "rep": 0.1}},
	{"id": "o_stragglers", "by": "osric", "name": "The Duke's Stragglers",
		"text": "The Host's tithe-takers hold the east wood. Kill five of the Host, anywhere.",
		"objectives": [{"kind": "kill", "faction": "host", "n": 5}], "reward": {"coin": 100, "items": [["arming_sword", 1]], "rep": 0.1}},
	# ---------------------------------------------------------------- Anselm
	{"id": "a_physic", "by": "anselm", "name": "Yarrow and Linen",
		"text": "I have nothing to work with. Four bundles of yarrow and four of linen and I can keep people alive.",
		"objectives": [{"kind": "hand", "item": "herbs", "n": 4}, {"kind": "hand", "item": "cloth", "n": 4}],
		"reward": {"coin": 60, "items": [["poultice", 2], ["ligature", 2]], "rep": 0.08}},
	{"id": "a_ledger", "by": "anselm", "after": "a_physic", "name": "What Was Owed",
		"text": "The tithe ledger proves whose land this is. It was in the undercroft by the barn. Stand in the church first, and pray for them.",
		"objectives": [{"kind": "visit", "map": "dunmere", "zone": "church"}, {"kind": "hand", "item": "tithe_ledger", "n": 1, "found": true}],
		"reward": {"coin": 250, "items": [["tincture", 2]], "rep": 0.15}},
	# ---------------------------------------------------------------- Ysolde
	{"id": "y_tallies", "by": "ysolde", "name": "Tallies",
		"text": "The Host's paymasters give every man a notched stick. Six of them, taken off the dead yourself.",
		"objectives": [{"kind": "hand", "item": "tally", "n": 6, "found": true}], "reward": {"coin": 120, "items": [["leather_belt", 1]], "rep": 0.1}},
	{"id": "y_route", "by": "ysolde", "name": "The Drove Roads",
		"text": "You want to go south with a cart and a crowd of villagers? You'll need the drovers' roads. The Host's courier in the east camp carries a map.",
		"objectives": [{"kind": "hand", "item": "route_map", "n": 1, "found": true}], "reward": {"coin": 100, "rep": 0.15, "flag": "route_known"}},
	# ---------------------------------------------------------------- Brand
	{"id": "b_colours", "by": "brand", "name": "The Colours",
		"text": "Tom hung our colours in his strongroom like a hunting trophy. Bring them back. I'll not leave the March without them.",
		"objectives": [{"kind": "hand", "item": "company_colours", "n": 1, "found": true}], "reward": {"coin": 200, "items": [["longsword", 1]], "rep": 0.2}},
	{"id": "b_steel", "by": "brand", "after": "b_colours", "name": "Proof of Steel",
		"text": "The Host's elites wear mail and know their trade. Kill three and I'll know you still do.",
		"objectives": [{"kind": "kill", "units": ["raider", "halberdier", "knight"], "n": 3}], "reward": {"items": [["mail_hauberk", 1]], "rep": 0.2}},
]


static func find(quest_id: String) -> Dictionary:
	for q in QUESTS:
		if q.id == quest_id:
			return q
	return {}
