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
##   hunted    its knights, and its men-at-arms in mail and helms (UnitKits.host_kit)
##   captains  the last stage
## The hunting parties and the named captain the last two stages once sent are gone: the Duke's
## men guard and walk the roads and hunt nobody (the user, 2026-12-07).

const KILL := 2.0
const KILL_ELITE := 4.0
const WITNESS := 4.0
const BREAK := 6.0
const FADE := 4.0              # off each quiet day
const DEATH_KEEPS := 0.5       # of it left when you fall
const STAGES := [["unknown", 0.0], ["armed", 15.0], ["watched", 35.0], ["hunted", 55.0], ["captains", 80.0]]
const POWER := 0.6             # the Host's weight on a map at full notice, over its usual
const FULL_NOTICE := 100.0

var level := 0.0
var breaks := 0                # times you left by a way out it held
var escapes := 0               # raids you lived through with its hunters after you

const RISING := {
	"armed": "The Host has begun asking after a deserter of the Grey Company. Its men up there go armed for trouble.",
	"watched": "Riders on the west road asking after a deserter in a grey cloak. The Host is watching for you.",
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


func power_bonus() -> float:
	return POWER * level / FULL_NOTICE


## What a raid did. kills: the Host's men you killed ({"unit", "rank"}); witnesses: its men who saw you
## and lived; broke_through: you left by a way out it held; hunted: its men were sent after you.
## Returns lines for the report.
func after_raid(kills: Array, witnesses: int, broke_through: bool, died: bool, hunted: bool) -> Array[String]:
	var before := stage_index()
	for k: Dictionary in kills:
		var share := float(k.get("share", 1.0))   # a co-op party's kills weigh their share (PartyScale)
		if FactionDb.is_elite(str(k.get("unit", ""))):
			level += KILL_ELITE * share
		else:
			level += KILL * share
	level += WITNESS * witnesses
	var lines: Array[String] = []
	if broke_through:
		level += BREAK
		breaks += 1
	if died:
		level *= DEATH_KEEPS
	elif hunted:
		escapes += 1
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


func to_dict() -> Dictionary:
	return {"level": level, "breaks": breaks, "escapes": escapes}


func load_from(d: Dictionary) -> void:
	level = clampf(SaveRead.number_at(d, "level"), 0.0, 100.0)
	breaks = maxi(0, SaveRead.whole_at(d, "breaks"))
	escapes = maxi(0, SaveRead.whole_at(d, "escapes"))
