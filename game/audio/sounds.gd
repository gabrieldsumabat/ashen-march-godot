class_name Sounds
extends RefCounted
## Plays the sound bank as the browser version's sound desk did: each sound placed in the world,
## dulled with distance, behind your head and much more through a wall, with an echo that is the
## open air outside and a stone room under a roof. Most sounds are baked (SoundBook); footfalls,
## blows, cloth and coin are recorded (SoundBook.recorded). Footfalls take the ground they fall on
## and a man's harness over them; each man keeps his own voice.

const DIR := "res://assets/sounds/%s_%d.wav"
const WORLD := "World"
const UI := "Interface"
const AMBIENCE := "Ambience"
## Footfalls have a bus of their own, dry (no echo: the place's reverb on every step read as a
## slapback), and a low-pass takes the click and hiss off the recordings, so a step is a soft
## weight on the ground rather than a crack.
const STEPS := "Steps"
const STEP_SOFTEN_HZ := 2600.0
## How far off a man's footfalls carry, in metres: you hear him coming before you see him.
const STEP_REACH := 45.0
## How loud footfalls are: yours quietly, under you, and quieter still crouched; another man's
## louder, so you can hear where he is. Each is louder the faster he goes (dB per m/s).
const OWN_STEP_DB := -21.0
const THEIR_STEP_DB := -9.0
const CROUCHED_STEP_DB := -6.0
const STEP_PACE_DB := 1.2
## The harness under a footfall, in dB against it.
const RATTLE_DB := {"mail": -13.0, "plate": -11.0}

static var _bank := {}
static var _ready := false
## Set by a raid: the tile map (walls, the ground underfoot) and who is listening.
static var layout: TileLayout = null
static var listener: Node3D = null


static func setup() -> void:
	if _ready:
		return
	_ready = true
	for bus in [WORLD, UI, AMBIENCE]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var world := AudioServer.get_bus_index(WORLD)
	if AudioServer.get_bus_effect_count(world) == 0:
		var echo := AudioEffectReverb.new()
		echo.room_size = 0.55
		echo.damping = 0.6
		echo.wet = 0.12
		echo.dry = 1.0
		AudioServer.add_bus_effect(world, echo)
	if AudioServer.get_bus_index(STEPS) == -1:
		AudioServer.add_bus()
		var steps := AudioServer.bus_count - 1
		AudioServer.set_bus_name(steps, STEPS)
		AudioServer.set_bus_send(steps, "Master")
		var soften := AudioEffectLowPassFilter.new()
		soften.cutoff_hz = STEP_SOFTEN_HZ
		soften.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(steps, soften)
	var master := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(master) == 0:
		var limit := AudioEffectCompressor.new()
		limit.threshold = -15.0
		limit.ratio = 5.0
		limit.attack_us = 4000.0
		limit.release_ms = 220.0
		AudioServer.add_bus_effect(master, limit)


## Under a roof the echo is a stone room's; outside it is the open air's.
static func set_roofed(roofed: float) -> void:
	setup()
	var echo := AudioServer.get_bus_effect(AudioServer.get_bus_index(WORLD), 0) as AudioEffectReverb
	echo.wet = lerpf(0.12, 0.32, roofed)
	echo.room_size = lerpf(0.55, 0.75, roofed)


static func stream(name: String) -> AudioStream:
	if not _bank.has(name):
		var list: Array[AudioStream] = []
		var rec: Dictionary = SoundBook.recorded().get(name, {})
		if not rec.is_empty():
			for path: String in rec.files:
				if ResourceLoader.exists(path):
					list.append(load(path))
		else:
			var spec: Array = SoundBook.all().get(name, [0.0, 0])
			for v in int(spec[1]):
				var path := DIR % [name, v]
				if ResourceLoader.exists(path):
					list.append(load(path))
		_bank[name] = list
	var variants: Array = _bank[name]
	return null if variants.is_empty() else variants[randi() % variants.size()]


## What a recorded sound is turned up or down by, to sit level with the rest.
static func gain(name: String) -> float:
	return float(SoundBook.recorded().get(name, {}).get("db", 0.0))


## A sound at a place in the world. reach: how far off it can be heard, in metres.
static func at(parent: Node, name: String, pos: Vector3, volume_db := 0.0, reach := 40.0, pitch := 1.0, bus := WORLD) -> void:
	var s := stream(name)
	if s == null or parent == null or not parent.is_inside_tree():
		return
	setup()
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = bus
	p.volume_db = volume_db + gain(name) + randf_range(-1.0, 1.0)
	p.max_distance = reach
	p.unit_size = reach * 0.16
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	p.attenuation_filter_cutoff_hz = 9000.0
	p.attenuation_filter_db = -14.0
	if _walled_off(pos):
		p.attenuation_filter_cutoff_hz = 900.0
		p.volume_db -= 6.0
	elif _behind(parent, pos):
		p.attenuation_filter_cutoff_hz = 3800.0
		p.volume_db -= 1.5
	parent.add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)


## A sound in your own head or hands: the interface, your own breath.
static func flat(parent: Node, name: String, volume_db := 0.0, pitch := 1.0) -> void:
	_unplaced(parent, name, UI, volume_db, pitch)


## A sound you make yourself, close by: your own footfalls. It takes the place's echo.
static func near(parent: Node, name: String, volume_db := 0.0, pitch := 1.0, bus := WORLD) -> void:
	_unplaced(parent, name, bus, volume_db, pitch * randf_range(0.95, 1.05))


static func _unplaced(parent: Node, name: String, bus: String, volume_db: float, pitch: float) -> void:
	var s := stream(name)
	if s == null or parent == null or not parent.is_inside_tree():
		return
	setup()
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = bus
	p.volume_db = volume_db + gain(name)
	p.pitch_scale = pitch
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


static func _walled_off(pos: Vector3) -> bool:
	if layout == null or listener == null or not is_instance_valid(listener):
		return false
	var a := Vector2(listener.global_position.x, listener.global_position.z)
	var b := Vector2(pos.x, pos.z)
	return a.distance_to(b) > 3.0 and not layout.sees(a, b)


## Behind your head a sound loses its edge: the cue that tells behind from in front.
static func _behind(parent: Node, pos: Vector3) -> bool:
	var cam := parent.get_viewport().get_camera_3d() if parent.get_viewport() else null
	if cam == null:
		return false
	var to := pos - cam.global_position
	to.y = 0.0
	var ahead := -cam.global_transform.basis.z
	ahead.y = 0.0
	return to.length() > 2.0 and to.normalized().dot(ahead.normalized()) < -0.35


## What is underfoot at a place, as a footfall sounds.
static func surface_at(pos: Vector3) -> String:
	if layout == null:
		return "dirt"
	match layout.kind_at(Vector2(pos.x, pos.z)):
		TileLayout.GRASS, TileLayout.BUSH, TileLayout.REED, TileLayout.TREE:
			return "grass"
		TileLayout.WOOD:
			return "wood"
		TileLayout.STONE, TileLayout.COBBLE, TileLayout.DOOR:
			return "stone"
		TileLayout.MUD:
			return "mud"
		TileLayout.WATER, TileLayout.DEEP:
			return "water"
	return "dirt"


## A footfall on whatever is underfoot, as fast as he is going (m/s). kit: "mail" or "plate", the
## harness you hear over it, before you see the man. own: your own, heard close by rather than placed.
static func step(parent: Node, pos: Vector3, kit := "", speed := 1.5, own := false, crouched := false) -> void:
	var loud := step_db(speed, own, crouched) + randf_range(-1.5, 1.5)
	for layer in step_layers(surface_at(pos), kit):
		var db: float = loud + float(layer[1])
		if own:
			near(parent, layer[0], db, layer[2], STEPS)
		else:
			at(parent, layer[0], pos, db, STEP_REACH, layer[2], STEPS)


## How loud a footfall is, in dB (before distance): see OWN_STEP_DB and THEIR_STEP_DB.
static func step_db(speed: float, own: bool, crouched := false) -> float:
	return (OWN_STEP_DB if own else THEIR_STEP_DB) + speed * STEP_PACE_DB + (CROUCHED_STEP_DB if crouched else 0.0)


## What a footfall is made of: [[sound, dB, pitch], ...]. Recorded steps where there is a
## recording of that ground; the splash of water and the suck of mud are made.
static func step_layers(surface: String, kit := "") -> Array:
	var layers: Array = []
	match surface:
		"water":
			layers.append(["step_water", 0.0, 1.0])
		"mud":
			layers.append(["foot_snow", 0.0, 0.78])
			layers.append(["step_mud", -4.0, 1.0])
		_:
			layers.append(["foot_" + surface, 0.0, 1.0])
	if RATTLE_DB.has(kit):
		layers.append(["rattle_" + kit, RATTLE_DB[kit], 1.0])
	return layers


## A man's voice (SoundBook.voice_line). speaker: his own, kept by his number. boss: a captain's.
static func voice(parent: Node, speaker: int, kind: String, pos: Vector3, boss := false, volume_db := 0.0) -> void:
	var line := SoundBook.voice_line(speaker, kind, boss)
	var reach: float = {"alert": 70.0, "call": 80.0, "death": 60.0, "pain": 55.0, "roar": 90.0, "mutter": 22.0, "whistle": 30.0, "cough": 25.0, "sniff": 10.0}.get(kind, 40.0)
	at(parent, line.name, pos, volume_db, reach, float(line.pitch))


## The harness a man wears, as it sounds: "mail", "plate" or none.
static func kit_of(armour: String) -> String:
	return {"armored": "mail", "super": "plate"}.get(armour, "")


## A man going down: the weight of him on the ground, and his harness.
static func bodyfall(parent: Node, pos: Vector3, kit := "") -> void:
	at(parent, "fall", pos, 0.0, 30.0, 0.9)
	at(parent, "bodyfall" + ("_" + kit if kit != "" else ""), pos, -3.0, 30.0)
