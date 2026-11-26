class_name Voice
extends RefCounted
## A voice, as the browser version made it: a buzz (the cords) and a hiss (the breath) through
## three resonances that stand for the shape of the mouth, slid from one vowel toward another.
## No words: cries, grunts, pain, alarms, and the sound of talk too far off to follow; whistling
## and humming through the teeth. Each man has his own pitch, head size, roughness and breath.

const VOW := {"a": [730, 1090, 2440], "ae": [660, 1720, 2410], "e": [530, 1840, 2480], "i": [290, 2250, 2900], "o": [570, 840, 2410],
	"u": [320, 870, 2240], "w": [640, 920, 2400], "y": [500, 1500, 2500], "m": [260, 1150, 2300]}
const SPEECH := ["a", "e", "i", "o", "u", "y", "ae", "w"]
const NOTES := [1.0, 1.125, 1.2, 1.333, 1.5, 1.667, 1.8, 2.0]
const Q := [4.5, 8.0, 9.0]
const LEVEL := [1.0, 0.62, 0.32]


## Whose voice: its pitch, the size of the head it comes out of, how rough, how breathy.
static func who(type: String, seed_value: float) -> Dictionary:
	var r := func(k: int) -> float:
		var x := sin((seed_value * 977.0 + k) * 12.9898) * 43758.5453
		return x - floorf(x)
	match type:
		"wolf":
			return {"f0": 88.0 + r.call(1) * 22.0, "fs": 1.0, "rough": 0.5, "breath": 0.1, "am": 30.0 + r.call(2) * 10.0, "vib": 5.0}
		"boss":
			return {"f0": 76.0 + r.call(1) * 16.0, "fs": 0.87 + r.call(2) * 0.06, "rough": 0.3 + r.call(3) * 0.3, "breath": r.call(4) * 0.1, "am": 34.0 + r.call(5) * 14.0, "vib": 4.5 + r.call(6)}
	return {"f0": 92.0 + r.call(1) * 54.0, "fs": 0.93 + r.call(2) * 0.17, "rough": r.call(3) * 0.35, "breath": r.call(4) * 0.18, "am": 36.0 + r.call(5) * 20.0, "vib": 4.5 + r.call(6) * 2.0}


## One stretch of voice: t, d when and how long; v0, v1 the mouth at each end (a vowel, or a beast's
## three resonances); p0, p1 pitch as multiples of the speaker's own; a loudness; x: n breath share,
## atk, rel, rough, tense, soft, tie (runs on from the last), hold (runs on into the next), cons (a
## consonant before it).
static func seg(t: float, d: float, v0: Variant, v1: Variant, p0: float, p1: float, a: float, x := {}) -> Dictionary:
	var s := {"t": t, "d": d, "v0": v0, "v1": v1, "p0": p0, "p1": p1, "a": a}
	s.merge(x)
	return s


static func plan(s: Synth, kind: String) -> Array:
	match kind:
		"effort":
			return [seg(0, s.rnd(0.11, 0.2), s.pick(["a", "y", "w", "m"]), "y", 1.4, 1, 0.9, {"n": 0.25, "atk": 0.012})]
		"oof":
			return [seg(0, s.rnd(0.1, 0.16), "u", "y", 1.25, 0.9, 0.7, {"n": 0.35, "atk": 0.01})]
		"pain":
			return [seg(0, s.rnd(0.24, 0.5), s.pick(["a", "ae", "w"]), "y", s.rnd(1.5, 1.9), s.rnd(1.05, 1.3), 1, {"n": 0.2, "atk": 0.01, "rough": 0.6, "tense": true})]
		"death":
			var d := s.rnd(0.8, 1.4)
			return [seg(0, d * 0.45, "a", "w", 1.5, 1.1, 1, {"rough": 0.5, "n": 0.2, "tense": true, "hold": true}),
				seg(d * 0.45, d * 0.55, "w", "u", 1.1, 0.55, 0.7, {"n": 0.5, "rough": 0.7, "rel": d * 0.3, "tie": true}),
				seg(d + 0.08, s.rnd(0.3, 0.6), "y", "u", 0.5, 0.45, 0.3, {"n": 0.95, "atk": 0.08, "rel": 0.25})]
		"alert":
			var out := []
			var hi := s.rnd(1.9, 2.4)
			var t := 0.0
			var n: int = s.pick([1, 1, 2, 2, 3])
			for i in n:
				var d := s.rnd(0.16, 0.3) * (1.3 if i == n - 1 else 1.0)
				var pair: Array = s.pick([["o", "i"], ["e", "i"], ["a", "a"], ["a", "u"], ["e", "y"], ["o", "o"]])
				out.append(seg(t, d, pair[0], pair[1], hi * s.rnd(0.92, 1.05), hi * s.rnd(0.75, 0.95), 1, {"n": 0.12, "atk": 0.015, "tense": true, "rough": 0.25, "cons": i > 0}))
				t += d + s.rnd(0.05, 0.12)
			return out
		"roar":
			var d := s.rnd(0.7, 1.05)
			return [seg(0, d * 0.3, "o", "a", 1.5, 1.9, 1, {"tense": true, "rough": 0.7, "atk": 0.05, "n": 0.15, "hold": true}),
				seg(d * 0.3, d * 0.7, "a", "w", 1.9, 1.35, 1, {"tense": true, "rough": 0.85, "rel": 0.2, "n": 0.2, "tie": true})]
		"taunt":
			var out := []
			var t := 0.0
			for i in s.pick([1, 2]):
				var d := s.rnd(0.13, 0.22)
				out.append(seg(t, d, s.pick(["a", "e", "o"]), s.pick(["a", "y", "i"]), s.rnd(1.5, 1.8), s.rnd(1.2, 1.5), 0.9, {"tense": true, "n": 0.15, "atk": 0.012, "rough": 0.2, "cons": true}))
				t += d + s.rnd(0.04, 0.09)
			return out
		"call":
			var d := s.rnd(0.45, 0.7)
			return [seg(0, d * 0.6, "o", "o", 1.8, 2.1, 1, {"tense": true, "atk": 0.04, "n": 0.1, "hold": true}),
				seg(d * 0.6, d * 0.4, "o", "i", 2.1, 1.6, 0.9, {"tense": true, "n": 0.1, "tie": true, "rel": 0.1})]
		"fear":
			var out := []
			var t := 0.0
			for i in s.irnd(2, 3):
				var d := s.rnd(0.12, 0.26)
				out.append(seg(t, d, s.pick(["a", "ae"]), "y", s.rnd(2.3, 2.8), s.rnd(1.9, 2.3), 0.9, {"n": 0.3, "tense": true, "rough": 0.35, "atk": 0.01}))
				t += d + s.rnd(0.05, 0.1)
			return out
		"huh":
			if s.rng.randf() < 0.5:
				return [seg(0, s.rnd(0.2, 0.3), "m", "m", 1, 1.5, 0.55, {"n": 0.1, "atk": 0.04})]
			return [seg(0, s.rnd(0.16, 0.24), "e", "e", 1.15, 1.6, 0.55, {"n": 0.3, "atk": 0.03})]
		"hmph":
			return [seg(0, s.rnd(0.16, 0.24), "m", "m", 1.2, 0.8, 0.5, {"n": 0.3, "atk": 0.02})]
		"sigh":
			return [seg(0, s.rnd(0.4, 0.6), "y", "u", 1.1, 0.8, 0.75, {"n": 0.85, "atk": 0.12, "rel": 0.25})]
		"mutter":
			var out := []
			var t := 0.0
			var p := s.rnd(1.0, 1.15)
			var n := s.irnd(3, 8)
			for i in n:
				var d := s.rnd(0.08, 0.19)
				var last := i == n - 1
				out.append(seg(t, d * (1.4 if last else 1.0), s.pick(SPEECH), s.pick(SPEECH), p * s.rnd(0.94, 1.1), p * (0.82 if last else s.rnd(0.9, 1.04)), s.rnd(0.3, 0.5), {"n": 0.15, "atk": 0.02, "cons": s.rng.randf() < 0.6, "soft": true}))
				t += d + s.rnd(0.015, 0.07)
				p *= 0.975
			return out
		"laugh":
			var out := []
			var vowel: String = s.pick(["e", "a", "y"])
			var t := 0.0
			var p := s.rnd(1.4, 1.7)
			var a := 0.6
			for i in s.irnd(3, 6):
				out.append(seg(t, s.rnd(0.06, 0.09), vowel, vowel, p, p * 0.9, a, {"n": 0.45, "atk": 0.012}))
				t += s.rnd(0.13, 0.17)
				p *= 0.94
				a *= 0.86
			return out
		"cough":
			var out := []
			var t := 0.0
			for i in s.irnd(2, 3):
				out.append(seg(t, s.rnd(0.06, 0.09), "a", "y", 0.95, 0.8, 0.8, {"n": 0.8, "atk": 0.004, "rough": 0.5}))
				t += s.rnd(0.17, 0.26)
			return out
		"sniff":
			return [seg(0, s.rnd(0.14, 0.2), "i", "i", 1, 1, 0.7, {"n": 1.0, "atk": 0.05})]
		"yawn":
			return [seg(0, 0.5, "y", "a", 0.9, 1.3, 0.4, {"n": 0.4, "atk": 0.2, "hold": true}),
				seg(0.5, s.rnd(0.6, 0.8), "a", "o", 1.3, 0.75, 0.4, {"n": 0.5, "rel": 0.3, "tie": true})]
		"hum":
			var out := []
			var t := 0.0
			var i := s.irnd(0, 4)
			for k in s.irnd(3, 6):
				var d: float = s.pick([0.28, 0.28, 0.42, 0.56])
				var p: float = NOTES[i]
				out.append(seg(t, d, "m", "m", p, p, 0.4, {"n": 0.05, "atk": 0.04, "soft": true}))
				t += d + 0.03
				i = clampi(i + int(s.pick([-2, -1, 1, 1, 2])), 0, 7)
			return out
		"whistle":
			var out := []
			var t := 0.0
			var i := s.irnd(2, 6)
			for k in s.irnd(4, 8):
				var d: float = s.pick([0.16, 0.16, 0.24, 0.32, 0.48])
				var p: float = NOTES[i]
				out.append(seg(t, d, "u", "u", p, p, 0.5, {"atk": 0.03, "whistle": true}))
				t += d + 0.03
				i = clampi(i + int(s.pick([-2, -1, -1, 1, 1, 2])), 0, 7)
			return out
	return []


## A wolf's cries, as the browser version made them: its mouth given as three resonances.
##   growl, snarl, whuff, yelp, whine, death
static func wolf(s: Synth, kind: String) -> Array:
	match kind:
		"growl":
			return [seg(0, s.rnd(0.7, 1.2), [420, 1000, 2300], [520, 1150, 2400], 0.85, 1, 0.9, {"n": 0.35, "rough": 0.9, "atk": 0.12, "rel": 0.2})]
		"snarl":
			return [seg(0, s.rnd(0.26, 0.4), [650, 1500, 2800], [520, 1300, 2600], 1.3, 1.6, 1, {"n": 0.5, "rough": 0.9, "tense": true, "atk": 0.02})]
		"whuff":
			return [seg(0, s.rnd(0.08, 0.12), [520, 1100, 2400], [420, 950, 2300], 1.6, 1.2, 0.5, {"n": 0.6, "atk": 0.008})]
		"yelp":
			return [seg(0, s.rnd(0.12, 0.18), [900, 2100, 3200], [800, 1900, 3000], 6, 4, 0.9, {"n": 0.15, "tense": true, "atk": 0.008})]
		"whine":
			return [seg(0, s.rnd(0.4, 0.7), [800, 1900, 3000], [700, 1700, 2900], 5, 3.4, 0.45, {"n": 0.2, "atk": 0.06, "rel": 0.2, "soft": true})]
		"death":
			return [seg(0, 0.15, [900, 2100, 3200], [800, 1900, 3000], 6, 4.4, 0.9, {"n": 0.15, "tense": true, "atk": 0.008, "hold": true}),
				seg(0.15, s.rnd(0.5, 0.8), [800, 1900, 3000], [600, 1500, 2700], 4.4, 2.2, 0.6, {"n": 0.3, "tie": true, "rel": 0.35})]
	return []


static func wolf_howl(s: Synth) -> Array:
	var hi := s.rnd(4.3, 4.8)
	var d := s.rnd(1.0, 1.6)
	return [seg(0, 0.45, "o", "w", 2.9, hi, 0.45, {"atk": 0.25, "hold": true, "soft": true}),
		seg(0.45, d, "w", "w", hi, hi * 1.02, 0.5, {"tie": true, "hold": true, "soft": true}),
		seg(0.45 + d, s.rnd(0.7, 1.1), "w", "o", hi * 1.02, 3.1, 0.5, {"tie": true, "rel": 0.6, "soft": true})]


## Plays a plan into the synth's buffer in the voice w, k times as loud.
static func sing(s: Synth, segs: Array, w: Dictionary, k: float) -> void:
	if segs.is_empty():
		return
	if segs[0].get("whistle", false):
		_whistle(s, segs, k)
		return
	var rate := float(Synth.RATE)
	var end := 0.0
	for sg in segs:
		end = maxf(end, float(sg.t) + float(sg.d))
	var tilt := Synth.Biquad.new()
	var formants: Array[Synth.Biquad] = [Synth.Biquad.new(), Synth.Biquad.new(), Synth.Biquad.new()]
	var ph := 0.0
	var am_ph := 0.0
	var vib_ph := 0.0
	var f0: float = w.f0
	for sg in segs:
		if sg.get("cons", false):
			var r := s.rng.randf()
			if r < 0.35:
				s.nz(maxf(0.0, float(sg.t) - 0.035), 0.04, 5200, 3500, 0.05 * float(sg.a) * k * 1.75, "highpass")
			elif r < 0.7:
				s.nz(maxf(0.0, float(sg.t) - 0.012), 0.014, 2600, 1500, 0.09 * float(sg.a) * k * 1.75, "bandpass", 2)
	var count := mini(int((end + 0.12) * rate), s.buf.size())
	var si := 0
	for i in count:
		var t := i / rate
		while si < segs.size() - 1 and t >= float(segs[si + 1].t):
			si += 1
		var sg: Dictionary = segs[si]
		var a: float = sg.t
		var d: float = sg.d
		var u := clampf((t - a) / d, 0.0, 1.0)
		var inside := t >= a and t <= a + d
		var atk := minf(float(sg.get("atk", 0.02)), d * 0.4)
		var rel := minf(float(sg.get("rel", 0.05)), d * 0.5)
		var n := clampf(float(sg.get("n", 0.0)) + float(w.breath) * (1.0 - float(sg.get("n", 0.0))), 0.0, 1.0)
		var env := 0.0
		if inside:
			env = 1.0
			if not sg.get("tie", false) and t - a < atk:
				env = (t - a) / atk
			if not sg.get("hold", false) and a + d - t < rel:
				env = minf(env, (a + d - t) / rel)
		var av: float = float(sg.a) * (1.0 - n) * env
		var an: float = float(sg.a) * n * 0.55 * env
		var pitch := f0 * lerpf(float(sg.p0), float(sg.p1), u)
		vib_ph += float(w.vib) / rate
		pitch += sin(TAU * vib_ph) * f0 * 0.012
		ph = fmod(ph + pitch / rate, 1.0)
		if i % 32 == 0:
			tilt.set_kind("lowpass", 5200.0 if sg.get("tense", false) else (1300.0 if sg.get("soft", false) else 2400.0), 0.5)
			var va: Array = sg.v0 if sg.v0 is Array else VOW[sg.v0]   # a beast's mouth is given as its three resonances
			var vb: Array = sg.v1 if sg.v1 is Array else VOW[sg.v1]
			for f in 3:
				formants[f].set_kind("bandpass", lerpf(float(va[f]), float(vb[f]), u) * float(w.fs), Q[f])
		var src := tilt.process(ph * 2.0 - 1.0) * av + (s.rng.randf() * 2.0 - 1.0) * an
		var mix := 0.0
		for f in 3:
			mix += formants[f].process(src) * LEVEL[f]
		am_ph += float(w.am) / rate
		var rough := clampf(float(sg.get("rough", 0.0)) + float(w.rough) * 0.4, 0.0, 0.9) * 0.55
		s.buf[i] += mix * (1.0 + sin(TAU * am_ph) * rough) * k * 1.75


## No throat in a whistle: a clean note with a little waver and air round it.
static func _whistle(s: Synth, segs: Array, k: float) -> void:
	var base := s.rnd(820, 1150)
	var rate := float(Synth.RATE)
	for sg in segs:
		var f: float = base * float(sg.p0)
		var start := int(float(sg.t) * rate)
		var n := int(float(sg.d) * rate)
		var ph := 0.0
		for i in n:
			var idx := start + i
			if idx >= s.buf.size():
				break
			var t := i / rate
			var freq := f * (0.97 + 0.03 * minf(1.0, t / 0.04)) + sin(TAU * 5.5 * t) * f * 0.006
			ph = fmod(ph + freq / rate, 1.0)
			var g := 0.2 * float(sg.a) * minf(1.0, t / float(sg.atk)) * minf(1.0, (float(sg.d) - t) / 0.03)
			s.buf[idx] += sin(TAU * ph) * g * k * 1.75
		s.nz(float(sg.t), float(sg.d), f, f, 0.012 * float(sg.a) * k, "bandpass", 6, 0.03)
