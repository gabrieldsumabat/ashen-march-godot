class_name FaceLife
extends RefCounted
## A face kept alive, as numbers: the mood it eases into, speech in syllables and words, blinks, and
## the nods of the head that go with speech. Whoever draws the face steps this and sets the face's
## shapes (Faces.SHAPES) and the head's turn from it.
##   var life := FaceLife.new(hash("maud"))
##   life.talking = true; life.mood = "sly"; life.step(delta)
##   life.shapes()   # {"mouth_open": 0.6, "blink_l": 0.0, ...}

const BLINK := 0.14           # seconds a blink takes
const MOOD_EASE := 9.0
const SPEECH := 0.75          # how far a mouth wide open in speech opens the mouth's shape

var talking := false
var mood := "plain"
var pitch := 0.0              # radians the head nods forward
var roll := 0.0               # and tilts

var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _phase := 0.0
var _held := {}               # each shape as the mood has it now, eased
var _open := 0.0
var _open_to := 0.0
var _syllable_left := 0.0
var _syllables_left := 0
var _blink_in := 0.0
var _blink_t := -1.0
var _pitch := 0.0
var _pitch_v := 0.0


func _init(seed_value: int, rest := "plain") -> void:
	_rng.seed = seed_value
	_phase = _rng.randf() * TAU
	_blink_in = _rng.randf_range(0.8, 3.5)
	mood = rest
	for shape: String in Faces.SHAPES:
		_held[shape] = float(Faces.mood(rest).get(shape, 0.0))


## Moves the face on by 'delta' seconds.
func step(delta: float) -> void:
	_time += delta
	var target := Faces.mood(mood)
	var k := 1.0 - exp(-delta * MOOD_EASE)
	for shape: String in Faces.SHAPES:
		_held[shape] = lerpf(float(_held[shape]), float(target.get(shape, 0.0)), k)
	_speak(delta)
	_blink(delta)
	_pitch_v += (-_pitch * 40.0 - _pitch_v * 9.0) * delta
	_pitch += _pitch_v * delta
	pitch = _pitch + sin(_time * 0.45 + _phase) * 0.015
	roll = sin(_time * 0.31 + _phase * 2.0) * 0.025


## How far the mouth is open now, 0 shut to 1 wide.
func mouth_open() -> float:
	return maxf(_open, float(_held.mouth_open))


## How far the eyes are shut by a blink now, 0 to 1.
func blinked() -> float:
	return sin(PI * _blink_t / BLINK) if _blink_t >= 0.0 else 0.0


## Every shape of the face as it is now, 0 to 1: the mood, with speech and blinking over it.
func shapes() -> Dictionary:
	var out := _held.duplicate()
	out["mouth_open"] = maxf(_open * SPEECH, float(_held.mouth_open))
	var lid := blinked()
	out["blink_l"] = maxf(lid, float(_held.blink_l))
	out["blink_r"] = maxf(lid, float(_held.blink_r))
	for brow: String in ["brow_up_l", "brow_up_r"]:   # the brows go up a little with an open mouth
		out[brow] = minf(1.0, float(_held[brow]) + _open * 0.18)
	return out


## Speech in syllables (the mouth opening by a different amount for each, now and then closing on a
## consonant) grouped into words of two to six, with a breath between words. A wide syllable nods
## the head.
func _speak(delta: float) -> void:
	if not talking:
		_open_to = 0.0
		_syllables_left = 0
		_syllable_left = 0.0
	else:
		_syllable_left -= delta
		if _syllable_left <= 0.0:
			if _syllables_left <= 0:
				_syllables_left = _rng.randi_range(2, 6)
				_open_to = 0.0
				_syllable_left = _rng.randf_range(0.1, 0.3) if _rng.randf() < 0.8 else _rng.randf_range(0.45, 0.7)
			else:
				_syllables_left -= 1
				_open_to = _rng.randf_range(0.3, 1.0) if _rng.randf() > 0.18 else 0.08
				_syllable_left = _rng.randf_range(0.07, 0.15)
				if _open_to > 0.85:
					_pitch_v += 0.28
	_open = lerpf(_open, _open_to, 1.0 - exp(-delta * 22.0))


## A blink every 2.5 to 6 s, now and then two together.
func _blink(delta: float) -> void:
	if _blink_t >= 0.0:
		_blink_t += delta
		if _blink_t > BLINK:
			_blink_t = -1.0
		return
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink_t = 0.0
		_blink_in = 0.24 if _rng.randf() < 0.15 else _rng.randf_range(2.5, 6.0)
