class_name WarQuests
extends RefCounted
## The two sides' quests in the holy war: six from the Order's quartermaster in St Osyth's Abbey,
## six from the Emir's dragoman in the Sultan's camp, each side's taken and handed in one after
## another at its own base, in a raid (HolyWar keeps how far you are). Objectives are QuestDb's
## kinds, with two of the war's own:
##   food   n portions of food handed over out of your pack
##   burn   place: a thing in the other side's base set alight (WarPlaces)
## A quest's "window" is its stained glass (StoryPictures); "gives" is what its giver pays into
## your pack, [[item, n]]. The second quest of each chain is its kill quest: taking it makes the
## other side your enemy for good (HolyWar.take). The sixth is the casket's.

const KILL_QUEST := 1          # the chain's second: taking it chooses your side
const CASKET_QUEST := 5        # the chain's last: the casket is on the map once it is taken
const CASKET := "gilded_casket"

const CHAINS := {
	FactionDb.THE_ORDER: [
		{"id": "wo_bread", "name": "Bread for the Brothers", "window": "war_bread",
			"text": "We came to pray and found a war waiting. Forty brothers, and the stores are down to dust and mouse dirt. Six portions of anything a man can eat, and the Order will know your face.",
			"objectives": [{"kind": "food", "n": 6}], "gives": [["poultice", 2]]},
		{"id": "wo_pickets", "name": "The Pickets", "window": "war_pickets",
			"text": "The Sultan's men walk the heath as if it were theirs. Put four of them in it. Understand me, friend: once you take this from my hand they will never trade with you again, nor let you live.",
			"objectives": [{"kind": "kill", "faction": FactionDb.MAMLUKS, "n": 4}], "gives": [["flanged_mace", 1]]},
		{"id": "wo_standard", "name": "The Emir's Standard", "window": "war_standard",
			"text": "Their Emir plants a yellow standard before his pavilion and his men would die for it. Then let them be ashamed instead. Bring it to me.",
			"objectives": [{"kind": "hand", "item": "emir_standard", "n": 1, "found": true}], "gives": [["kettle_helm", 1], ["bandage", 2]]},
		{"id": "wo_fire", "name": "Fire in the Lines", "window": "war_fire",
			"text": "An army eats or it goes home. Their store tent stands by the fire in the middle of the camp. Put a brand to it and come back to me alive.",
			"objectives": [{"kind": "burn", "place": "sultan_stores"}], "gives": [["mail_hauberk", 1]]},
		{"id": "wo_captain", "name": "The Emir's Captain", "window": "war_captain",
			"text": "One man leads their search parties through every barn and chapel in Dunmere, and he is close to what he seeks. He must not find it. Kill him.",
			"objectives": [{"kind": "kill_boss", "boss": "emir_captain", "n": 1}], "gives": [["kite_shield", 1], ["tincture", 1]]},
		{"id": "wo_casket", "name": "The Hiding Place", "window": "war_casket",
			"text": "The Preceptor will trust you with it now. The casket lies where we hid it the night we came. Bring it here to him. The moment it is in his hands the Emir will come with every man he has, and you will stand with us.",
			"objectives": [{"kind": "hand", "item": CASKET, "n": 1}], "gives": []},
	],
	FactionDb.MAMLUKS: [
		{"id": "ws_gift", "name": "A Stranger's Gift", "window": "war_gift",
			"text": "My lord the Emir says a guest who comes with empty hands is a spy. We have wounded and little to dress them with. Four bandages and two combs of honey, and you are no spy.",
			"objectives": [{"kind": "hand", "item": "bandage", "n": 4}, {"kind": "hand", "item": "honey", "n": 2}], "gives": [["tincture", 1]]},
		{"id": "ws_foragers", "name": "The Foragers", "window": "war_foragers",
			"text": "The white brothers send men to strip this country of bread. Kill four. Hear me first: when you take this from my hand the Order will hunt you to its last man, and its gates are shut to you.",
			"objectives": [{"kind": "kill", "faction": FactionDb.THE_ORDER, "n": 4}], "gives": [["sabre", 1]]},
		{"id": "ws_keys", "name": "The Keys of St Osyth", "window": "war_keys",
			"text": "Every door in that abbey answers to one ring of keys, and their quartermaster keeps it in his house by the stores. My lord would like to hold it.",
			"objectives": [{"kind": "hand", "item": "abbey_keys", "n": 1, "found": true}], "gives": [["turban_helm", 1], ["sacristy_key", 1]]},
		{"id": "ws_book", "name": "The Sacristan's Book", "window": "war_book",
			"text": "The thieves hid what they stole, but monks write everything down. The sacristan's book is locked in the sacristy beside their church, and I have given you its key off the ring. Bring me the book.",
			"objectives": [{"kind": "hand", "item": "sacristans_book", "n": 1, "found": true}], "gives": [["kaftan", 1]]},
		{"id": "ws_marshal", "name": "The Marshal", "window": "war_marshal",
			"text": "Their marshal goes out with the foragers himself, a hard old man in a white cloak. While he lives they will not break. Kill him.",
			"objectives": [{"kind": "kill_boss", "boss": "order_marshal", "n": 1}], "gives": [["round_shield", 1], ["tincture", 1]]},
		{"id": "ws_casket", "name": "The Casket", "window": "war_casket",
			"text": "The book names the place. Go and take what was stolen from the Sultan, and put it in my lord's own hands. The white brothers will come for it with all they have, and you will stand beside us when they do.",
			"objectives": [{"kind": "hand", "item": CASKET, "n": 1}], "gives": []},
	],
}

## What the side you helped gives you once the assault is beaten: its best man's kit (UnitKits).
const GEAR := {
	FactionDb.THE_ORDER: ["great_helm", "plate_harness", "plate_greaves", "heater_shield", "war_hammer"],
	FactionDb.MAMLUKS: ["turban_helm", "lamellar_coat", "mail_chausses", "buckler", "flanged_mace", "sabre"],
}


static func chain(side: String) -> Array:
	return CHAINS.get(side, [])


## The quest at this place in a side's chain, or {} past its end.
static func at(side: String, index: int) -> Dictionary:
	var quests := chain(side)
	return quests[index] if index >= 0 and index < quests.size() else {}


static func find(quest_id: String) -> Dictionary:
	for side in CHAINS:
		for q: Dictionary in CHAINS[side]:
			if q.id == quest_id:
				return q
	return {}


## The side a quest is done against: the other one.
static func against(side: String) -> String:
	return FactionDb.MAMLUKS if side == FactionDb.THE_ORDER else FactionDb.THE_ORDER


## Every item a war quest asks you to fetch from somewhere: the raid puts each where it lies.
static func fetched_items() -> Array[String]:
	var out: Array[String] = []
	for side in CHAINS:
		for q: Dictionary in CHAINS[side]:
			for o: Dictionary in q.objectives:
				if o.kind == "hand" and bool(o.get("found", false)) and not str(o.item) in out:
					out.append(str(o.item))
	return out
