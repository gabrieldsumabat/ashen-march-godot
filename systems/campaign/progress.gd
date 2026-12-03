class_name Progress
extends RefCounted
## You, as you grow: a level from what you have done (experience: men killed, raids lived through,
## quests, building, captives freed), one talent point a level for the tree (TalentDb); and ten
## skills grown by use, as the browser version had them (vigor, might, hardiness, fieldcraft,
## scavenging, leechcraft, guard and the three weapon families). All they give is one dictionary of
## figures, mods(), that a raid hands to you.

const MOST_LEVEL := 30
const SKILL_MOST := 20
const KILL_XP := {"levy": 10, "thrall": 15, "marauder": 15, "raider": 30, "halberdier": 30, "knight": 50,
	"bandit_levy": 10, "bandit_thrall": 12, "bandit_marauder": 15, "bandit_raider": 25, "bandit_lieutenant": 40, "bandit_boss": 60,
	"order_man_at_arms": 30, "order_halberdier": 30, "order_knight": 60, "halqa": 25, "royal_mamluk": 60}
const LEADER_XP := {LeaderRank.LIEUTENANT: 80, LeaderRank.BOSS: 150, LeaderRank.CAPTAIN: 150}
const HOME_XP := 60
const QUEST_XP := 80
const BUILT_XP := 120
const FREED_XP := 40
const RETRAIN_PER_LEVEL := 40

## id -> [name, what grows it, what each level gives]
const SKILLS := {
	"vigor": ["Vigor", "Running, dodging and hard fighting.", "+0.75 breath and 2% quicker breath back"],
	"might": ["Might", "Wounds dealt and weight carried.", "+1.2% harm and 1 kg more before your load slows you"],
	"hardiness": ["Hardiness", "Being hurt, and living through it.", "+1% health in every part, bleeding 1.5% slower"],
	"fieldcraft": ["Fieldcraft", "Moving unseen near men who would kill you, and striking them unawares.", "seen from 2% closer, footfalls 2% quieter"],
	"scavenging": ["Scavenging", "Searching bodies, chests and corners.", "a 1.5% better chance of turning up something more where you search first"],
	"leechcraft": ["Leechcraft", "Binding wounds.", "treat 3% faster, mend 2% more"],
	"guard": ["Guard", "Blows caught, and blows turned aside.", "blocks cost 2% less breath, the parry window 5 ms longer"],
	"blades": ["Blades", "Knives and swords.", "blows 1.2% quicker and 1.2% less tiring"],
	"hafted": ["Hafted", "Axes, maces and clubs.", "blows 1.2% quicker and 1.2% less tiring"],
	"pole": ["Polearms", "Spears, staves, bills and poleaxes.", "blows 1.2% quicker and 1.2% less tiring"],
}
## a moveset (Weapons.ALL) -> the skill its blows train
const FAMILY := {"sword": "blades", "knife": "blades", "greatsword": "blades", "estoc": "blades",
	"axe": "hafted", "mace": "hafted", "spear": "pole", "staff": "pole", "polearm": "pole"}

var xp := 0
var level := 1
var skills := {}               # id -> points
var talents := {}              # talent id -> rank


static func xp_need(at_level: int) -> int:
	return 400 + 220 * (at_level - 1)


## Experience; returns lines for each level gained.
func add_xp(n: int) -> Array[String]:
	var lines: Array[String] = []
	if level >= MOST_LEVEL:
		return lines
	xp += maxi(0, n)
	while level < MOST_LEVEL and xp >= xp_need(level):
		xp -= xp_need(level)
		level += 1
		lines.append("You have learned something from it all: you are level %d, with a talent to choose." % level)
	if level >= MOST_LEVEL:
		xp = 0
	return lines


static func skill_need(at_level: int) -> int:
	return 15 * at_level * (at_level + 1)


func skill_level(id: String) -> int:
	var p := float(skills.get(id, 0.0))
	return mini(SKILL_MOST, int(floor((-1.0 + sqrt(1.0 + 4.0 * p / 15.0)) / 2.0)))


## Points into a skill by use; returns the line if it went up a level, else "".
func add_skill(id: String, pts: float) -> String:
	if not SKILLS.has(id) or pts <= 0.0:
		return ""
	var before := skill_level(id)
	skills[id] = float(skills.get(id, 0.0)) + pts
	var after := skill_level(id)
	return "%s is now %d." % [SKILLS[id][0], after] if after > before else ""


# ------------------------------------------------------------------ talents

func spent() -> int:
	var n := 0
	for id in talents:
		n += int(talents[id])
	return n


func points_free() -> int:
	return maxi(0, (level - 1) - spent())


func spent_in(path: String) -> int:
	var n := 0
	for id in talents:
		if TalentDb.path_of(id) == path:
			n += int(talents[id])
	return n


func rank(id: String) -> int:
	return int(talents.get(id, 0))


## Why a talent cannot be taken now ("" if it can).
func why_not(id: String) -> String:
	var t := TalentDb.talent(id)
	if t.is_empty():
		return "No such talent."
	if rank(id) >= int(t.ranks):
		return "You have all of it."
	var need := int(TalentDb.TIER_AT[int(t.tier) - 1])
	if spent_in(TalentDb.path_of(id)) < need:
		return "Spend %d points in %s first." % [need, TalentDb.PATHS[TalentDb.path_of(id)].name]
	if points_free() <= 0:
		return "No talent points to spend: they come with each level."
	return ""


func take(id: String) -> bool:
	if why_not(id) != "":
		return false
	talents[id] = rank(id) + 1
	return true


func retrain_cost() -> int:
	return RETRAIN_PER_LEVEL * level


## Sergeant Brand drills the habits out of you: every point back to spend again.
func retrain() -> void:
	talents = {}


# ------------------------------------------------------------------ what it all gives

## Every figure your skills and talents change; neutral when you have nothing.
func mods() -> Dictionary:
	var m := {
		"breath": 0.75 * skill_level("vigor"), "breath_back": 1.0 + 0.02 * skill_level("vigor"),
		"harm": 1.0 + 0.012 * skill_level("might"), "free_kg": float(skill_level("might")),
		"health": 1.0 + 0.01 * skill_level("hardiness"), "bleed": 1.0 - 0.015 * skill_level("hardiness"),
		"seen": 1.0 - 0.02 * skill_level("fieldcraft"), "heard": 1.0 - 0.02 * skill_level("fieldcraft"),
		"seen_crouched": 1.0, "find": 0.015 * skill_level("scavenging"),
		"treat": 1.0 - 0.03 * skill_level("leechcraft"), "mend": 1.0 + 0.02 * skill_level("leechcraft"),
		"guard_cost": 1.0 - 0.02 * skill_level("guard"), "shield_cost": 1.0, "parry": 0.005 * skill_level("guard"),
		"light_speed": 1.0, "heavy_harm": 1.0, "riposte": 0.0, "rocked": 1.0, "shoulder": false, "cleave": 0,
		"hunger": 1.0, "second_wind": false, "hard_to_kill": false, "run": 1.0, "backstab": 0.0,
		"horn_delay": 0.0, "ghost": false, "swing": {}, "swing_breath": {},
	}
	for fam in ["blades", "hafted", "pole"]:
		m.swing[fam] = 1.0 - 0.012 * skill_level(fam)
		m.swing_breath[fam] = 1.0 - 0.012 * skill_level(fam)
	for id in talents:
		var t := TalentDb.talent(id)
		if t.is_empty():
			continue
		var amount := float(t.per) * int(talents[id])
		var key := str(t.mod)
		match key:
			"breath", "free_kg", "riposte", "backstab", "horn_delay", "find":
				m[key] = float(m[key]) + amount
			"health", "heavy_harm", "run":
				m[key] = float(m[key]) + amount
			"light_speed", "shield_cost", "rocked", "treat", "hunger", "heard", "seen_crouched":
				m[key] = float(m[key]) - amount
			"cleave":
				m[key] = int(m[key]) + int(amount)
			"shoulder", "second_wind", "hard_to_kill", "ghost":
				m[key] = true
	for k in ["treat", "heard", "seen", "seen_crouched", "light_speed", "shield_cost", "rocked", "hunger"]:
		m[k] = maxf(0.25, float(m[k]))
	return m


# ------------------------------------------------------------------ after a raid

## What a raid taught you: experience for the men you killed and for coming home (RaidResult.kills,
## outcome, freed), and the skills you used (RaidResult.gains). Returns lines for the report.
func after_raid(result: RaidResult) -> Array[String]:
	var lines: Array[String] = []
	var gained := 0
	for k: Dictionary in result.kills:
		gained += int(KILL_XP.get(str(k.get("unit", "")), 15))
	for e: Dictionary in result.chronicle:
		if e.kind == "death" and e.get("by", "") == "player":
			gained += int(LEADER_XP.get(str(e.get("rank", "")), 0))
	if result.outcome == RaidOutcome.EXTRACTED:
		gained += HOME_XP + FREED_XP * result.freed.size()
	for id in result.gains:
		var up := add_skill(id, float(result.gains[id]))
		if up != "":
			lines.append(up)
	lines.append_array(add_xp(gained))
	return lines


func to_dict() -> Dictionary:
	return {"xp": xp, "level": level, "skills": skills.duplicate(), "talents": talents.duplicate()}


func load_from(d: Dictionary) -> void:
	xp = maxi(0, SaveRead.whole_at(d, "xp"))
	level = clampi(SaveRead.whole_at(d, "level", 1), 1, MOST_LEVEL)
	skills = {}
	var raw_skills := SaveRead.dict_at(d, "skills")
	for k in raw_skills:
		if SKILLS.has(str(k)):
			skills[str(k)] = maxf(0.0, SaveRead.number(raw_skills[k]))
	talents = {}
	var raw_talents := SaveRead.dict_at(d, "talents")
	for k in raw_talents:
		var t := TalentDb.talent(str(k))
		if not t.is_empty():
			talents[str(k)] = clampi(SaveRead.whole(raw_talents[k]), 0, int(t.ranks))
