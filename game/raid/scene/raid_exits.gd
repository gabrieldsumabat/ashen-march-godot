class_name RaidExits
extends RefCounted
## The ways out of the ruins: their markers on the map, what each is to you now (open, shut for want
## of a key, barred), and the few seconds of standing in one that it takes to slip away by it.

const EXTRACT_TIME := 5.0

var scene: RaidScene


func _init(owner_scene: RaidScene) -> void:
	scene = owner_scene


func place() -> void:
	for e in scene.raid.map.exits:
		var m := ExitMarker.new()
		scene.add_child(m)
		m.build(e)
		m.global_position = scene.ground(e.pos.x, e.pos.y)
		scene.exits.append(m)
	refresh()


func refresh() -> void:
	var carrier := scene.camp.loadout.carrier_view(scene.camp.coin)
	for m in scene.exits:
		m.set_state(scene.raid.exit_state(m.exit_id, carrier).state)


func nearest_pos(from: Vector3) -> Vector3:
	var best := from
	var best_d := INF
	for m in scene.exits:
		var d := m.global_position.distance_to(from)
		if d < best_d:
			best_d = d
			best = m.global_position
	return best


## How far through slipping away by the way out you stand in, 0 to 1.
func progress() -> float:
	return scene.extract_t / EXTRACT_TIME


## Standing in an open way out long enough takes you out by it; a shut one only tells you so.
func update_extraction(dt: float) -> void:
	var player := scene.player
	var here: ExitMarker = null
	for m in scene.exits:
		var flat := Vector2(m.global_position.x - player.global_position.x, m.global_position.z - player.global_position.z)
		if flat.length() <= ExitMarker.RADIUS:
			here = m
	if here == null or player.dead:
		scene.extract_exit = ""
		scene.extract_t = 0.0
		return
	var st := scene.raid.exit_state(here.exit_id, scene.camp.loadout.carrier_view(scene.camp.coin))
	if st.state == "closed":
		scene.extract_exit = here.exit_id
		scene.extract_t = 0.0
		return
	if scene.extract_exit != here.exit_id:
		scene.extract_exit = here.exit_id
		scene.extract_t = 0.0
	scene.extract_t += dt
	if scene.extract_t >= EXTRACT_TIME:
		Game.party.mark_out(Game.party.host().id, "extracted")
		scene.hud.notice("You slip out by %s." % here.exit_name, "good")
		scene.finish("extracted")
