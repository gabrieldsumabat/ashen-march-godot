class_name Ambience
extends Node
## The standing sound of a place, as the browser version made it (audio.js, layers and ambTick):
##   wind     a low body that swells and sinks with the gusts, and a thin whistle in a real blow;
##            under a roof it is mostly kept out
##   fire     the low breath of a fire near by, and its spits and cracks now and then
##   water    the mill pond, when you are near it
##   life     birds by day where it is not raining; at dusk an owl, crickets, and wolves far off
##   timbers  creaking under a roof when it blows
##   a fight  a drone, an open fifth, comes up under it; when it is hot a tabor keeps time
##   the cellar  the hearth, the wind outside, and now and then somebody's lute
## The owner hands it the state of the place each tick (state_of: Callable -> Dictionary with any
## of shelter, fire, water, tension, dusk, wind, rain, hollow: 0..1).

const TICK := 0.1

static var _loops := {}

var state_of: Callable
var _t := 0.0
var _c := {"shelter": 0.0, "fire": 0.0, "water": 0.0, "tension": 0.0, "dusk": 0.0, "wind": 0.5, "rain": 0.0, "hollow": 0.0}
var _gust := 0.5
var _gust_to := 0.5
var _timers := {"bird": 4.0, "owl": 25.0, "cricket": 1.0, "creak": 20.0, "lute": 9.0, "howl": 40.0, "beat": 0.0}
var _beat := 0
var _wind: AudioStreamPlayer
var _whistle: AudioStreamPlayer
var _fire: AudioStreamPlayer
var _water: AudioStreamPlayer
var _drone: AudioStreamPlayer
## Where the fires are, for their crackle (set by the raid).
var fire_spots: Array[Vector3] = []


func _ready() -> void:
	Sounds.setup()
	_wind = _layer("wind")
	_whistle = _layer("whistle")
	_fire = _layer("fire")
	_water = _layer("water")
	var drone: AudioStreamWAV = Sounds.stream("drone")
	if drone:
		drone = drone.duplicate()
		drone.loop_mode = AudioStreamWAV.LOOP_FORWARD
		drone.loop_end = int(8.1 * Synth.RATE)
	_drone = AudioStreamPlayer.new()
	_drone.stream = drone
	_drone.bus = Sounds.AMBIENCE
	_drone.volume_db = -80.0
	add_child(_drone)
	_drone.play()


func _layer(kind: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _loop(kind)
	p.bus = Sounds.AMBIENCE
	p.volume_db = -80.0
	add_child(p)
	p.play(randf() * 2.0)
	return p


## Noise made into a seamless loop: filtered as the browser's layers were, its last half second
## faded into its first.
static func _loop(kind: String) -> AudioStreamWAV:
	if _loops.has(kind):
		return _loops[kind]
	var spec: Dictionary = {
		"wind": {"brown": true, "filters": [["bandpass", 300.0, 0.6], ["lowpass", 520.0, 0.5]], "gain": 2.6},
		"whistle": {"brown": false, "filters": [["bandpass", 1100.0, 14.0], ["lowpass", 1600.0, 0.5]], "gain": 6.0},
		"fire": {"brown": true, "filters": [["lowpass", 380.0, 0.5]], "gain": 1.6},
		"water": {"brown": false, "filters": [["bandpass", 850.0, 0.5]], "gain": 1.2},
	}[kind]
	var rate := Synth.RATE
	var seconds := 6.0
	var fade := int(0.5 * rate)
	var n := int(seconds * rate) + fade
	var raw := PackedFloat32Array()
	raw.resize(n)
	var filters: Array[Synth.Biquad] = []
	for f in spec.filters:
		var b := Synth.Biquad.new()
		b.set_kind(f[0], f[1], f[2])
		filters.append(b)
	var brown := 0.0
	for i in n:
		var w := randf() * 2.0 - 1.0
		if spec.brown:
			brown = (brown + w * 0.02) / 1.02
			w = brown * 3.5
		for b in filters:
			w = b.process(w)
		raw[i] = w * float(spec.gain)
	var loop_len := n - fade
	var data := PackedByteArray()
	data.resize(loop_len * 2)
	for j in loop_len:
		var v := raw[j]
		if j < fade:
			var k := float(j) / fade
			v = raw[j] * k + raw[loop_len + j] * (1.0 - k)
		data.encode_s16(j * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = loop_len
	_loops[kind] = w
	return w


func _process(dt: float) -> void:
	_t += dt
	if _t < TICK:
		return
	_t = 0.0
	var target: Dictionary = state_of.call() if state_of.is_valid() else {}
	for k in _c:
		var to := float(target.get(k, 0.5 if k == "wind" else 0.0))
		var rate := 0.25 if k == "tension" and to > _c[k] else (0.03 if k == "tension" else 0.12)
		_c[k] += (to - float(_c[k])) * rate
	var sh: float = _c.shelter
	var raid := 1.0 - float(_c.hollow)
	if randf() < 0.04:
		_gust_to = randf_range(0.2, 1.0)
	_gust += (_gust_to - _gust) * 0.05
	var w := float(_c.wind) * (0.5 + 0.8 * _gust)
	_level(_wind, 0.16 * w * _gust * (1.0 - 0.75 * sh), 0.75 + 0.5 * w * (1.0 - 0.4 * sh))
	_level(_whistle, maxf(0.0, w - 0.6) * 0.03 * _gust, 0.8 + 0.4 * _gust)
	_level(_fire, float(_c.fire) * 0.18, 1.0)
	_level(_water, float(_c.water) * 0.12 * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.0019)), 1.0)
	var ten := float(_c.tension) * raid
	_level(_drone, 0.08 + 0.32 * ten if ten > 0.04 else 0.0, 1.0)
	Sounds.set_roofed(sh)
	_one_shots(sh, raid, ten)


func _level(p: AudioStreamPlayer, gain: float, pitch: float) -> void:
	p.volume_db = linear_to_db(maxf(gain, 0.00001))
	p.pitch_scale = clampf(pitch, 0.5, 2.0)


func _one_shots(sh: float, raid: float, ten: float) -> void:
	var here := Sounds.listener.global_position if Sounds.listener and is_instance_valid(Sounds.listener) else Vector3.ZERO
	var open := 1.0 - sh
	var quiet := raid > 0.5 and float(_c.rain) < 0.45
	for k in _timers:
		_timers[k] -= TICK
	# the spit and crack of a fire: now and then, sometimes two or three close together
	if float(_c.fire) > 0.03 and randf() < float(_c.fire) * 0.22:
		var spot := _nearest_fire(here)
		for i in (randi_range(2, 3) if randf() < 0.2 else 1):
			Sounds.at(self, "crackle", spot + Vector3(randf_range(-0.3, 0.3), 0.4, randf_range(-0.3, 0.3)), -6.0, 16.0)
	if sh > 0.5 and raid > 0.5 and _timers.creak <= 0.0:
		_timers.creak = randf_range(14.0, 38.0) / (0.3 + float(_c.wind))
		Sounds.at(self, "creak", here + _around(4.0, 9.0, 2.5), -12.0, 20.0)
	if quiet and sh < 0.7:
		if _timers.bird <= 0.0:
			_timers.bird = randf_range(2.5, 10.0) * (1.0 + float(_c.dusk) * 3.0)
			if float(_c.dusk) < 0.7:
				Sounds.at(self, "bird", here + _around(12.0, 35.0, 8.0), -10.0 + 4.0 * open, 60.0)
		if float(_c.dusk) > 0.5 and _timers.owl <= 0.0:
			_timers.owl = randf_range(20.0, 50.0)
			Sounds.at(self, "owl", here + _around(25.0, 50.0, 10.0), -6.0, 80.0)
		if float(_c.dusk) > 0.55 and _timers.cricket <= 0.0:
			_timers.cricket = randf_range(0.35, 0.8)
			Sounds.at(self, "cricket", here + _around(3.0, 8.0, 0.1), -24.0 + 10.0 * (float(_c.dusk) - 0.5), 14.0)
		if float(_c.dusk) > 0.6 and _timers.howl <= 0.0:
			_timers.howl = randf_range(40.0, 90.0)
			Sounds.at(self, "howl", here + _around(70.0, 110.0, 4.0), -4.0, 160.0)
	# a fight: when it is hot a tabor keeps time
	if ten > 0.45 and _timers.beat <= 0.0:
		var k: float = [1.0, 0.0, 0.45, 0.0, 0.8, 0.0, 0.45, 0.3][_beat % 8]
		_beat += 1
		_timers.beat = 0.27
		if k > 0.0:
			Sounds.flat(self, "tabor", linear_to_db(k * (ten - 0.15) * 0.45))
	if float(_c.hollow) > 0.5 and _timers.lute <= 0.0:
		_timers.lute = randf_range(26.0, 60.0)
		Sounds.flat(self, "lute", -10.0)


func _around(near: float, far: float, up: float) -> Vector3:
	var a := randf() * TAU
	var d := randf_range(near, far)
	return Vector3(cos(a) * d, up, sin(a) * d)


func _nearest_fire(from: Vector3) -> Vector3:
	var best := from
	var best_d := INF
	for f in fire_spots:
		var d := f.distance_to(from)
		if d < best_d:
			best_d = d
			best = f
	return best
