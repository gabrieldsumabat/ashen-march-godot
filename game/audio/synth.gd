class_name Synth
extends RefCounted
## The browser version's sound, made the same way: nothing recorded, every footfall, blow and
## voice built from oscillators and filtered noise (its audio.js, ported). A Synth writes into a
## buffer of samples; tools/bake_sounds.gd renders the game's bank of sounds with it once.

const RATE := 22050

var buf := PackedFloat32Array()
var rng := RandomNumberGenerator.new()


func _init(seconds: float, seed_value := 1) -> void:
	buf.resize(ceili(seconds * RATE))
	rng.seed = seed_value


func rnd(a: float, b: float) -> float:
	return rng.randf_range(a, b)


func irnd(a: int, b: int) -> int:
	return rng.randi_range(a, b)


func pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


## The samples as a 16-bit WAV stream, peaks kept below clipping, the silent tail cut off.
func stream(gain := 1.0) -> AudioStreamWAV:
	var last := buf.size() - 1
	while last > 0 and absf(buf[last] * gain) < 0.0005:
		last -= 1
	var n := mini(buf.size(), last + int(0.02 * RATE))
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(buf[i] * gain, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w


func peak() -> float:
	var p := 0.0
	for v in buf:
		p = maxf(p, absf(v))
	return p


# ------------------------------------------------------------------ the raw stuff

## A gain that slides exponentially from a to b (WebAudio's exponential ramp).
static func _exp(a: float, b: float, k: float) -> float:
	return a * pow(b / a, clampf(k, 0.0, 1.0))


## A burst of noise through a filter that sweeps from f0 to f1. atk: seconds to swell in.
## kind: lowpass, bandpass, highpass. brown: the deep, slow noise instead of white.
func nz(at: float, dur: float, f0: float, f1: float, vol: float, kind := "lowpass", q := 1.0, atk := 0.0, brown := false) -> void:
	var start := int(at * RATE)
	var n := int(dur * RATE)
	var f := Biquad.new()
	var b := 0.0
	for i in n:
		var idx := start + i
		if idx < 0 or idx >= buf.size():
			continue
		var k := float(i) / n
		if i % 32 == 0:
			f.set_kind(kind, _exp(f0, maxf(30.0, f1), k), q)
		var w := rng.randf() * 2.0 - 1.0
		if brown:
			b = (b + w * 0.02) / 1.02
			w = b * 3.5
		var t := float(i) / RATE
		var g := _exp(maxf(vol, 0.0008), 0.0004, k)
		if atk > 0.0 and t < atk:
			g = _exp(0.0005, maxf(vol, 0.0008), t / atk)
		buf[idx] += f.process(w) * g


## A tone that slides from f0 to f1. wave: sine, triangle, square, sawtooth. ff: through a band
## at that pitch (a creak, a caw).
func tn(at: float, dur: float, f0: float, f1: float, vol: float, wave := "sine", atk := 0.0, ff := 0.0, fq := 3.0) -> void:
	var start := int(at * RATE)
	var n := int(dur * RATE)
	var f := Biquad.new()
	if ff > 0.0:
		f.set_kind("bandpass", ff, fq)
	var ph := 0.0
	for i in n:
		var idx := start + i
		if idx < 0 or idx >= buf.size():
			continue
		var k := float(i) / n
		ph = fmod(ph + _exp(f0, maxf(20.0, f1), k) / RATE, 1.0)
		var v := _wave(wave, ph)
		if ff > 0.0:
			v = f.process(v)
		var t := float(i) / RATE
		var g := _exp(maxf(vol, 0.0008), 0.0004, k)
		if atk > 0.0 and t < atk:
			g = _exp(0.0005, maxf(vol, 0.0008), t / atk)
		buf[idx] += v * g


static func _wave(wave: String, ph: float) -> float:
	match wave:
		"square":
			return 1.0 if ph < 0.5 else -1.0
		"sawtooth":
			return ph * 2.0 - 1.0
		"triangle":
			return 1.0 - 4.0 * absf(ph - 0.5)
	return sin(TAU * ph)


## Struck metal: partials out of tune with one another, the high ones dying first.
## parts: [[ratio, level, share of dur it lasts], ...]
func ring(at: float, dur: float, base: float, parts: Array, vol: float) -> void:
	for p in parts:
		var freq: float = base * float(p[0]) * rnd(0.996, 1.004)
		var life: float = dur * float(p[2])
		var start := int(at * RATE)
		var n := int(life * RATE)
		for i in n:
			var idx := start + i
			if idx >= 0 and idx < buf.size():
				buf[idx] += sin(TAU * freq * i / RATE) * _exp(maxf(float(p[1]) * vol, 0.0008), 0.0003, float(i) / n)


const STEEL := [[1, 1, 1], [1.47, 0.7, 0.8], [2.09, 0.55, 0.62], [2.56, 0.4, 0.46], [3.4, 0.3, 0.32], [4.9, 0.2, 0.2]]
const BELL := [[0.5, 0.45, 1], [1, 1, 0.85], [1.19, 0.55, 0.6], [1.5, 0.35, 0.5], [2, 0.5, 0.42], [2.51, 0.22, 0.3], [3.01, 0.14, 0.2]]


## A rounded note with a soft start and end (birds, owls, drips).
func chirp(at: float, dur: float, f0: float, f1: float, vol: float) -> void:
	var start := int(at * RATE)
	var n := int(dur * RATE)
	var ph := 0.0
	for i in n:
		var idx := start + i
		if idx < 0 or idx >= buf.size():
			continue
		var k := float(i) / n
		ph = fmod(ph + _exp(f0, f1, k) / RATE, 1.0)
		var g := vol * (k / 0.3 if k < 0.3 else (1.0 - k) / 0.7)
		buf[idx] += sin(TAU * ph) * g


## A plucked gut string (Karplus and Strong: a loop of noise that averages itself smooth).
func pluck(at: float, freq: float, vol: float) -> void:
	var size := maxi(2, roundi(RATE / freq))
	var loop := PackedFloat32Array()
	loop.resize(size)
	for i in size:
		loop[i] = rng.randf() * 2.0 - 1.0
	for k in 3:
		for i in range(1, size):
			loop[i] = (loop[i] + loop[i - 1]) * 0.5
	var start := int(at * RATE)
	var p := 0
	for i in int(1.7 * RATE):
		var idx := start + i
		var nx := 0 if p + 1 == size else p + 1
		var v := loop[p]
		loop[p] = (v + loop[nx]) * 0.498
		p = nx
		if idx >= 0 and idx < buf.size():
			var t := float(i) / RATE
			buf[idx] += v * vol * (1.0 if t < 1.0 else exp(-(t - 1.0) / 0.22))


## A second-order filter (the RBJ cookbook's), as WebAudio's BiquadFilterNode.
class Biquad:
	var b0 := 1.0
	var b1 := 0.0
	var b2 := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0

	func set_kind(kind: String, freq: float, q: float) -> void:
		var w0 := TAU * clampf(freq, 10.0, RATE * 0.49) / RATE
		var alpha := sin(w0) / (2.0 * maxf(q, 0.0001))
		var c := cos(w0)
		var a0 := 1.0 + alpha
		match kind:
			"bandpass":
				b0 = alpha
				b1 = 0.0
				b2 = -alpha
			"highpass":
				b0 = (1.0 + c) * 0.5
				b1 = -(1.0 + c)
				b2 = (1.0 + c) * 0.5
			_:
				b0 = (1.0 - c) * 0.5
				b1 = 1.0 - c
				b2 = (1.0 - c) * 0.5
		a1 = -2.0 * c
		a2 = 1.0 - alpha
		b0 /= a0
		b1 /= a0
		b2 /= a0
		a1 /= a0
		a2 /= a0

	func process(x: float) -> float:
		var y := b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		return y
