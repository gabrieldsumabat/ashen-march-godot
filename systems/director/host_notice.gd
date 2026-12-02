class_name HostNotice
extends RefCounted
## How well the Duke's Host knows you, 0..100, across the campaign. Every man of it you kill adds to
## it, and every man of it who saw you and lived to tell it; leaving by a way out it holds adds to it
## and is counted. Each quiet day takes a little off, all the way back to nothing; each time you fall,
## half of it goes. The Host's power is measured by it (CampaignDirector.presence_for_raid), and it
## escalates in stages, each adding to the last:
##   armed     its squads come out, and its levies in jacks and coifs
##   watched   its patrols; its levies in padded coats and helms; it holds ways out against
##             you (gates_held)
##   hunted    its knights, and its men-at-arms in mail and helms (UnitKits.host_kit); once you have
##             broken through, a hunting party comes in after you (hunt_units), stronger for every
##             break and every raid you get away from it
##   captains  a named captain comes for you with his party (captain_units), harder each raid he fails

const KILL := 2.0
const KILL_ELITE := 4.0
const KILL_CAPTAIN := 10.0
const WITNESS := 4.0
const BREAK := 6.0
const FADE := 4.0              # off each quiet day
const DEATH_KEEPS := 0.5       # of it left when you fall
const STAGES := [["unknown", 0.0], ["armed", 15.0], ["watched", 35.0], ["hunted", 55.0], ["captains", 80.0]]
const WATCH_EVERY := 15.0      # past watched, one more way out held for each this much
const MAX_NAME_LENGTH := 40
const POWER := 0.6             # the Host's weight on a map at full notice, over its usual
const HUNT_MOST := 6
const HUNT_BASE: Array[String] = ["raider", "marauder", "levy"]
const HUNT_MORE_MARAUDERS_AT := 2   # breaks and escapes at which each addition to the hunting party comes
const HUNT_HALBERDIER_AT := 3        # (the halberdier takes the marauder's place)
const HUNT_KNIGHT_AT := 4
const HUNT_MORE_RAIDERS_AT := 5
const FULL_NOTICE := 100.0
const CAPTAIN_NAME_TRIES := 40
const CAPTAIN_MOST := 7

const FIRST := ["Aldo", "Bertram", "Corwin", "Drogo", "Everard", "Fulke", "Gerard", "Hamon", "Lambert", "Osbert",
	"Raoul", "Tancred", "Walter", "Rainald", "Hugo", "Baldric"]
const LAST := ["Vance", "Mallory", "Beaumont", "Courcy", "Ferrers", "Lacy", "Mortain", "Quincy", "Sable", "Tirel",
	"Warenne", "Stanbury", "Ashby", "Corbet", "Dacre", "Fenwick"]
const FIRST_CAPTAIN := "Ser Joss Harrow"

var level := 0.0
var breaks := 0                # times you left by a way out it held
var escapes := 0               # raids you lived through with its hunters after you
var captain := {}              # the captain sent for you: {"name", "wins"}; {} for none yet
var captains_fallen := 0
var used := {}                 # captains' names, never twice

const RISING := {
	"armed": "The Host has begun asking after a deserter of the Grey Company. Its men up there go armed for trouble.",
	"watched": "Riders at the ford asking after a deserter in a grey cloak. The Host is watching the ways out.",
	"hunted": "Hounds in the Host's camp, and a party with them that goes out after one man: you.",
	"captains": "The Duke has sent a captain after you by name.",
}


func stage() -> String:
	var out := "unknown"
	for s: Array in STAGES:
		if level >= float(s[1]):
			out = s[0]
	return out


func stage_index() -> int:
	return STAGES.map(func(s: Array) -> String: return s[0]).find(stage())


func at_least(stage_name: String) -> bool:
	return stage_index() >= STAGES.map(func(s: Array) -> String: return s[0]).find(stage_name)


## How many ways out it holds against you this raid.
func gates_held() -> int:
	if not at_least("watched"):
		return 0
	return 1 + int((level - float(STAGES[2][1])) / WATCH_EVERY)


## Whether a hunting party comes in after you: hunted, and you have broken through at least once.
func hunts() -> bool:
	return at_least("hunted") and breaks > 0


## The hunting party, stronger with every break and every raid you got away from it.
func hunt_units() -> Array[String]:
	var n := breaks + escapes
	var units: Array[String] = HUNT_BASE.duplicate()
	if n >= HUNT_MORE_MARAUDERS_AT:
		units.append("marauder")
	if n >= HUNT_HALBERDIER_AT:
		units[1] = "halberdier"
	if n >= HUNT_KNIGHT_AT:
		units.append("knight")
	if n >= HUNT_MORE_RAIDERS_AT:
		units.append("raider")
	return units.slice(0, HUNT_MOST)


## Whether a captain comes for you.
func captain_comes() -> bool:
	return at_least("captains")


## The captain of the moment, named if he has not been yet. dice: for his name.
func current_captain(dice: Dice) -> Dictionary:
	if captain.is_empty():
		captain = {"name": _new_name(dice), "wins": 0}
	return captain


## His party: a knight, picked men, more for each raid he has failed to take you, and more for each
## captain who fell before him.
func captain_units() -> Array[String]:
	var units: Array[String] = ["knight", "raider", "marauder", "marauder"]
	var more := int(captain.get("wins", 0)) + captains_fallen
	var extra: Array[String] = ["raider", "halberdier", "marauder"]
	for i in more:
		if units.size() >= CAPTAIN_MOST:
			break
		units.append(extra[i % extra.size()])
	return units


func power_bonus() -> float:
	return POWER * level / FULL_NOTICE


## What a raid did. kills: the Host's men you killed ({"unit", "rank"}); witnesses: its men who saw you
## and lived; broke_through: you left by a way out it held; hunted: its hunters or a captain were sent
## after you; captain_fell: you killed him. Returns lines for the report.
func after_raid(kills: Array, witnesses: int, broke_through: bool, died: bool, hunted: bool, captain_fell: bool) -> Array[String]:
	var before := stage_index()
	for k: Dictionary in kills:
		var share := float(k.get("share", 1.0))   # a co-op party's kills weigh their share (PartyScale)
		if str(k.get("rank", "")) == LeaderRank.CAPTAIN:
			level += KILL_CAPTAIN
		elif FactionDb.is_elite(str(k.get("unit", ""))):
			level += KILL_ELITE * share
		else:
			level += KILL * share
	level += WITNESS * witnesses
	var lines: Array[String] = []
	if broke_through:
		level += BREAK
		breaks += 1
	if captain_fell and not captain.is_empty():
		lines.append("%s is dead. The Host will send another, and he will have heard how." % captain.name)
		captain = {}
		captains_fallen += 1
	if died:
		level *= DEATH_KEEPS
	elif hunted:
		escapes += 1
		if not captain.is_empty():
			captain.wins = int(captain.wins) + 1
	level = clampf(level, 0.0, 100.0)
	lines.append_array(_stage_news(before))
	return lines


## A day passes. quiet: no man of the Host fell to you in the last raid. Returns lines.
func advance_day(quiet: bool) -> Array[String]:
	if not quiet:
		return []
	var before := stage_index()
	level = maxf(0.0, level - FADE)
	return _stage_news(before)


func _stage_news(before: int) -> Array[String]:
	var now := stage_index()
	if now > before:
		return [str(RISING[stage()])]
	if now < before:
		return ["The Host has stopped asking after you." if now == 0 else "The Host's interest in you is cooling."]
	return []


func _new_name(dice: Dice) -> String:
	if not used.has(FIRST_CAPTAIN):
		used[FIRST_CAPTAIN] = true
		return FIRST_CAPTAIN
	for i in CAPTAIN_NAME_TRIES:
		var n := "Ser %s %s" % [dice.pick(FIRST), dice.pick(LAST)]
		if not used.has(n):
			used[n] = true
			return n
	return "Ser %s %s" % [dice.pick(FIRST), dice.pick(LAST)]


func to_dict() -> Dictionary:
	return {"level": level, "breaks": breaks, "escapes": escapes, "captain": captain.duplicate(), "captains_fallen": captains_fallen, "used": used.keys()}


func load_from(d: Dictionary) -> void:
	level = clampf(SaveRead.number_at(d, "level"), 0.0, 100.0)
	breaks = maxi(0, SaveRead.whole_at(d, "breaks"))
	escapes = maxi(0, SaveRead.whole_at(d, "escapes"))
	var raw_captain := SaveRead.dict_at(d, "captain")
	captain = {}
	if str(raw_captain.get("name", "")) != "":
		captain = {"name": str(raw_captain.name).left(MAX_NAME_LENGTH), "wins": maxi(0, SaveRead.whole_at(raw_captain, "wins"))}
	captains_fallen = maxi(0, SaveRead.whole_at(d, "captains_fallen"))
	used = {}
	for n in SaveRead.array_at(d, "used"):
		used[str(n)] = true
