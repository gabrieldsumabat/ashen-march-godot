class_name Shout
extends RefCounted
## Turns a calmly read line (Piper reads everything as if to a friend) into a man shouting it in
## anger: pitched up as a raised voice is, harsher in the upper middle where a strained throat
## rasps, and driven into saturation so it sounds forced out at the top of his lungs. Used by
## tools/shout_speech.gd on every spoken line (SpeechBook).

const PITCH := 1.08      # how much higher (and quicker) a shout is than the line as read
const EDGE := 0.8        # how much of the change from one sample to the next is added: the rasp
const DRIVE := 3.2       # how hard it is pushed into saturation
const SMOOTH := 0.72     # a gentle low-pass after the drive, so the rasp is a throat and not fizz
const PEAK := 0.89


## The line as shouted, at the same rate.
static func of(s: PackedFloat32Array) -> PackedFloat32Array:
	return _peaked(_driven(_edged(_raised(s))))


## Higher and quicker: read through at PITCH times the pace.
static func _raised(s: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(s.size() / PITCH)
	out.resize(n)
	for i in n:
		var at := i * PITCH
		var j := int(at)
		var next := s[mini(j + 1, s.size() - 1)]
		out[i] = lerpf(s[j], next, at - j)
	return out


static func _edged(s: PackedFloat32Array) -> PackedFloat32Array:
	var out := s.duplicate()
	for i in range(1, s.size()):
		out[i] = s[i] + EDGE * (s[i] - s[i - 1])
	return out


static func _driven(s: PackedFloat32Array) -> PackedFloat32Array:
	var loudest := _loudest(s)
	var out := PackedFloat32Array()
	out.resize(s.size())
	var y := 0.0
	for i in s.size():
		var x := tanh(DRIVE * s[i] / loudest) / tanh(DRIVE)
		y += SMOOTH * (x - y)
		out[i] = y
	return out


static func _peaked(s: PackedFloat32Array) -> PackedFloat32Array:
	var gain := PEAK / _loudest(s)
	var out := s.duplicate()
	for i in s.size():
		out[i] = s[i] * gain
	return out


static func _loudest(s: PackedFloat32Array) -> float:
	var m := 0.0001
	for v in s:
		m = maxf(m, absf(v))
	return m
