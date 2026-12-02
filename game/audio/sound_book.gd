class_name SoundBook
extends RefCounted
## Every sound the game makes. Most are made as the browser version's audio.js made them, rendered
## with Synth: tools/bake_sounds.gd renders VARIANTS of each into assets/sounds/<name>_<n>.wav.
## The rest are recorded (recorded()): footfalls, blows, cloth and coin, and men's voices (ACTORS).
## The game plays one of a sound's variants at random (Sounds).

const SURFACES := ["grass", "dirt", "stone", "wood", "mud", "water"]
## Footfalls that are made, not recorded: the splash of water, the suck of mud.
const MADE_STEPS := ["water", "mud"]
## What a man's harness sounds like over his footfalls.
const KITS := ["mail", "plate"]
const KENNEY := "res://assets/kenney/"
const VOICES := "res://assets/voices/"
## The few sounds a man makes that are still made, not recorded: no pack has them.
const MADE_VOICE_KINDS := ["cough", "sniff", "whistle"]
const MEN := 8         # men's voices: each enemy keeps one, by his number

## Who says what: the recorded voices (baked by tools/bake_voices.gd from assets/voices_src/).
## "warrior" is the one actor who speaks, John Carroll's Warrior Voice Pack; "yell1".."yell4" are
## the four men of HaelDB's pack, who only cry out. kind -> the source files of the actor's pack.
const ACTORS := {
	"warrior": {"pack": "warrior", "lines": {
		"effort": ["lightattack1", "lightattack2", "lightattack3", "attack1", "attack2", "attack3", "attack4", "hup1", "hup3", "hut2", "hut3", "hut4"],
		"taunt": ["heavyattack1", "heavyattack2", "heavyattack3", "heavyattack4"],
		"alert": ["angry1", "angry2", "angry3", "angry4", "here1", "here2"],
		"call": ["here1", "here2", "here3", "here4"],
		"oof": ["hit1", "hit2", "hit4", "hit5"],
		"pain": ["crit1", "crit2", "crit3", "bleeding2"],
		"death": ["death1", "death2", "death3", "death4"],
		"fear": ["whoa1", "whoa2", "whoa3", "no1", "no2", "no4"],
		"huh": ["inquisitive1", "inquisitive3", "inquisitive4", "surprised1", "surprised2", "surprised3"],
		"hmph": ["irritated1", "irritated2", "irritated3", "sceptical1", "sceptical3"],
		"mutter": ["amused1", "amused2", "amused4", "satisfied1", "satisfied3", "sceptical2"],
		"laugh": ["laugh1", "laugh2", "laugh4"],
		"sigh": ["tired1", "tired2"],
		"yawn": ["sleepy1", "sleepy2"],
		"thanks": ["thankful1", "thankful2", "thankful3"],
	}},
	"yell1": {"pack": "yells", "lines": {
		"effort": ["1yell1", "1yell9", "1yell15", "1yell16"],
		"oof": ["1yell2", "1yell6", "1yell7", "1yell14"],
		"pain": ["1yell4", "1yell5", "1yell11", "1yell8"],
		"death": ["1yell3", "1yell10", "1yell12", "1yell13"],
	}},
	"yell2": {"pack": "yells", "lines": {
		"effort": ["2yell1", "2yell10"],
		"oof": ["2yell1", "2yell10", "2yell7"],
		"pain": ["2yell2", "2yell7", "2yell9", "2yell11"],
		"death": ["2yell3", "2yell4", "2yell5", "2yell8", "2yell6"],
	}},
	"yell3": {"pack": "yells", "lines": {
		"effort": ["3grunt1", "3grunt4", "3grunt5", "3yell3"],
		"oof": ["3grunt2", "3grunt3", "3yell4"],
		"pain": ["3yell5", "3yell7", "3yell8", "3yell11", "3yell12"],
		"death": ["3yell1", "3yell2", "3yell6", "3yell9", "3yell10", "3yell16"],
	}},
	"yell4": {"pack": "yells", "lines": {
		"effort": ["yell12", "yell13", "yell7"],
		"oof": ["yell12", "yell13"],
		"pain": ["yell3", "yell7", "yell8"],
		"death": ["yell1", "yell2", "yell5", "yell10", "yell11"],
	}},
}
## What a man cries out with his own voice; the rest he says in the words of the actor who speaks.
const CRIES := ["effort", "oof", "pain", "death"]
## Each man: whose cries he has, at what pitch, and the pitch of his words. Played higher or lower
## the one actor makes several men.
const MEN_VOICES := [["warrior", 1.0, 1.0], ["warrior", 0.9, 0.9], ["warrior", 1.09, 1.09], ["warrior", 0.84, 0.84],
	["yell1", 1.0, 0.95], ["yell2", 1.0, 1.12], ["yell3", 1.0, 0.87], ["yell4", 1.0, 1.04]]
## A captain: deeper, and his roar is the heaviest taunt.
const BOSS_VOICES := [["warrior", 0.78, 0.78], ["yell3", 0.86, 0.8]]

## name -> [seconds of buffer, variants]
const SOUNDS := {
	"swing_light": [0.5, 4], "swing": [0.6, 4], "swing_heavy": [0.8, 4], "hit": [0.4, 4], "hitb": [0.4, 4], "mail": [0.4, 4],
	"clang": [0.8, 4], "parry": [1.3, 4], "thud": [0.3, 4], "crack": [0.3, 3], "bodyfall": [0.5, 3], "bodyfall_mail": [0.5, 2],
	"bodyfall_plate": [0.5, 2], "ui": [0.1, 2], "eat": [0.8, 2],
	"drink": [0.8, 2], "whet": [0.9, 2], "find": [0.1, 2], "bell": [3.3, 1], "horn": [2.8, 2], "crow": [1.4, 3], "owl": [1.5, 3],
	"thunder": [4.0, 2], "breath": [0.9, 3], "heart": [0.4, 2], "sting_out": [2.8, 1], "sting_dead": [2.8, 1], "sting_begin": [2.0, 1],
	"howl": [3.6, 3], "murmur": [0.12, 6],
	"bird": [1.2, 8], "cricket": [0.2, 2], "crackle": [0.08, 6],
	"tabor": [0.3, 2], "drone": [8.6, 1], "lute": [5.0, 4],
}

static var _recorded := {}


## Every name and its variant count, including steps and voices.
static func all() -> Dictionary:
	var out := SOUNDS.duplicate()
	for s in MADE_STEPS:
		out["step_" + s] = [0.35, 5]
	for k in KITS:
		out["rattle_" + k] = [0.2, 4]
	for m in MEN:
		for kind in MADE_VOICE_KINDS:
			out["man%d_%s" % [m, kind]] = [_voice_len(kind), 2]
	return out


## The recorded sounds, Kenney's CC0 Impact Sounds and RPG Audio (assets/kenney/):
## name -> {"files": [...], "db": the gain that brings it level with the rest}.
## A name here is played from these, not from the baked bank.
static func recorded() -> Dictionary:
	if _recorded.is_empty():
		_recorded = {
			"foot_grass": {"files": _files("impact/footstep_grass_%03d.ogg", [0, 1, 2, 3, 4]), "db": 0.0},
			"foot_stone": {"files": _files("impact/footstep_concrete_%03d.ogg", [0, 1, 2, 3, 4]), "db": -1.0},
			"foot_wood": {"files": _files("impact/footstep_wood_%03d.ogg", [0, 1, 2, 3, 4]), "db": -5.0},
			"foot_dirt": {"files": _files("rpg/footstep%02d.ogg", [0, 1, 3, 6, 7]), "db": -6.0},
			"foot_snow": {"files": _files("impact/footstep_snow_%03d.ogg", [0, 1, 2, 3, 4]), "db": -5.0},
			"punch": {"files": _files("impact/impactPunch_heavy_%03d.ogg", [0, 1, 2, 3, 4]) + _files("impact/impactPunch_medium_%03d.ogg", [0, 1, 2, 3, 4]), "db": -6.0},
			"metal_hit": {"files": _files("impact/impactMetal_heavy_%03d.ogg", [0, 1, 2, 3, 4]), "db": 0.0},
			"metal_ring": {"files": _files("impact/impactMetal_medium_%03d.ogg", [0, 1, 2, 3, 4]), "db": 0.0},
			"mail_hit": {"files": _files("impact/impactMetal_light_%03d.ogg", [0, 1, 2, 3, 4]), "db": -3.0},
			"wood_hit": {"files": _files("impact/impactWood_heavy_%03d.ogg", [0, 1, 2, 3, 4]), "db": -3.0},
			"fall": {"files": _files("impact/impactSoft_heavy_%03d.ogg", [0, 1, 2, 3, 4]), "db": -5.0},
			"thump": {"files": _files("impact/impactSoft_medium_%03d.ogg", [0, 1, 2, 3, 4]), "db": -3.0},
			"cloth": {"files": _files("rpg/%s.ogg", ["cloth1", "cloth2", "clothBelt"]), "db": 2.0},
			"rummage": {"files": _files("rpg/%s.ogg", ["cloth2", "cloth3", "clothBelt", "clothBelt2"]), "db": 4.0},
			"rope_cut": {"files": _files("rpg/%s.ogg", ["knifeSlice", "knifeSlice2"]), "db": -3.0},
			"coin": {"files": _files("rpg/%s.ogg", ["handleCoins"]), "db": -2.0},
			"lock": {"files": _files("rpg/%s.ogg", ["metalLatch"]), "db": -2.0},
			"open": {"files": _files("rpg/creak%d.ogg", [1, 2, 3]), "db": -2.0},
			"creak": {"files": _files("rpg/creak%d.ogg", [1, 2, 3]), "db": -4.0},
			"pack": {"files": _files("rpg/%s.ogg", ["dropLeather"]), "db": -8.0},
		}
		for actor: String in ACTORS:
			var pack: String = ACTORS[actor].pack
			for kind: String in ACTORS[actor].lines:
				var files: Array = []
				for line: String in ACTORS[actor].lines[kind]:
					files.append(VOICES + "%s/%s.wav" % [pack, line])
				_recorded["v_%s_%s" % [actor, kind]] = {"files": files, "db": 0.0}
	return _recorded


static func _files(pattern: String, each: Array) -> Array:
	var out: Array = []
	for e in each:
		out.append(KENNEY + pattern % e)
	return out


## The source files tools/bake_voices.gd makes copies of: pack -> its lines that are used.
static func voice_sources() -> Dictionary:
	var out := {}
	for actor: String in ACTORS:
		var pack: String = ACTORS[actor].pack
		if not out.has(pack):
			out[pack] = []
		for kind: String in ACTORS[actor].lines:
			for line: String in ACTORS[actor].lines[kind]:
				if not out[pack].has(line):
					out[pack].append(line)
	return out


## What a man (0..MEN-1, kept by his number) says for a kind of cry, and at what pitch:
## {"name": a bank name, "pitch"}. His cries are his own voice's; his words are the actor who
## speaks, at his own pitch; a cough or a whistle is made. A captain's roar is his heaviest taunt.
static func voice_line(man: int, kind: String, boss := false) -> Dictionary:
	var who: Array = BOSS_VOICES[posmod(man, BOSS_VOICES.size())] if boss else MEN_VOICES[posmod(man, MEN)]
	if kind == "roar":
		kind = "taunt"
	var actor: String = who[0]
	if CRIES.has(kind) and ACTORS[actor].lines.has(kind):
		return {"name": "v_%s_%s" % [actor, kind], "pitch": float(who[1])}
	if ACTORS.warrior.lines.has(kind):
		return {"name": "v_warrior_" + kind, "pitch": float(who[2])}
	return {"name": "man%d_%s" % [posmod(man, MEN), kind], "pitch": 1.0}


static func _voice_len(kind: String) -> float:
	return {"death": 2.3, "mutter": 1.9, "hum": 3.2, "whistle": 3.4, "yawn": 1.5, "laugh": 1.1, "roar": 1.3, "alert": 1.5}.get(kind, 0.9)


static func render(name: String, variant: int) -> AudioStreamWAV:
	var spec: Array = all()[name]
	var s := Synth.new(float(spec[0]), hash([name, variant]))
	if name.begins_with("step_"):
		SoundRecipes.step(s, name.substr(5))
	elif name.begins_with("rattle_"):
		SoundRecipes.rattle(s, 0.0, 1.0, name.substr(7))
		return s.stream(0.8 / s.peak())
	elif name.begins_with("man"):
		var number := int(name.substr(3, 1))
		var kind := name.substr(name.find("_") + 1)
		Voice.sing(s, Voice.plan(s, kind), Voice.who("man", number * 0.137 + 0.05), 1.0)
	else:
		SoundRecipes.make(s, name)
	var p := s.peak()
	return s.stream(0.9 / p if p > 0.9 else 1.0)
