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
const SPEECH_DB := 4.0   # the spoken lines (SpeechBook), shouted across a yard: over the cries and steps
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


static var _recorded := {}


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
		for v: Dictionary in SpeechBook.VOICES:
			for kind: String in SpeechBook.LINES:
				for key: String in SpeechBook.keys(kind):
					_recorded[SpeechBook.sound(str(v.id), kind, key)] = {"files": [SpeechBook.file(str(v.id), kind, key)], "db": SPEECH_DB}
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
		_step(s, name.substr(5))
	elif name.begins_with("rattle_"):
		_rattle(s, 0.0, 1.0, name.substr(7))
		return s.stream(0.8 / s.peak())
	elif name.begins_with("man"):
		var number := int(name.substr(3, 1))
		var kind := name.substr(name.find("_") + 1)
		Voice.sing(s, Voice.plan(s, kind), Voice.who("man", number * 0.137 + 0.05), 1.0)
	else:
		_sound(s, name)
	var p := s.peak()
	return s.stream(0.9 / p if p > 0.9 else 1.0)


# ------------------------------------------------------------------ sounds

static func _rattle(s: Synth, at: float, v: float, kit: String) -> void:
	if kit == "mail":
		for i in 3:
			s.ring(at + s.rnd(0, 0.05), 0.07, s.rnd(4200, 7800), [[1, 1, 1]], 0.014 * v)
		s.nz(at, 0.05, 8000, 5000, 0.05 * v, "highpass")
	elif kit == "plate":
		s.ring(at + s.rnd(0, 0.02), 0.13, s.rnd(900, 1500), [[1, 1, 1], [1.5, 0.6, 0.7], [2.3, 0.4, 0.5]], 0.028 * v)
		s.nz(at + 0.01, 0.03, 3000, 1200, 0.07 * v, "bandpass", 2)


## A made footfall: the ground underfoot, where no recording fits it.
static func _step(s: Synth, surf: String) -> void:
	var v := 1.0
	match surf:
		"water":
			s.nz(0, 0.16, 1900, 420, 0.22 * v, "bandpass", 0.8, 0.012)
			s.nz(0.05, 0.2, 900, 300, 0.12 * v, "bandpass", 1.2, 0.03)
			s.tn(0, 0.06, 220, 90, 0.1 * v)
		"stone":
			s.nz(0, 0.035, 2400, 700, 0.2 * v, "bandpass", 1.5)
			s.tn(0, 0.05, 150, 70, 0.2 * v)
			s.nz(0.02, 0.05, 700, 200, 0.1 * v)
		"wood":
			s.tn(0, 0.09, s.rnd(95, 125), 60, 0.3 * v)
			s.nz(0, 0.05, 800, 250, 0.16 * v)
			if s.rng.randf() < 0.3:
				s.tn(0.03, 0.18, s.rnd(70, 95), s.rnd(60, 80), 0.12 * v, "sawtooth", 0.05, s.rnd(700, 1100), 9)
		"grass":
			s.nz(0, 0.09, 3200, 1400, 0.11 * v, "bandpass", 0.7, 0.02)
			s.nz(0, 0.06, 300, 110, 0.16 * v)
		"mud":
			s.nz(0, 0.1, 500, 140, 0.24 * v, "lowpass", 2)
			s.nz(0.06, 0.09, 1300, 500, 0.09 * v, "bandpass", 3, 0.03)
		_:
			s.nz(0, 0.06, 420, 110, 0.22 * v)
			s.nz(0, 0.04, 1900, 900, 0.05 * v, "bandpass", 1)


static func _sound(s: Synth, name: String) -> void:
	var v := 1.0
	match name:
		"murmur":
			# one soft syllable of speech, a voice through a vowel: the traders murmur as their words come
			var base := s.rnd(140.0, 175.0)
			var vowel: float = s.pick([420.0, 560.0, 700.0, 850.0])
			s.tn(0, 0.11, base, base * s.rnd(0.85, 1.15), 0.5 * v, "sawtooth", 0.015, vowel, 2.0)
			s.tn(0, 0.11, base, base * 0.95, 0.18 * v, "sawtooth", 0.015, vowel * 2.6, 3.0)
			s.nz(0, 0.05, 2400, 1800, 0.04 * v, "bandpass", 2.0, 0.01)
		"swing_light", "swing", "swing_heavy":
			var w: float = {"swing_light": 0.6, "swing": 1.0, "swing_heavy": 1.5}[name]
			var d := 0.12 + 0.09 * w
			s.nz(0, d, 2300 / w, 520 / w, 0.5 * v, "bandpass", 1.2, d * 0.35)
			s.nz(0.01, d * 0.8, 5400 / w, 1500 / w, 0.15 * v, "bandpass", 2.5, d * 0.3)
			s.nz(0, d * 1.3, 420 / w, 140 / w, 0.34 * v * w, "bandpass", 0.8, d * 0.5)
			s.tn(d * 0.3, d * 0.7, 150 / w, 70 / w, 0.12 * v * w)
		"hit":
			s.nz(0, 0.09, 900, 160, 0.9 * v)
			s.tn(0, 0.14, 120, 42, 0.95 * v)
			s.nz(0.005, 0.06, 4200, 1800, 0.2 * v, "bandpass", 2)
			s.nz(0.03, 0.1, 1400, 500, 0.18 * v, "bandpass", 3, 0.02)
			s.nz(0.02, 0.2, 700, 180, 0.42 * v, "lowpass", 1, 0.03)
			s.nz(0.06, 0.12, 2600, 900, 0.1 * v, "bandpass", 4, 0.03)
			s.tn(0.012, 0.06, 300, 110, 0.3 * v, "triangle")
		"hitb":
			s.tn(0, 0.2, 98, 34, 1.15 * v)
			s.nz(0, 0.1, 520, 90, 0.85 * v)
			s.nz(0.012, 0.035, 2600, 900, 0.28 * v, "bandpass", 3)
			s.tn(0.01, 0.09, 210, 70, 0.4 * v, "triangle")
			s.nz(0.03, 0.16, 380, 110, 0.35 * v, "lowpass", 1, 0.03)
			s.nz(0.02, 0.05, 1500, 700, 0.16 * v, "bandpass", 5)
		"mail":
			s.nz(0, 0.08, 700, 140, 0.6 * v)
			s.tn(0, 0.1, 120, 50, 0.5 * v)
			for i in 6:
				s.ring(i * 0.011 + s.rnd(0, 0.01), 0.13, s.rnd(3800, 7400), [[1, 1, 1]], 0.035 * v)
			s.nz(0, 0.07, 7500, 4500, 0.24 * v, "highpass")
		"clang":
			var f := s.rnd(1250, 1900)
			s.ring(0, 0.55, f, Synth.STEEL, 0.1 * v)
			s.ring(0.003, 0.35, f * s.rnd(1.4, 1.52), Synth.STEEL.slice(0, 3), 0.045 * v)
			s.nz(0, 0.05, 6000, 2500, 0.42 * v, "highpass")
			s.tn(0, 0.08, 190, 70, 0.5 * v)
			s.nz(0.03, 0.14, 3800, 2100, 0.09 * v, "bandpass", 6, 0.02)
		"parry":
			s.ring(0, 1.1, s.rnd(1900, 2600), Synth.STEEL, 0.11 * v)
			s.ring(0.004, 0.5, s.rnd(3100, 3900), Synth.STEEL.slice(0, 3), 0.05 * v)
			s.nz(0, 0.07, 7000, 3000, 0.5 * v, "highpass")
			s.tn(0, 0.06, 240, 90, 0.35 * v)
			s.nz(0.04, 0.22, 5200, 2400, 0.1 * v, "bandpass", 7, 0.04)
		"thud":
			s.tn(0, 0.13, 165, 62, 0.85 * v)
			s.nz(0, 0.07, 1100, 220, 0.55 * v)
			s.tn(0, 0.05, 420, 300, 0.16 * v, "triangle")
		"crack":
			s.nz(0, 0.04, 3600, 700, 0.8 * v, "bandpass", 2)
			s.tn(0, 0.08, 260, 90, 0.5 * v, "square")
			s.nz(0.03, 0.06, 1800, 500, 0.3 * v, "bandpass", 2)
		"bodyfall", "bodyfall_mail", "bodyfall_plate":
			s.tn(0, 0.22, 85, 36, 0.9 * v)
			s.nz(0, 0.16, 380, 70, 0.8 * v)
			s.nz(0.05, 0.12, 1500, 400, 0.12 * v, "bandpass", 1, 0.02)
			_rattle(s, 0.02, v * 2.5, name.substr(9) if name.length() > 8 else "")
		"ui":
			s.tn(0, 0.035, 640, 520, 0.07 * v, "triangle")
			s.nz(0, 0.02, 3000, 1500, 0.03 * v, "bandpass", 2)
		"eat":
			for i in 3:
				s.nz(i * 0.24, 0.08, s.rnd(1000, 1400), 450, 0.8 * v, "bandpass", 2)
		"drink":
			for i in 3:
				s.tn(i * 0.23, 0.1, 300 - i * 20, 170 - i * 8, 0.25 * v)
				s.nz(i * 0.23 + 0.02, 0.06, 700, 300, 0.08 * v, "bandpass", 2)
		"whet":
			for i in 2:
				s.nz(i * 0.38, 0.25, 5200 + i * 200, 3700, 0.7 * v, "bandpass", 6, 0.03)
				s.ring(i * 0.38 + 0.02, 0.2, s.rnd(4200, 5200), [[1, 1, 1]], 0.01 * v)
		"find":
			s.tn(0, 0.05, 880, 990, 0.06 * v, "triangle")
		"bell":
			s.ring(0, 3.2, 392, Synth.BELL, 0.2 * v)
			s.nz(0, 0.03, 2500, 900, 0.1 * v, "bandpass", 1)
		"horn":
			# a cow horn blown twice, the second call longer: a party coming in by a road
			var f := s.rnd(165, 185)
			for i in 2:
				var t0 := i * 0.85
				var d := 0.6 if i == 0 else 1.6
				s.tn(t0, d, f * 0.97, f, 0.42 * v, "sawtooth", 0.1, 950, 1.3)
				s.tn(t0, d, f * 1.97, f * 2.0, 0.12 * v, "sawtooth", 0.1, 1300, 1.0)
				s.nz(t0, d, 700, 500, 0.035 * v, "bandpass", 1.0, 0.1)
		"crow":
			var f := s.rnd(520, 640)
			for i in s.irnd(2, 4):
				s.tn(i * 0.3, 0.2, f, f * 0.72, 0.5 * v, "sawtooth", 0.02, s.rnd(1500, 1900), 2.5)
				s.nz(i * 0.3, 0.18, 2100, 1200, 0.07 * v, "bandpass", 3, 0.02)
		"owl":
			var f := s.rnd(310, 360)
			s.chirp(0, 0.4, f, f * 0.94, 0.3 * v)
			s.chirp(0.7, 0.16, f, f * 0.97, 0.25 * v)
			s.chirp(0.92, 0.45, f, f * 0.9, 0.3 * v)
		"thunder":
			s.nz(0, 0.35, 3200, 400, 0.45 * v, "bandpass", 0.6, 0.01)
			s.nz(0.05, 3.6, 420, 38, 1.0 * v, "lowpass", 0.7, 0.08, true)
			s.tn(0.05, 2.6, 58, 26, 0.6 * v)
			for i in 3:
				s.nz(s.rnd(0.4, 2.2), s.rnd(0.5, 1.1), s.rnd(160, 320), 45, s.rnd(0.25, 0.5) * v, "lowpass", 0.7, 0.15, true)
		"breath":
			s.nz(0, 0.36, 700, 1500, 0.26 * v, "bandpass", 1.4, 0.2)
			s.nz(0.42, 0.42, 1200, 420, 0.32 * v, "bandpass", 1.2, 0.1)
		"heart":
			s.tn(0, 0.12, 62, 40, 0.7 * v)
			s.nz(0, 0.05, 180, 60, 0.25 * v)
			s.tn(0.17, 0.14, 50, 34, 0.5 * v)
		"sting_out":
			var notes := [146.83, 220.0, 293.66, 349.23, 440.0]
			for i in notes.size():
				s.pluck(i * 0.16, notes[i], 0.8)
			s.pluck(0.95, 293.66, 0.9)
			s.pluck(0.97, 440, 0.7)
			s.pluck(0.99, 587.33, 0.7)
			s.pluck(0.95, 73.42, 0.9)
		"sting_dead":
			var notes := [220.0, 196.0, 174.61, 164.81, 146.83]
			for i in notes.size():
				s.pluck(i * 0.42, notes[i], 0.8)
			s.pluck(2.1, 73.42, 1)
			s.tn(0, 0.5, 80, 40, 0.5)
			s.nz(0, 0.2, 260, 70, 0.3)
		"sting_begin":
			s.tn(0, 0.3, 90, 44, 0.7)
			s.nz(0, 0.12, 300, 80, 0.4)
			s.pluck(0.05, 73.42, 0.9)
			s.pluck(0.3, 110, 0.8)
			s.pluck(0.55, 146.83, 0.7)
		"howl":
			Voice.sing(s, Voice.wolf_howl(s), Voice.who("wolf", s.rng.randf()), 0.5)
		"bird":
			var base := s.rnd(2400, 4200)
			var t := 0.0
			match s.irnd(0, 3):
				0:
					for i in s.irnd(2, 5):
						s.chirp(t, s.rnd(0.05, 0.09), base * s.rnd(0.9, 1.1), base * s.rnd(1.2, 1.5), 0.5)
						t += s.rnd(0.09, 0.16)
				1:
					for i in s.irnd(4, 9):
						s.chirp(t, 0.035, base * 1.3, base * 0.9, 0.4)
						t += 0.05
				2:
					s.chirp(0, 0.22, base * 0.7, base * 0.95, 0.5)
					s.chirp(0.3, 0.3, base * 0.95, base * 0.6, 0.5)
				_:
					for i in s.irnd(3, 6):
						var f: float = base * float(s.pick([1.0, 1.125, 1.25, 1.5, 0.84]))
						s.chirp(t, s.rnd(0.07, 0.14), f, f * s.rnd(0.92, 1.1), 0.45)
						t += s.rnd(0.1, 0.2)
		"cricket":
			var f: float = s.pick([4200.0, 4500.0])
			for i in 3:
				s.chirp(i * 0.045, 0.028, f, f, 1.0)
		"tabor":
			s.tn(0, 0.22, 92, 46, 0.9)
			s.nz(0, 0.1, 300, 80, 0.5)
			s.nz(0, 0.015, 1800, 900, 0.15, "bandpass", 1)
		"drone":
			_drone(s)
		"lute":
			var dorian := [146.83, 164.81, 174.61, 196.0, 220.0, 246.94, 261.63, 293.66, 329.63, 349.23, 392.0, 440.0]
			var i: int = s.pick([0, 4, 7])
			var t := 0.0
			s.pluck(0, 73.42, 0.8)
			for k in s.irnd(4, 8):
				s.pluck(t, dorian[i], s.rnd(0.7, 1.0))
				t += float(s.pick([0.3, 0.3, 0.45, 0.6, 0.9]))
				i = clampi(i + int(s.pick([-2, -1, -1, 1, 1, 2])), 0, dorian.size() - 1)
			s.pluck(t, dorian[s.pick([0, 4, 7])], 1.0)
			s.pluck(t + 0.03, 146.83, 0.6)
		"crackle":
			s.nz(0, s.rnd(0.004, 0.02), s.rnd(1200, 3800), s.rnd(700, 1600), s.rnd(0.3, 1.0), "bandpass", s.rnd(1.5, 4))
			if s.rng.randf() < 0.3:
				s.tn(0, 0.05, s.rnd(220, 380), 110, 0.5)


## The drone under a fight: an open fifth, low, on something like a hurdy-gurdy. Eight seconds
## that loop: the last half second is faded into the first.
static func _drone(s: Synth) -> void:
	var rate := float(Synth.RATE)
	var strings := [[73.42, -6.0, 1.0], [73.42, 7.0, 0.8], [110.0, 3.0, 0.6], [146.83, -4.0, 0.35]]
	var lp := Synth.Biquad.new()
	lp.set_kind("lowpass", 420.0, 1.2)
	var n := s.buf.size()
	var raw := PackedFloat32Array()
	raw.resize(n)
	for i in n:
		var v := 0.0
		for st in strings:
			var f: float = float(st[0]) * pow(2.0, float(st[1]) / 1200.0)
			v += (fmod(f * i / rate, 1.0) * 2.0 - 1.0) * float(st[2]) * 0.22
		raw[i] = lp.process(v)
	var fade := int(0.5 * rate)
	var loop_len := n - fade
	for j in loop_len:
		var v := raw[j]
		if j < fade:
			var k := float(j) / fade
			v = raw[j] * k + raw[loop_len + j] * (1.0 - k)
		s.buf[j] = v
	for j in range(loop_len, n):
		s.buf[j] = 0.0
