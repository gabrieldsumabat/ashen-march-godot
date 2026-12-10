class_name HostNotice
extends RefCounted
## How well the Duke's Host knows you, 0..100, across the campaign. Every man of it you kill adds to
## it, and every man of it who saw you and lived to tell it. Each quiet day takes a little off, all
## the way back to nothing; each time you fall, half of it goes. It is told in stages (STAGES), in
## the morning's news and on the camp's pages, and it adds to the Host's weight on the map
## (CampaignDirector.presence_for_raid). What he sends in a raid no longer depends on it: his
## pressure starts fresh each raid, and his men guard and walk the roads and hunt nobody (the
## user, 2026-12-06 and 2026-12-07).

const KILL := 2.0
const KILL_ELITE := 4.0
const WITNESS := 4.0
const FADE := 4.0              # off each quiet day
const DEATH_KEEPS := 0.5       # of it left when you fall
const STAGES := [["unknown", 0.0], ["armed", 15.0], ["watched", 35.0], ["marked", 55.0]]
const POWER := 0.6             # the Host's weight on a map at full notice, over its usual
const FULL_NOTICE := 100.0

var level := 0.0

const RISING := {
	"armed": "The Host has begun asking after a deserter of the Grey Company. Its men up there go armed for trouble.",
	"watched": "Riders on the west road asking after a deserter in a grey cloak. The Host is watching for you.",
	"marked": "The Host knows your face now, and every man of it has been told what you look like.",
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
## and lived; died: you fell. Returns lines for the report.
func after_raid(kills: Array, witnesses: int, died: bool) -> Array[String]:
	var before := stage_index()
	for k: Dictionary in kills:
		var share := float(k.get("share", 1.0))   # a co-op party's kills weigh their share (PartyScale)
		if FactionDb.is_elite(str(k.get("unit", ""))):
			level += KILL_ELITE * share
		else:
			level += KILL * share
	level += WITNESS * witnesses
	var lines: Array[String] = []
	if died:
		level *= DEATH_KEEPS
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
	return {"level": level}


func load_from(d: Dictionary) -> void:
	level = clampf(SaveRead.number_at(d, "level"), 0.0, 100.0)
