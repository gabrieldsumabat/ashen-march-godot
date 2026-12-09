class_name HolyWar
extends RefCounted
## The war between the Order of the White Hart and the Sultan's men, as far as you have taken it.
## Each side keeps a base on the map (the abbey, the Sultan's camp) with a man who gives its quests
## (WarQuests), one after another, taken from him and handed in to him there, in a raid.
##   - Both sides are open to you until you take one's kill quest: from then on that side is yours
##     and the other your enemy, for good. Strike a side's men before that and it turns on you the
##     same; Brother Anselm can mend that once a side, for a blood price.
##   - The casket is on the map only while its quest is in your hand and it is not in your keeping.
##   - Handing it to your side's commander brings the other side's whole strength against that
##     base, once. After that raid the other side is gone from the map.
##   - Your side then gives you its best man's kit and waits until you agree to go up against the
##     castle with it; after that raid it is gone too, and the war is over.

const OPEN := "open"           # they let you in and their man deals with you
const YOURS := "yours"         # the side you chose
const ENEMY := "enemy"         # their men set on you on sight; their man will not deal with you
const GONE := "gone"           # they have left the map
const SIDES := FactionDb.CHURCH_SIDES
const HIDING_PLACES := ["hermit", "church", "lime_kiln", "tithe_barn"]   # zones the casket may lie in
const BLOOD_PRICE := 150       # silver, to mend a brawl through Brother Anselm
## What each stance means for you, in a few words (the camp says it).
const SAYS := {OPEN: "they let you in, and their man will deal with you", YOURS: "you are theirs, and their men fight at your side",
	ENEMY: "their men set on you on sight", GONE: "gone from the March"}
const MEN := {FactionDb.THE_ORDER: "the Order's quartermaster", FactionDb.MAMLUKS: "the Emir's dragoman"}
const BASES := {FactionDb.THE_ORDER: "St Osyth's Abbey", FactionDb.MAMLUKS: "the Sultan's camp"}
const CASTLE_AGREED := "agreed"
const CASTLE_DONE := "done"

var side := ""                           # the side whose kill quest you took
var brawled: Array[String] = []          # sides you struck before you chose
var mended: Array[String] = []           # sides whose brawl Brother Anselm has already mended
var next := {FactionDb.THE_ORDER: 0, FactionDb.MAMLUKS: 0}        # where you are in each chain
var taken := {FactionDb.THE_ORDER: false, FactionDb.MAMLUKS: false}   # that quest is in your hand
var kills := {FactionDb.THE_ORDER: 0, FactionDb.MAMLUKS: 0}       # toward its kills
var deeds := {FactionDb.THE_ORDER: [], FactionDb.MAMLUKS: []}     # its other objectives done ("burn:x", "boss:y")
var hiding_place := ""                   # the zone the casket lies in, this campaign
var casket_with := ""                    # the side whose commander has it
var assault_fought := false              # the other side came for it, once
var rewarded := false                    # your side's kit has been given
var castle := ""                         # "", CASTLE_AGREED (this raid), CASTLE_DONE
var gone: Array[String] = []             # sides that have left the map
var fallen: Array[String] = []           # commanders killed (FactionDb.BOSSES): a lesser man leads in his place
var fired: Array[String] = []            # things burnt for good (the Sultan's store tent)


## Where the casket was hidden, chosen once for a campaign.
func setup(dice: Dice) -> void:
	hiding_place = str(dice.pick(HIDING_PLACES))


static func rival(of_side: String) -> String:
	return WarQuests.against(of_side)


static func name_of(of_side: String) -> String:
	return "the Order" if of_side == FactionDb.THE_ORDER else "the Sultan's men"


## How a side stands to you: OPEN, YOURS, ENEMY or GONE.
func stance(of_side: String) -> String:
	if of_side in gone:
		return GONE
	if side != "":
		return YOURS if of_side == side else ENEMY
	return ENEMY if of_side in brawled else OPEN


## Whether a side's man will deal with you: its quests and its goods.
func deals(of_side: String) -> bool:
	return stance(of_side) in [OPEN, YOURS]


## The sides still on the map.
func here() -> Array[String]:
	var out: Array[String] = []
	for s: String in SIDES:
		if not s in gone:
			out.append(s)
	return out


## Both sides have left: the abbey is the bandits' and the Bandit King's time has come.
func over() -> bool:
	return here().is_empty()


## The quest a side's man has for you now: the one in your hand, or the next he offers. {} once
## the chain is done, or if he will not deal with you.
func quest(of_side: String) -> Dictionary:
	return WarQuests.at(of_side, int(next[of_side])) if deals(of_side) else {}


## Where things stand with a side's man, for Brother Anselm to say.
func errand_text(of_side: String) -> String:
	if stance(of_side) == GONE:
		return ""
	if not deals(of_side):
		return "%s will not deal with you." % Wording.sentence(MEN[of_side])
	if owes_gear() and of_side == casket_with:
		return "Their commander has something for you at %s." % BASES[of_side]
	if castle_offered() and of_side == casket_with:
		return "Their commander waits at %s for your word, to go up against the castle with you." % BASES[of_side]
	var q := quest(of_side)
	if q.is_empty():
		return "%s has nothing more to ask of you." % Wording.sentence(MEN[of_side])
	if has_taken(of_side):
		return "In your hand from %s: %s. It is handed in to him at %s." % [MEN[of_side], q.name, BASES[of_side]]
	return "%s has work for you at %s." % [Wording.sentence(MEN[of_side]), BASES[of_side]]


func has_taken(of_side: String) -> bool:
	return bool(taken[of_side]) and not quest(of_side).is_empty()


## Whether taking a side's next quest would make the other your enemy (its kill quest, not yet taken
## by you for either side).
func chooses(of_side: String) -> bool:
	return side == "" and int(next[of_side]) == WarQuests.KILL_QUEST


## You take a side's quest from its man. The kill quest chooses your side. False if he has none.
func take(of_side: String) -> bool:
	if quest(of_side).is_empty() or bool(taken[of_side]):
		return false
	if chooses(of_side):
		side = of_side
		brawled.clear()
	taken[of_side] = true
	kills[of_side] = 0
	deeds[of_side] = []
	return true


## You are this far into a side's quests, the one at this place in your hand: every one before it
## taken and handed in (tests, and a raid run on its own).
func skip_to(of_side: String, index: int) -> void:
	for i in index:
		take(of_side)
		hand_in(of_side)
	take(of_side)


## What the quests in your hand ask of one kind ("hand", "kill", "kill_boss", "burn", "food"):
## each [side, objective].
func in_hand(kind: String) -> Array:
	var out := []
	for s: String in SIDES:
		if has_taken(s):
			for o: Dictionary in quest(s).objectives:
				if o.kind == kind:
					out.append([s, o])
	return out


## A man fell to you or yours in a raid: it counts toward any quest in your hand that wants him
## dead, by his side or by his name (a boss).
func killed(faction: String, boss := "") -> void:
	for asked: Array in in_hand("kill"):
		if str(asked[1].get("faction", "")) == faction:
			kills[asked[0]] = int(kills[asked[0]]) + 1
	for asked: Array in in_hand("kill_boss"):
		if boss != "" and str(asked[1].boss) == boss:
			_did(asked[0], "boss:" + boss)


## A commander is dead, by anyone's hand: he does not come back.
func fell(boss: String) -> void:
	if not boss in fallen:
		fallen.append(boss)


## A thing in a base was set alight: it stays burnt, and it counts for a quest that asked for it.
func burned(place: String) -> void:
	if not place in fired:
		fired.append(place)
	for asked: Array in in_hand("burn"):
		if str(asked[1].place) == place:
			_did(asked[0], "burn:" + place)


func _did(of_side: String, deed: String) -> void:
	if not deed in deeds[of_side]:
		(deeds[of_side] as Array).append(deed)


## How far one objective of the quest in your hand has got, out of what it asks: [done, of].
## What you carry is counted for the things to be handed over: carried {item id: how many},
## found {item id: how many of those were found this raid}, portions of food in your pack.
func progress(of_side: String, objective: Dictionary, carried: Dictionary, found: Dictionary, portions: int) -> Array[int]:
	var of := int(objective.get("n", 1))
	var done := 0
	match str(objective.kind):
		"kill":
			done = int(kills[of_side])
		"kill_boss":
			done = 1 if ("boss:" + str(objective.boss)) in deeds[of_side] else 0
		"burn":
			done = 1 if ("burn:" + str(objective.place)) in deeds[of_side] else 0
		"food":
			done = portions
		"hand":
			var from: Dictionary = found if bool(objective.get("found", false)) else carried
			done = int(from.get(str(objective.item), 0))
	return [mini(done, of), of]


## Whether the quest in your hand is done and can be handed in, given what you carry.
func ready(of_side: String, carried: Dictionary, found: Dictionary, portions: int) -> bool:
	if not has_taken(of_side):
		return false
	for o: Dictionary in quest(of_side).objectives:
		var p := progress(of_side, o, carried, found, portions)
		if p[0] < p[1]:
			return false
	return true


## What the quest in your hand takes out of your pack when it is handed in: {item id: n}, and
## "food": portions. The raid takes them (it knows the pack), then calls hand_in.
func takes(of_side: String) -> Dictionary:
	var out := {}
	for o: Dictionary in quest(of_side).objectives:
		if o.kind == "hand":
			out[str(o.item)] = int(o.get("n", 1))
		elif o.kind == "food":
			out["food"] = int(o.n)
	return out


## You hand the quest in to its man: he pays you ("gives", [[item, n]]) and has the next for you.
## The casket handed in ("casket") brings the other side against this base at once.
func hand_in(of_side: String) -> Dictionary:
	var q := quest(of_side)
	var was_casket := int(next[of_side]) == WarQuests.CASKET_QUEST
	next[of_side] = int(next[of_side]) + 1
	taken[of_side] = false
	kills[of_side] = 0
	deeds[of_side] = []
	if was_casket:
		casket_with = of_side
	return {"gives": q.get("gives", []), "casket": was_casket}


## Whether the casket is abroad: its quest in your hand, and no commander holding it yet. The raid
## lays it in its hiding place unless you already keep it (your pack or the cellar).
func casket_sought() -> bool:
	return side != "" and casket_with == "" and bool(taken[side]) and int(next[side]) == WarQuests.CASKET_QUEST


## Whether the other side has yet to come for the casket: it does so once, in the raid it is handed in.
func assault_due() -> bool:
	return casket_with != "" and not assault_fought


## The other side came for the casket and the fight is over, however it went: it does not come again.
func assault_over() -> void:
	if casket_with != "":
		assault_fought = true


## Whether your side's commander owes you its kit: the assault is behind you and he has not given it.
func owes_gear() -> bool:
	return casket_with != "" and assault_fought and not rewarded and stance(casket_with) == YOURS


## He gives it: the items of the set.
func give_gear() -> Array:
	rewarded = true
	return WarQuests.GEAR.get(casket_with, [])


## Whether your side's commander is offering to go up against the castle with you: from the raid
## after the assault, once the other side has gone.
func castle_offered() -> bool:
	return rewarded and castle == "" and stance(casket_with) == YOURS and rival(casket_with) in gone


## You take the offer: his whole strength comes with you this raid, and the Duke's men are its enemies.
func agree_to_castle() -> bool:
	if not castle_offered():
		return false
	castle = CASTLE_AGREED
	return true


## Whether your side marches on the castle with you in this raid.
func marching_on_castle() -> bool:
	return castle == CASTLE_AGREED


## Whether the Duke's men and this side are at each other's throats.
func at_war_with_duke(of_side: String) -> bool:
	return castle == CASTLE_AGREED and of_side == casket_with


## You struck a side's men before choosing: it turns on you.
func struck(of_side: String) -> void:
	if side == "" and not of_side in brawled and not of_side in gone:
		brawled.append(of_side)


## Whether Brother Anselm can still mend a side's quarrel with you: a brawl, not yet mended once.
func can_mend(of_side: String) -> bool:
	return side == "" and of_side in brawled and not of_side in mended


func mend(of_side: String) -> bool:
	if not can_mend(of_side):
		return false
	brawled.erase(of_side)
	mended.append(of_side)
	return true


## A raid is over, however it ended. The assault is fought once, whether you saw its end or not, and
## the side that lost the casket is gone by the next raid; so is your own, once it has been up
## against the castle with you. Returns news for the camp.
func after_raid() -> Array[String]:
	var news: Array[String] = []
	if casket_with != "" and not assault_fought:
		assault_fought = true
	if casket_with != "" and not rival(casket_with) in gone:
		gone.append(rival(casket_with))
		news.append("%s are gone from the March. %s." % [Wording.sentence(name_of(rival(casket_with))), _parting(rival(casket_with))])
	if castle == CASTLE_AGREED:
		castle = CASTLE_DONE
		gone.append(casket_with)
		news.append("%s have left the March, the casket with them. The abbey stands empty, and it will not stand empty long." % Wording.sentence(name_of(casket_with)))
	return news


static func _parting(of_side: String) -> String:
	if of_side == FactionDb.MAMLUKS:
		return "Their camp on the heath is struck: a ditch, cold fires, and what they could not carry"
	return "The white brothers went out by the heath road in the night, behind what they came to guard"


func to_dict() -> Dictionary:
	return {"side": side, "brawled": brawled.duplicate(), "mended": mended.duplicate(), "next": next.duplicate(),
		"taken": taken.duplicate(), "kills": kills.duplicate(), "deeds": deeds.duplicate(true), "hiding_place": hiding_place,
		"casket_with": casket_with, "assault_fought": assault_fought, "rewarded": rewarded, "castle": castle, "gone": gone.duplicate(),
		"fallen": fallen.duplicate(), "fired": fired.duplicate()}


func load_from(d: Dictionary) -> void:
	side = _side(d.get("side", ""))
	brawled = _sides(SaveRead.array_at(d, "brawled"))
	mended = _sides(SaveRead.array_at(d, "mended"))
	gone = _sides(SaveRead.array_at(d, "gone"))
	fallen.assign(SaveRead.array_at(d, "fallen").map(func(v: Variant) -> String: return str(v)).filter(func(b: String) -> bool: return FactionDb.BOSSES.has(b)))
	fired.assign(SaveRead.array_at(d, "fired").map(func(v: Variant) -> String: return str(v)))
	var raw_deeds := SaveRead.dict_at(d, "deeds")
	for s: String in SIDES:
		next[s] = clampi(SaveRead.whole_at(SaveRead.dict_at(d, "next"), s), 0, WarQuests.chain(s).size())
		taken[s] = SaveRead.flag_at(SaveRead.dict_at(d, "taken"), s)
		kills[s] = maxi(0, SaveRead.whole_at(SaveRead.dict_at(d, "kills"), s))
		deeds[s] = SaveRead.array_at(raw_deeds, s).map(func(v: Variant) -> String: return str(v))
	var place := str(d.get("hiding_place", ""))
	hiding_place = place if place in HIDING_PLACES else HIDING_PLACES[0]
	casket_with = _side(d.get("casket_with", ""))
	assault_fought = SaveRead.flag_at(d, "assault_fought")
	rewarded = SaveRead.flag_at(d, "rewarded")
	var raw_castle := str(d.get("castle", ""))
	castle = raw_castle if raw_castle in [CASTLE_AGREED, CASTLE_DONE] else ""


static func _side(v: Variant) -> String:
	return str(v) if str(v) in SIDES else ""


static func _sides(raw: Array) -> Array[String]:
	var out: Array[String] = []
	for v in raw:
		if str(v) in SIDES and not str(v) in out:
			out.append(str(v))
	return out
