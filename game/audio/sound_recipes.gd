class_name SoundRecipes
extends RefCounted
## How each made sound is built from Synth's noise, tones and rings, as the browser version's
## audio.js built them. SoundBook names the sounds and renders them through here. A recipe's rolls
## (s.rnd, s.pick) come in a fixed order: change it and the baked bank changes.

const SWING_WEIGHTS := {"swing_light": 0.6, "swing": 1.0, "swing_heavy": 1.5}
const VOWELS := [420.0, 560.0, 700.0, 850.0]
const STING_OUT_NOTES := [146.83, 220.0, 293.66, 349.23, 440.0]
const STING_DEAD_NOTES := [220.0, 196.0, 174.61, 164.81, 146.83]
const LUTE_SCALE := [146.83, 164.81, 174.61, 196.0, 220.0, 246.94, 261.63, 293.66, 329.63, 349.23, 392.0, 440.0]
const LUTE_STARTS := [0, 4, 7]
const LUTE_GAPS := [0.3, 0.3, 0.45, 0.6, 0.9]
const LUTE_STEPS := [-2, -1, -1, 1, 1, 2]
const BIRD_NOTES := [1.0, 1.125, 1.25, 1.5, 0.84]
const CRICKET_PITCHES := [4200.0, 4500.0]
## The drone's strings: [hertz, cents out of tune, loudness]; it loops with the last
## DRONE_FADE seconds faded into the first.
const DRONE_STRINGS := [[73.42, -6.0, 1.0], [73.42, 7.0, 0.8], [110.0, 3.0, 0.6], [146.83, -4.0, 0.35]]
const DRONE_CUTOFF := 420.0
const DRONE_FADE := 0.5
const DRONE_GAIN := 0.22


static func make(s: Synth, name: String) -> void:
	match name:
		"murmur": murmur(s)
		"swing_light", "swing", "swing_heavy": swing(s, name)
		"hit": hit(s)
		"hitb": hit_body(s)
		"mail": hit_mail(s)
		"clang": clang(s)
		"parry": parry(s)
		"thud": thud(s)
		"crack": crack(s)
		"bodyfall", "bodyfall_mail", "bodyfall_plate": bodyfall(s, name)
		"ui", "eat", "drink", "whet", "find": small_things(s, name)
		"bell": bell(s)
		"horn": horn(s)
		"crow", "owl", "bird", "cricket": creature(s, name)
		"thunder": thunder(s)
		"breath", "heart": body(s, name)
		"sting_out", "sting_dead", "sting_begin": sting(s, name)
		"howl": Voice.sing(s, Voice.wolf_howl(s), Voice.who("wolf", s.rng.randf()), 0.5)
		"tabor": tabor(s)
		"drone": drone(s)
		"lute": lute(s)
		"crackle": crackle(s)


static func rattle(s: Synth, at: float, v: float, kit: String) -> void:
	if kit == "mail":
		for i in 3:
			s.ring(at + s.rnd(0, 0.05), 0.07, s.rnd(4200, 7800), [[1, 1, 1]], 0.014 * v)
		s.nz(at, 0.05, 8000, 5000, 0.05 * v, "highpass")
	elif kit == "plate":
		s.ring(at + s.rnd(0, 0.02), 0.13, s.rnd(900, 1500), [[1, 1, 1], [1.5, 0.6, 0.7], [2.3, 0.4, 0.5]], 0.028 * v)
		s.nz(at + 0.01, 0.03, 3000, 1200, 0.07 * v, "bandpass", 2)


## A made footfall: the ground underfoot, where no recording fits it.
static func step(s: Synth, surf: String) -> void:
	match surf:
		"water":
			s.nz(0, 0.16, 1900, 420, 0.22, "bandpass", 0.8, 0.012)
			s.nz(0.05, 0.2, 900, 300, 0.12, "bandpass", 1.2, 0.03)
			s.tn(0, 0.06, 220, 90, 0.1)
		"stone":
			s.nz(0, 0.035, 2400, 700, 0.2, "bandpass", 1.5)
			s.tn(0, 0.05, 150, 70, 0.2)
			s.nz(0.02, 0.05, 700, 200, 0.1)
		"wood":
			s.tn(0, 0.09, s.rnd(95, 125), 60, 0.3)
			s.nz(0, 0.05, 800, 250, 0.16)
			if s.rng.randf() < 0.3:
				s.tn(0.03, 0.18, s.rnd(70, 95), s.rnd(60, 80), 0.12, "sawtooth", 0.05, s.rnd(700, 1100), 9)
		"grass":
			s.nz(0, 0.09, 3200, 1400, 0.11, "bandpass", 0.7, 0.02)
			s.nz(0, 0.06, 300, 110, 0.16)
		"mud":
			s.nz(0, 0.1, 500, 140, 0.24, "lowpass", 2)
			s.nz(0.06, 0.09, 1300, 500, 0.09, "bandpass", 3, 0.03)
		_:
			s.nz(0, 0.06, 420, 110, 0.22)
			s.nz(0, 0.04, 1900, 900, 0.05, "bandpass", 1)


## One soft syllable of speech, a voice through a vowel: the traders murmur as their words come.
static func murmur(s: Synth) -> void:
	var base := s.rnd(140.0, 175.0)
	var vowel: float = s.pick(VOWELS)
	s.tn(0, 0.11, base, base * s.rnd(0.85, 1.15), 0.5, "sawtooth", 0.015, vowel, 2.0)
	s.tn(0, 0.11, base, base * 0.95, 0.18, "sawtooth", 0.015, vowel * 2.6, 3.0)
	s.nz(0, 0.05, 2400, 1800, 0.04, "bandpass", 2.0, 0.01)


static func swing(s: Synth, name: String) -> void:
	var w: float = SWING_WEIGHTS[name]
	var d := 0.12 + 0.09 * w
	s.nz(0, d, 2300 / w, 520 / w, 0.5, "bandpass", 1.2, d * 0.35)
	s.nz(0.01, d * 0.8, 5400 / w, 1500 / w, 0.15, "bandpass", 2.5, d * 0.3)
	s.nz(0, d * 1.3, 420 / w, 140 / w, 0.34 * w, "bandpass", 0.8, d * 0.5)
	s.tn(d * 0.3, d * 0.7, 150 / w, 70 / w, 0.12 * w)


static func hit(s: Synth) -> void:
	s.nz(0, 0.09, 900, 160, 0.9)
	s.tn(0, 0.14, 120, 42, 0.95)
	s.nz(0.005, 0.06, 4200, 1800, 0.2, "bandpass", 2)
	s.nz(0.03, 0.1, 1400, 500, 0.18, "bandpass", 3, 0.02)
	s.nz(0.02, 0.2, 700, 180, 0.42, "lowpass", 1, 0.03)
	s.nz(0.06, 0.12, 2600, 900, 0.1, "bandpass", 4, 0.03)
	s.tn(0.012, 0.06, 300, 110, 0.3, "triangle")


static func hit_body(s: Synth) -> void:
	s.tn(0, 0.2, 98, 34, 1.15)
	s.nz(0, 0.1, 520, 90, 0.85)
	s.nz(0.012, 0.035, 2600, 900, 0.28, "bandpass", 3)
	s.tn(0.01, 0.09, 210, 70, 0.4, "triangle")
	s.nz(0.03, 0.16, 380, 110, 0.35, "lowpass", 1, 0.03)
	s.nz(0.02, 0.05, 1500, 700, 0.16, "bandpass", 5)


static func hit_mail(s: Synth) -> void:
	s.nz(0, 0.08, 700, 140, 0.6)
	s.tn(0, 0.1, 120, 50, 0.5)
	for i in 6:
		s.ring(i * 0.011 + s.rnd(0, 0.01), 0.13, s.rnd(3800, 7400), [[1, 1, 1]], 0.035)
	s.nz(0, 0.07, 7500, 4500, 0.24, "highpass")


static func clang(s: Synth) -> void:
	var f := s.rnd(1250, 1900)
	s.ring(0, 0.55, f, Synth.STEEL, 0.1)
	s.ring(0.003, 0.35, f * s.rnd(1.4, 1.52), Synth.STEEL.slice(0, 3), 0.045)
	s.nz(0, 0.05, 6000, 2500, 0.42, "highpass")
	s.tn(0, 0.08, 190, 70, 0.5)
	s.nz(0.03, 0.14, 3800, 2100, 0.09, "bandpass", 6, 0.02)


static func parry(s: Synth) -> void:
	s.ring(0, 1.1, s.rnd(1900, 2600), Synth.STEEL, 0.11)
	s.ring(0.004, 0.5, s.rnd(3100, 3900), Synth.STEEL.slice(0, 3), 0.05)
	s.nz(0, 0.07, 7000, 3000, 0.5, "highpass")
	s.tn(0, 0.06, 240, 90, 0.35)
	s.nz(0.04, 0.22, 5200, 2400, 0.1, "bandpass", 7, 0.04)


static func thud(s: Synth) -> void:
	s.tn(0, 0.13, 165, 62, 0.85)
	s.nz(0, 0.07, 1100, 220, 0.55)
	s.tn(0, 0.05, 420, 300, 0.16, "triangle")


static func crack(s: Synth) -> void:
	s.nz(0, 0.04, 3600, 700, 0.8, "bandpass", 2)
	s.tn(0, 0.08, 260, 90, 0.5, "square")
	s.nz(0.03, 0.06, 1800, 500, 0.3, "bandpass", 2)


static func bodyfall(s: Synth, name: String) -> void:
	s.tn(0, 0.22, 85, 36, 0.9)
	s.nz(0, 0.16, 380, 70, 0.8)
	s.nz(0.05, 0.12, 1500, 400, 0.12, "bandpass", 1, 0.02)
	rattle(s, 0.02, 2.5, name.substr(9) if name.length() > 8 else "")


static func small_things(s: Synth, name: String) -> void:
	match name:
		"ui":
			s.tn(0, 0.035, 640, 520, 0.07, "triangle")
			s.nz(0, 0.02, 3000, 1500, 0.03, "bandpass", 2)
		"eat":
			for i in 3:
				s.nz(i * 0.24, 0.08, s.rnd(1000, 1400), 450, 0.8, "bandpass", 2)
		"drink":
			for i in 3:
				s.tn(i * 0.23, 0.1, 300 - i * 20, 170 - i * 8, 0.25)
				s.nz(i * 0.23 + 0.02, 0.06, 700, 300, 0.08, "bandpass", 2)
		"whet":
			for i in 2:
				s.nz(i * 0.38, 0.25, 5200 + i * 200, 3700, 0.7, "bandpass", 6, 0.03)
				s.ring(i * 0.38 + 0.02, 0.2, s.rnd(4200, 5200), [[1, 1, 1]], 0.01)
		"find":
			s.tn(0, 0.05, 880, 990, 0.06, "triangle")


static func bell(s: Synth) -> void:
	s.ring(0, 3.2, 392, Synth.BELL, 0.2)
	s.nz(0, 0.03, 2500, 900, 0.1, "bandpass", 1)


## A cow horn blown twice, the second call longer: a party coming in by a road.
static func horn(s: Synth) -> void:
	var f := s.rnd(165, 185)
	for i in 2:
		var t0 := i * 0.85
		var d := 0.6 if i == 0 else 1.6
		s.tn(t0, d, f * 0.97, f, 0.42, "sawtooth", 0.1, 950, 1.3)
		s.tn(t0, d, f * 1.97, f * 2.0, 0.12, "sawtooth", 0.1, 1300, 1.0)
		s.nz(t0, d, 700, 500, 0.035, "bandpass", 1.0, 0.1)


static func creature(s: Synth, name: String) -> void:
	match name:
		"crow": crow(s)
		"owl": owl(s)
		"bird": bird(s)
		"cricket": cricket(s)


static func crow(s: Synth) -> void:
	var f := s.rnd(520, 640)
	for i in s.irnd(2, 4):
		s.tn(i * 0.3, 0.2, f, f * 0.72, 0.5, "sawtooth", 0.02, s.rnd(1500, 1900), 2.5)
		s.nz(i * 0.3, 0.18, 2100, 1200, 0.07, "bandpass", 3, 0.02)


static func owl(s: Synth) -> void:
	var f := s.rnd(310, 360)
	s.chirp(0, 0.4, f, f * 0.94, 0.3)
	s.chirp(0.7, 0.16, f, f * 0.97, 0.25)
	s.chirp(0.92, 0.45, f, f * 0.9, 0.3)


static func bird(s: Synth) -> void:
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
				var f: float = base * float(s.pick(BIRD_NOTES))
				s.chirp(t, s.rnd(0.07, 0.14), f, f * s.rnd(0.92, 1.1), 0.45)
				t += s.rnd(0.1, 0.2)


static func cricket(s: Synth) -> void:
	var f: float = s.pick(CRICKET_PITCHES)
	for i in 3:
		s.chirp(i * 0.045, 0.028, f, f, 1.0)


static func thunder(s: Synth) -> void:
	s.nz(0, 0.35, 3200, 400, 0.45, "bandpass", 0.6, 0.01)
	s.nz(0.05, 3.6, 420, 38, 1.0, "lowpass", 0.7, 0.08, true)
	s.tn(0.05, 2.6, 58, 26, 0.6)
	for i in 3:
		s.nz(s.rnd(0.4, 2.2), s.rnd(0.5, 1.1), s.rnd(160, 320), 45, s.rnd(0.25, 0.5), "lowpass", 0.7, 0.15, true)


static func body(s: Synth, name: String) -> void:
	if name == "breath":
		s.nz(0, 0.36, 700, 1500, 0.26, "bandpass", 1.4, 0.2)
		s.nz(0.42, 0.42, 1200, 420, 0.32, "bandpass", 1.2, 0.1)
	else:
		s.tn(0, 0.12, 62, 40, 0.7)
		s.nz(0, 0.05, 180, 60, 0.25)
		s.tn(0.17, 0.14, 50, 34, 0.5)


static func sting(s: Synth, name: String) -> void:
	match name:
		"sting_out":
			for i in STING_OUT_NOTES.size():
				s.pluck(i * 0.16, STING_OUT_NOTES[i], 0.8)
			s.pluck(0.95, 293.66, 0.9)
			s.pluck(0.97, 440, 0.7)
			s.pluck(0.99, 587.33, 0.7)
			s.pluck(0.95, 73.42, 0.9)
		"sting_dead":
			for i in STING_DEAD_NOTES.size():
				s.pluck(i * 0.42, STING_DEAD_NOTES[i], 0.8)
			s.pluck(2.1, 73.42, 1)
			s.tn(0, 0.5, 80, 40, 0.5)
			s.nz(0, 0.2, 260, 70, 0.3)
		"sting_begin":
			s.tn(0, 0.3, 90, 44, 0.7)
			s.nz(0, 0.12, 300, 80, 0.4)
			s.pluck(0.05, 73.42, 0.9)
			s.pluck(0.3, 110, 0.8)
			s.pluck(0.55, 146.83, 0.7)


static func tabor(s: Synth) -> void:
	s.tn(0, 0.22, 92, 46, 0.9)
	s.nz(0, 0.1, 300, 80, 0.5)
	s.nz(0, 0.015, 1800, 900, 0.15, "bandpass", 1)


static func lute(s: Synth) -> void:
	var i: int = s.pick(LUTE_STARTS)
	var t := 0.0
	s.pluck(0, 73.42, 0.8)
	for k in s.irnd(4, 8):
		s.pluck(t, LUTE_SCALE[i], s.rnd(0.7, 1.0))
		t += float(s.pick(LUTE_GAPS))
		i = clampi(i + int(s.pick(LUTE_STEPS)), 0, LUTE_SCALE.size() - 1)
	s.pluck(t, LUTE_SCALE[s.pick(LUTE_STARTS)], 1.0)
	s.pluck(t + 0.03, 146.83, 0.6)


static func crackle(s: Synth) -> void:
	s.nz(0, s.rnd(0.004, 0.02), s.rnd(1200, 3800), s.rnd(700, 1600), s.rnd(0.3, 1.0), "bandpass", s.rnd(1.5, 4))
	if s.rng.randf() < 0.3:
		s.tn(0, 0.05, s.rnd(220, 380), 110, 0.5)


## The drone under a fight: an open fifth, low, on something like a hurdy-gurdy. Eight seconds
## that loop.
static func drone(s: Synth) -> void:
	var rate := float(Synth.RATE)
	var lp := Synth.Biquad.new()
	lp.set_kind("lowpass", DRONE_CUTOFF, 1.2)
	var n := s.buf.size()
	var raw := PackedFloat32Array()
	raw.resize(n)
	for i in n:
		var v := 0.0
		for st in DRONE_STRINGS:
			var f: float = float(st[0]) * pow(2.0, float(st[1]) / 1200.0)
			v += (fmod(f * i / rate, 1.0) * 2.0 - 1.0) * float(st[2]) * DRONE_GAIN
		raw[i] = lp.process(v)
	var fade := int(DRONE_FADE * rate)
	var loop_len := n - fade
	for j in loop_len:
		var v := raw[j]
		if j < fade:
			var k := float(j) / fade
			v = raw[j] * k + raw[loop_len + j] * (1.0 - k)
		s.buf[j] = v
	for j in range(loop_len, n):
		s.buf[j] = 0.0
