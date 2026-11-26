class_name Sounds
extends RefCounted
## Plays the baked bank (SoundBook) as the browser version's sound desk did: each sound placed in
## the world, dulled with distance and much more through a wall, with an echo that is the open
## air outside and a stone room under a roof. Footfalls take the ground they fall on; each man
## keeps his own voice.

const DIR := "res://assets/sounds/%s_%d.wav"
const WORLD := "World"
const UI := "Interface"
const AMBIENCE := "Ambience"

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
		var spec: Array = SoundBook.all().get(name, [0.0, 0])
		for v in int(spec[1]):
			var path := DIR % [name, v]
			if ResourceLoader.exists(path):
				list.append(load(path))
		_bank[name] = list
	var variants: Array = _bank[name]
	return null if variants.is_empty() else variants[randi() % variants.size()]


## A sound at a place in the world. reach: how far off it can be heard, in metres.
static func at(parent: Node, name: String, pos: Vector3, volume_db := 0.0, reach := 40.0, pitch := 1.0) -> void:
	var s := stream(name)
	if s == null or parent == null or not parent.is_inside_tree():
		return
	setup()
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = WORLD
	p.volume_db = volume_db
	p.max_distance = reach
	p.unit_size = reach * 0.16
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.attenuation_filter_cutoff_hz = 9000.0
	p.attenuation_filter_db = -14.0
	if _walled_off(pos):
		p.attenuation_filter_cutoff_hz = 900.0
		p.volume_db -= 6.0
	parent.add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)


## A sound in your own head or hands: the interface, your own breath.
static func flat(parent: Node, name: String, volume_db := 0.0, pitch := 1.0) -> void:
	var s := stream(name)
	if s == null or parent == null or not parent.is_inside_tree():
		return
	setup()
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = UI
	p.volume_db = volume_db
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


## kit: "mail" or "plate": you hear a man's harness before you see him.
static func step(parent: Node, pos: Vector3, kit := "", volume_db := 0.0) -> void:
	var name := "step_" + surface_at(pos) + ("_" + kit if kit != "" else "")
	at(parent, name, pos, volume_db, 34.0)


## A man's voice. speaker: his own (0..MEN-1), kept by his number. boss: a captain's deep voice.
static func voice(parent: Node, speaker: int, kind: String, pos: Vector3, boss := false, volume_db := 0.0) -> void:
	var name := ("boss%d_%s" if boss else "man%d_%s") % [posmod(speaker, SoundBook.BOSSES if boss else SoundBook.MEN), kind]
	if boss and not SoundBook.BOSS_KINDS.has(kind):
		name = "man%d_%s" % [posmod(speaker, SoundBook.MEN), kind]
	var reach: float = {"alert": 70.0, "call": 80.0, "death": 60.0, "pain": 55.0, "roar": 90.0, "mutter": 22.0, "hum": 20.0, "whistle": 30.0, "cough": 25.0, "sniff": 10.0}.get(kind, 40.0)
	at(parent, name, pos, volume_db, reach)


## The harness a man wears, as it sounds: "mail", "plate" or none.
static func kit_of(armour: String) -> String:
	return {"armored": "mail", "super": "plate"}.get(armour, "")
