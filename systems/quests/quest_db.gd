class_name QuestDb
extends RefCounted
## The story quests: a guided path (PATH) from your first raid to the road south, each step teaching
## one thing as you need it ("teaches"), told by its giver; and a few off the path. Objectives are
## icon-led in the UI; each kind has an icon (QuestGoal).
## Objective kinds:
##   kill       faction and/or units, optional map, n         kill_boss  boss
##   hand       item, n, found (only found-in-raid counts)     visit      map, zone
##   extract    optional map, n                               rescue     captive (a trader), n
##   ransom     coin (paid when you claim)                    larder     portions in store
##   day        reach day n                                   cart       cart stages built
##   work       work, n (its level)                           barter     n barters at the Market
##   talent     n talent points spent
##   road       need: provisions, cart, route or all (the road south's needs met)
## Rewards: items [[id, n]] (mostly what the cellar is built from and what traders barter for),
## coin, flag (campaign flag set). Some quests also open a barter (TraderDb stock "quest").

const QUESTS := [
	# ---------------------------------------------------------------- Act I: the cellar
	{"id": "m_first_light", "by": "maud", "path": true, "name": "First Light",
		"text": "Nobody goes up those steps and comes back, Grey. Show me otherwise. Up into Dunmere, and back down them alive.",
		"teaches": "Kit up in the stash, go up, and come back down by the cellar: its green light is the one way out.",
		"objectives": [{"kind": "extract", "map": "dunmere", "n": 1}], "reward": {"items": [["bread", 2], ["bandage", 2]]}},
	{"id": "m_mouths", "by": "maud", "path": true, "after": "m_first_light", "name": "Mouths to Feed",
		"text": "There are children under this floor. Fifteen portions in the larder and I'll stop counting heads at night.",
		"teaches": "Bring food home: the stash's food goes into the larder with the button above the stash.",
		"objectives": [{"kind": "larder", "n": 15}], "reward": {"items": [["timber", 4], ["nails", 4], ["bandage", 2]]}},
	{"id": "m_teeth", "by": "maud", "path": true, "after": "m_first_light", "name": "Teeth",
		"text": "Hill bandits are picking through our houses before the ash is cold. Put three in the ground in Dunmere.",
		"teaches": "Fight: watch for the wind-up, block or step out of it, and strike while they recover.",
		"objectives": [{"kind": "kill", "faction": "bandits", "map": "dunmere", "n": 3}], "reward": {"items": [["iron_ingot", 1], ["flint", 1], ["salve", 1]]}},
	{"id": "m_free_osric", "by": "maud", "path": true, "after": "m_first_light", "name": "The Smith",
		"text": "Osric the smith is alive. The Host keep him roped in his own smithy, mending their kit. Cut him loose and bring him home.",
		"teaches": "Cut a captive loose with E; they run for the nearest way out, and come home if you get out too.",
		"objectives": [{"kind": "rescue", "captive": "osric", "n": 1}], "reward": {"items": [["nails", 4], ["timber", 2]]}},
	{"id": "y_tallies", "by": "ysolde", "path": true, "name": "Tallies",
		"text": "The Host's paymasters give every man a notched stick, captain. Six of them, taken off the dead yourself, and we'll talk business.",
		"teaches": "Search the dead and the chests. What you find up there is marked with a green dot: some want only that.",
		"objectives": [{"kind": "hand", "item": "tally", "n": 6, "found": true}], "reward": {"items": [["leather_belt", 1], ["leather", 2]]}},
	{"id": "y_fair_deal", "by": "ysolde", "path": true, "after": "y_tallies", "name": "A Fair Deal",
		"text": "Silver's well enough, but up here goods buy goods. Make me a barter, any barter, and I'll know you're not a fool.",
		"teaches": "The Market: everything for sale in one list. Barters cost what you bring back from the ruins.",
		"objectives": [{"kind": "barter", "n": 1}], "reward": {"coin": 40, "items": [["tally", 2]]}},
	# ---------------------------------------------------------------- Act II: getting strong
	{"id": "o_forge", "by": "osric", "path": true, "name": "My Forge",
		"text": "Stand in my smithy, soldier, and see what they left of it. My tongs hung by the hearth. Bring a pair out of the ruins.",
		"teaches": "A quest may send you to a place: stand in it and the quest counts it.",
		"objectives": [{"kind": "visit", "map": "dunmere", "zone": "smithy"}, {"kind": "hand", "item": "tongs", "n": 1, "found": true}],
		"reward": {"items": [["whetstone", 2], ["charcoal", 3]]}},
	{"id": "o_bench", "by": "osric", "path": true, "after": "o_forge", "name": "A Bench to Work At",
		"text": "Tongs and no bench is a man with a spoon and no bowl. Timber, nails and a bloom of iron, and I can mend what you wear.",
		"teaches": "Build: works in the cellar are built from what you bring back, and each makes its trader's barters better.",
		"objectives": [{"kind": "work", "work": "bench", "n": 1}], "reward": {"items": [["iron_ingot", 2], ["leather", 1]]}},
	{"id": "m_ransom_anselm", "by": "maud", "path": true, "after": "m_mouths", "name": "The Infirmarer",
		"text": "The Order of the White Hart holds Brother Anselm and wants silver for him. Two hundred. We need a healer more than we need silver.",
		"teaches": "Silver: sell what you find (drop it on the Market's sell box, or Sell valuables) and pay the ransom here.",
		"objectives": [{"kind": "ransom", "coin": 200}], "reward": {"items": [["poultice", 2], ["herbs", 3]]}},
	{"id": "a_physic", "by": "anselm", "path": true, "name": "Yarrow and Linen",
		"text": "I have nothing to work with, friend. Four bundles of yarrow and four of linen and I can keep people alive.",
		"teaches": "Wounds: bind a bleed with a bandage (1) or a ligature (2); Brother Anselm tends what is left at camp.",
		"objectives": [{"kind": "hand", "item": "herbs", "n": 4}, {"kind": "hand", "item": "cloth", "n": 4}],
		"reward": {"items": [["poultice", 2], ["ligature", 2]]}},
	{"id": "m_black_tom", "by": "maud", "path": true, "after": "m_teeth", "name": "Black Tom",
		"text": "The bandits answer to Black Tom in the Reeve's Hall. He has a prisoner too, one of yours, a sergeant. Kill Tom and the rest are a rabble.",
		"teaches": "Bosses keep guards and hit hard: a red glint is a blow no guard stops. Step out of it.",
		"objectives": [{"kind": "kill_boss", "boss": "black_tom", "n": 1}], "reward": {"coin": 150, "items": [["pouch_belt", 1], ["iron_ingot", 2]]}},
	{"id": "b_steel", "by": "brand", "path": true, "name": "Proof of Steel",
		"text": "Look at you, corporal. Soft. The Host's elites wear mail and know their trade. Kill three, and learn something while you're at it.",
		"teaches": "Talents: each level gives a point to spend in the You tab. Sergeant Brand will drill them out of you again, for silver.",
		"objectives": [{"kind": "kill", "units": ["raider", "halberdier", "knight"], "n": 3}, {"kind": "talent", "n": 1}],
		"reward": {"items": [["mail_hauberk", 1]]}},
	{"id": "b_colours", "by": "brand", "path": true, "after": "b_steel", "name": "The Colours",
		"text": "Tom hung our colours in his strongroom like a hunting trophy. Bring them back. I'll not leave the March without them.",
		"teaches": "Locked rooms open with keys found up there, and a key stays in its lock.",
		"objectives": [{"kind": "hand", "item": "company_colours", "n": 1, "found": true}], "reward": {"items": [["longsword", 1], ["iron_ingot", 2]]}},
	# ---------------------------------------------------------------- Act III: the way out
	{"id": "o_frame", "by": "osric", "path": true, "after": "o_bench", "name": "The Frame",
		"text": "You'll want a cart, soldier, if you mean to take a cellar full of folk south. There's none left whole in Dunmere, but there's a frame knocked down in the abbey's barn. Bring it home and I'll set it up.",
		"teaches": "The cart is built from four parts, each kept somewhere you have to break into: the abbey's barn, Rock Woods, the Fortified Outpost, the castle smithy.",
		"objectives": [{"kind": "cart", "n": 1}], "reward": {"items": [["iron_ingot", 2]]}},
	{"id": "o_wheels", "by": "osric", "path": true, "after": "o_frame", "name": "Axle and Wheels",
		"text": "A frame wants an axle under it and wheels on that. The quarrymen kept a spare axle in their sheds at Rock Woods, and the band in the Fortified Outpost took a pair of wheels off a wagon. Neither lot will hand them over.",
		"teaches": "A band's hold is kept by its leader and his guard. Kill him and the band is broken; rob its hoard and it can send out fewer parties.",
		"objectives": [{"kind": "cart", "n": 3}], "reward": {"items": [["nails", 4], ["leather", 2]]}},
	{"id": "y_route", "by": "ysolde", "path": true, "after": "y_fair_deal", "name": "The Drove Roads",
		"text": "You want to go south with a cart and a crowd of villagers, captain? You'll need the drovers' roads. The Host's courier never reached the castle: he lies on the south road, and his map with him.",
		"teaches": "The route past the Host's pickets is one of the three things the road south needs.",
		"objectives": [{"kind": "hand", "item": "route_map", "n": 1, "found": true}], "reward": {"items": [["leather", 2]], "flag": "route_known"}},
	{"id": "a_ledger", "by": "anselm", "path": true, "after": "a_physic", "name": "What Was Owed",
		"text": "The tithe ledger proves whose land this is, and who owes whom. It was in the undercroft by the barn. Stand in the church first, friend, and pray for them.",
		"teaches": "The Order keeps St Osyth's Abbey and the Sultan's men a camp on the heath south of it. Each has a man there who deals with you: what he asks is taken from him and handed in to him, up there.",
		"objectives": [{"kind": "visit", "map": "dunmere", "zone": "church"}, {"kind": "hand", "item": "tithe_ledger", "n": 1, "found": true}],
		"reward": {"coin": 150, "items": [["tincture", 2], ["honey", 1]]}},
	{"id": "m_provisions", "by": "maud", "path": true, "after": "m_mouths", "name": "Ten Days on the Road",
		"text": "Ten days to safe country, Grey, and every one of us eating every one of them. Fill the larder for the road and not a crumb less.",
		"teaches": "Provisions for every mouth, ten days on the road, is one of the three things the road south needs.",
		"objectives": [{"kind": "road", "need": "provisions"}], "reward": {"items": [["rope", 2], ["cloth", 2]]}},
	{"id": "m_road_south", "by": "maud", "path": true, "after": "m_provisions", "name": "The Road South",
		"text": "Food, a cart and a road. When we have all three we go, and we don't look back at what's burning.",
		"teaches": "When the road south has all it needs, the last mission begins. It is not made yet: for now, setting out ends the campaign, and everyone you brought this far comes with you.",
		"objectives": [{"kind": "road", "need": "all"}], "reward": {}},
	# ---------------------------------------------------------------- off the path
	{"id": "o_stragglers", "by": "osric", "name": "The Duke's Stragglers",
		"text": "They made me shoe their horses with a rope round my neck. Kill five of the Host, anywhere. For every nail I drove for them.",
		"objectives": [{"kind": "kill", "faction": "host", "n": 5}], "reward": {"items": [["iron_ingot", 2], ["leather", 1]]}},
]
## The first step of the path: a save made before it existed counts it done once you have got out alive.
const FIRST_STEP := "m_first_light"
## The guided path, in order: the camp's "Next step" is the first of these not done and not
## locked. Each step teaches one thing just as you need it ("teaches").
const PATH := [FIRST_STEP, "m_mouths", "m_teeth", "m_free_osric", "y_tallies", "y_fair_deal", "o_forge", "o_bench",
	"m_ransom_anselm", "a_physic", "m_black_tom", "b_steel", "b_colours", "o_frame", "o_wheels", "y_route",
	"a_ledger", "m_provisions", "m_road_south"]
## Steps added to the path after saves were made: a save past them counts them done (QuestLog.catch_up).
const ADDED_STEPS := [FIRST_STEP, "y_fair_deal", "o_bench", "o_frame"]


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
	if not q.reward.get("items", []) is Array:
		return false
	for pair in q.reward.get("items", []):
		if not pair is Array or (pair as Array).size() != 2 or not ItemDb.has(str(pair[0])):
			return false
	return true
