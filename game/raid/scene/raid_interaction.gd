class_name RaidInteraction
extends RefCounted
## What E does: finding the one thing you are looking at that can be acted on (a door, something to
## search, a captive to cut loose), putting it in RaidScene.target for the HUD, and acting on it.
## Raiders do not stand at a shut door either: one who comes up to it throws it open.

const INTERACT_RANGE := 2.6
const DOOR_REACH := 2.6
const DOOR_SCORE := 2.6     # how a door ranks against things to search (_aim_score): one looked at squarely comes before it
const RAIDER_DOOR_REACH := 1.5
const RAIDER_CHEST := Vector3(0, 1.0, 0)
const CONTAINER_AIM := Vector3(0, 0.5, 0)
const CAPTIVE_AIM := Vector3(0, 0.6, 0)
const MIN_FACING := 0.55    # how squarely something must be ahead to be aimed at beyond arm's length
const ARM_LENGTH := 1.2
const FACING_WEIGHT := 2.0
const DOOR_SOUND_DB := -10.0

var scene: RaidScene


func _init(owner_scene: RaidScene) -> void:
	scene = owner_scene


## A door in reach that he is looking at, or null.
func _door_ahead() -> Door:
	if scene.world.dress == null:
		return null
	var cam := scene.player.cam
	var eye := cam.global_position
	var ask := PhysicsRayQueryParameters3D.create(eye, eye - cam.global_transform.basis.z * DOOR_REACH, Fighter.LAYER_WORLD)
	var hit := scene.get_world_3d().direct_space_state.intersect_ray(ask)
	return Door.of(hit.collider) if not hit.is_empty() else null


## Raiders do not stand at a shut door: one who comes up to it throws it open.
func raiders_open_doors() -> void:
	if scene.world.dress == null or scene.bridge == null:
		return
	for band: Array in scene.bridge.bodies.values():
		for r: Variant in band:
			if is_instance_valid(r) and not (r as Raider).dead:
				var door := scene.world.dress.shut_door_by((r as Raider).global_position + RAIDER_CHEST, RAIDER_DOOR_REACH)
				if door:
					door.use((r as Raider).global_position)


func update_target() -> void:
	var player := scene.player
	scene.target = {}
	if player.dead or scene.loot.visible or scene.war_dealings.talking():
		return
	var eye := player.cam.global_position
	var fwd := -player.cam.global_transform.basis.z
	var best := INF
	var door := _door_ahead()
	if door:
		best = DOOR_SCORE   # anything to search that he is looking at more squarely comes first
		scene.target = {"kind": "door", "id": "", "door": door, "label": "Shut the door" if door.swing.open else "Open the door", "colour": Palette.COLD}
	for id in scene.props:
		var p: ContainerProp = scene.props[id]
		var c := scene.raid.container(id)
		if c == null:
			continue
		var score := _aim_score(eye, fwd, p.global_position + CONTAINER_AIM)
		if score < best:
			best = score
			var state := ContainerProp.state_of(c, scene.wanted)
			var verb := "Unlock and search" if state == "locked" else "Search"
			scene.target = {"kind": "container", "id": id, "label": "%s: %s" % [verb, c.label], "colour": Palette.CONTAINER[state]}
	for key in scene.captive_props.keys():
		var held: Variant = scene.captive_props[key]
		if not is_instance_valid(held):
			scene.captive_props.erase(key)   # got away: gone from the map
			continue
		var cp := held as CaptiveProp
		if cp.freed:
			continue
		var score := _aim_score(eye, fwd, cp.global_position + CAPTIVE_AIM)
		if score < best:
			best = score
			scene.target = {"kind": "captive", "id": key, "label": "Cut loose: %s" % cp.captive_name, "colour": Palette.COLD}
	for t: Dictionary in scene.war_dealings.targets():
		var score := _aim_score(eye, fwd, t.at, float(t.get("reach", INTERACT_RANGE)))
		if score < best:
			best = score
			scene.target = t


## Lower is better; INF when out of reach or behind you. reach: how far off it can be acted on.
func _aim_score(eye: Vector3, fwd: Vector3, at: Vector3, reach := INTERACT_RANGE) -> float:
	var to := at - eye
	var flat := Vector2(to.x, to.z).length()
	if flat > reach:
		return INF
	var facing := fwd.dot(to.normalized())
	if facing < MIN_FACING and flat > ARM_LENGTH:
		return INF
	return flat * (FACING_WEIGHT - facing)


## E on whatever update_target found.
func interact() -> void:
	var target := scene.target
	var sync := scene.sync
	if target.kind == "door":
		(target.door as Door).use(scene.player.global_position)
		Sounds.flat(scene, "lock", DOOR_SOUND_DB)
		return
	if target.kind in ["warman", "burn"]:
		scene.war_dealings.act(target)
		return
	if sync and not sync.host:
		if target.kind == "captive":
			sync.ask_free(target.id)
		else:
			sync.ask_open(target.id)   # the host's raid says whether it is yours to search (opened_by_host)
		return
	if target.kind == "captive":
		scene.captives.free_captive(target.id)
		return
	scene.searching.interact_container(target.id)
