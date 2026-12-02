class_name RaidSoundscape
extends RefCounted
## What the raid sounds like: the ambience that follows where you stand (shelter, fire, water, the
## failing light, wind and rain, the drone of a fight) and the horn or the shouting of a party that
## comes in by a road, heard from that road, so you know which way trouble is coming: the Host and
## the Order blow a horn, bandits shout to each other and laugh.

const HERALD_REACH := 220.0
const WIND := {"clear": 0.35, "overcast": 0.55, "rain": 0.7, "fog": 0.25}
const WIND_DEFAULT := 0.5
const RAIN_LEVEL := 0.6
const FIGHT_NEAR := 25.0   # metres: a man this near who is set on you brings up the fight's drone and tabor
const HIT_TENSION_FOR := 5.0   # seconds a wound keeps the tabor up
const FIRE_CLOSE := 1.5
const FIRE_SPAN := 12.0
const WATER_CLOSE := 2.0
const WATER_SPAN := 14.0
const BEGIN_STING_DB := -6.0
const HERALD_HORN_DB := 2.0
const HERALD_CALL_DB := 4.0
const HERALD_LAUGH_DB := 2.0
const HERALD_HEIGHT := 1.6
const HERALD_LAUGH_AFTER := 1.1
const HERALD_LAUGH_BESIDE := Vector3(1.5, 0, 0)

var scene: RaidScene
var _water_spots: Array[Vector2] = []
var _hit_t := -100.0


func _init(owner_scene: RaidScene) -> void:
	scene = owner_scene


func start() -> void:
	var raid := scene.raid
	Sounds.setup()
	Sounds.layout = MapDb.layout(raid.map_id)
	Sounds.listener = scene.player
	var layout := Sounds.layout
	var stride := maxi(1, roundi(TileLayout.TILE / layout.tile))   # a spot to every 2 m of water, whatever the tile
	for y in range(0, layout.height, stride):
		for x in range(0, layout.width, stride):
			var k := layout.kind(Vector2i(x, y))
			if k == TileLayout.WATER or k == TileLayout.DEEP:
				_water_spots.append(layout.tile_centre(Vector2i(x, y)))
	scene.ambience = Ambience.new()
	scene.ambience.state_of = _state
	for f in scene.world.flames:
		scene.ambience.fire_spots.append(f[0])
	scene.add_child(scene.ambience)
	scene.player.wounded.connect(func(_part: String, _what: String) -> void: _hit_t = raid.elapsed)
	Sounds.music(scene, "sting_begin", BEGIN_STING_DB)


## What the place sounds like from where you stand, for the ambience.
func _state() -> Dictionary:
	var raid := scene.raid
	var here := scene.player.map_pos()
	var fire_d := INF
	for f in scene.world.flames:
		fire_d = minf(fire_d, here.distance_to(Vector2(f[0].x, f[0].z)))
	var water_d := INF
	for w in _water_spots:
		water_d = minf(water_d, here.distance_to(w))
	var tension := 1.0 if raid.elapsed - _hit_t < HIT_TENSION_FOR or _in_a_fight() else 0.0
	return {
		"shelter": 1.0 if scene.world.roofed.has(Sounds.layout.to_tile(here)) else 0.0,
		"fire": clampf(1.0 - (fire_d - FIRE_CLOSE) / FIRE_SPAN, 0.0, 1.0),
		"water": clampf(1.0 - (water_d - WATER_CLOSE) / WATER_SPAN, 0.0, 1.0),
		"tension": tension,
		"dusk": raid.darkness(),
		"wind": float(WIND.get(raid.weather, WIND_DEFAULT)),
		"rain": RAIN_LEVEL if raid.weather == "rain" else 0.0,
	}


## Whether you are in a fight: a man near you is set on you, not just squaring up. Somebody
## else's fight is heard where it is (steel, shouts), but the drone and the tabor are yours.
func _in_a_fight() -> bool:
	var player := scene.player
	for f in scene.get_tree().get_nodes_in_group("fighters"):
		var r := f as Raider
		if r and not r.dead and r.engaged and r.target == player and r.standoff == 0 and r.global_position.distance_to(player.global_position) < FIGHT_NEAR:
			return true
	return false


func herald(b: Warband) -> void:
	herald_at(b.faction, b.pos, b.id)


func herald_at(faction: String, pos: Vector2, voice_id: int) -> void:
	var at := scene.ground(pos.x, pos.y) + Vector3.UP * HERALD_HEIGHT
	match faction:
		"host", "order":
			Sounds.at(scene, "horn", at, HERALD_HORN_DB, HERALD_REACH)
		_:
			Sounds.voice(scene, voice_id, "call", at, false, HERALD_CALL_DB, HERALD_REACH)
			scene.get_tree().create_timer(HERALD_LAUGH_AFTER).timeout.connect(func() -> void:
				Sounds.voice(scene, voice_id + 1, "laugh", at + HERALD_LAUGH_BESIDE, false, HERALD_LAUGH_DB, HERALD_REACH))
