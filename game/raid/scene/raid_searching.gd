class_name RaidSearching
extends RefCounted
## Everything that can be gone through in the raid: the containers set out on the map and the bodies
## that fall on it, the window you search them in (and what it does to your kit, your lock and the
## fallen man himself when you close it), and the extra a sharp eye finds the first time in a place.
## A guest's containers are opened by the host (RaidSync) and handed over here.

const BODY_GAP := 3.0               # metres: a fallen man this near a body's place is the one it came from
const SCAVENGING_GAIN := 3.0
const RUMMAGE_DB := -2.0
const RUMMAGE_AGAIN_DB := -5.0
const RUMMAGE_AGAIN_AFTER := 0.35
const OPEN_DB := -4.0
const SOUND_REACH := 20.0
const CLOTH_DB := -10.0
const KEY_DB := -4.0
const LOCKED_DB := -6.0
const CASKET := "gilded_casket"

var scene: RaidScene
var _searched_here := {}   # a guest: containers you have gone through yourself (your eye for them)
var _corpses := {}         # a body's container id -> the fallen Raider it is


func _init(owner_scene: RaidScene) -> void:
	scene = owner_scene


func place_containers() -> void:
	for c: RaidContainer in scene.raid.containers.values():
		add_prop(c)


## A container in the world; one placed with the map is turned any which way, a body lies as it fell.
func add_prop(c: RaidContainer, turned := true) -> void:
	var p := ContainerProp.new()
	scene.add_child(p)
	p.build(c)
	p.global_position = scene.ground(c.pos.x, c.pos.y)
	if turned:
		p.rotation.y = scene.rng.randf() * TAU
	p.refresh(c, scene.wanted)
	scene.props[c.id] = p


func refresh_props() -> void:
	for id in scene.props:
		var c := scene.raid.container(id)
		if c:
			(scene.props[id] as ContainerProp).refresh(c, scene.wanted)


func on_body_dropped(container_id: String) -> void:
	var c := scene.raid.container(container_id)
	if c:
		add_prop(c, false)


## Search what you aim at (on a guest, ask the host to): the host's raid says whether it is yours.
func interact_container(id: String) -> void:
	var raid := scene.raid
	var hud := scene.hud
	var loadout := scene.camp.loadout
	var first := not raid.container(id).searched if raid.container(id) else false
	var res := raid.open_container(id, 0, loadout.carrier_view(scene.camp.coin))
	if not res.ok:
		hud.notice(res.reason, "threat")
		Sounds.flat(scene, "lock", LOCKED_DB)
		return
	if res.used_key != "" and loadout.use_key(res.used_key):
		hud.notice("The %s turns, and stays in the lock." % ItemDb.display_name(res.used_key), "info")
		Sounds.flat(scene, "lock", KEY_DB)
		if scene.sync and scene.sync.host:
			scene.sync.containers.tell_turned(res.used_key)
	if first:
		search_first(raid.container(id))
	search(raid.container(id))


## The first time you go through a place your eye for it may turn up something more (Scavenging,
## Light Fingers), and your scavenging grows by every place you go through.
func search_first(c: RaidContainer) -> void:
	var player := scene.player
	player.gain("scavenging", SCAVENGING_GAIN)
	var dice := Dice.new(scene.raid.seed_value).fork("eye " + c.id)
	if c.kind == "body" or not LootTables.TABLES.has(c.kind) or not dice.chance(float(player.mods.get("find", 0.0))):
		return
	var more := LootRoller.roll(c.kind, scene.raid.tier, dice)
	if not more.is_empty():
		LootRoller.fill(c.grid, [more[0]] as Array[Item])
		scene.hud.notice("Your eye finds something more in it.", "good")


## Opening something to search it: a lid lifts on its hinge; a body or a sack is gone through by
## hand, a rustle and another as the hands go deeper.
func search(c: RaidContainer) -> void:
	var at := scene.player.global_position + scene.player.facing()
	if c.by_hand():
		Sounds.at(scene, "rummage", at, RUMMAGE_DB, SOUND_REACH)
		scene.get_tree().create_timer(RUMMAGE_AGAIN_AFTER).timeout.connect(func() -> void: Sounds.at(scene, "rummage", at, RUMMAGE_AGAIN_DB, SOUND_REACH))
	else:
		Sounds.at(scene, "open", at, OPEN_DB, SOUND_REACH)
	open_window(c)


func open_window(c: RaidContainer) -> void:
	var player := scene.player
	Sounds.flat(scene, "cloth", CLOTH_DB)
	player.frozen = true
	player.raise_guard(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	scene.loot.open(c, scene.camp.loadout, scene.wanted, scene.vitals, player.body)


func on_loot_closed(c: RaidContainer) -> void:
	var sync := scene.sync
	scene.kit.refresh_gear()
	strip_corpse(c)
	if scene.bridge and c and c.kind != "body" and c.grid.count(CASKET) == 0 and scene.camp.loadout.all_items().any(func(it: Item) -> bool: return it.id == CASKET):
		scene.bridge.casket_lifted(scene.player.map_pos())
	if c and sync and not sync.host:
		sync.closed(c)
	if c:
		scene.raid.release_container(c.id, scene.me)
		if scene.props.has(c.id):
			(scene.props[c.id] as ContainerProp).refresh(c, scene.wanted)
	scene.player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	scene.way_out.refresh()


## A container changed elsewhere (a guest searched it, or the host told a guest of it).
func refresh_prop(container_id: String) -> void:
	var c := scene.raid.container(container_id)
	strip_corpse(c)
	if c and scene.props.has(container_id):
		(scene.props[container_id] as ContainerProp).refresh(c, scene.wanted)


## A body the host dropped, on a guest's machine.
func add_body_prop(c: RaidContainer) -> void:
	if not scene.props.has(c.id):
		add_prop(c, false)


## A guest: the host has given you the container to search (with a key turned in its lock).
func opened_by_host(container_id: String, used_key: String) -> void:
	var c := scene.raid.container(container_id)
	if c == null or scene.ending != "" or scene.player.dead:
		return
	if used_key != "" and scene.camp.loadout.use_key(used_key):
		scene.hud.notice("The %s turns, and stays in the lock." % ItemDb.display_name(used_key), "info")
		Sounds.flat(scene, "lock", KEY_DB)
	c.claimed_by = scene.me
	if not _searched_here.has(container_id):
		_searched_here[container_id] = true
		search_first(c)
	search(c)


## A body that has been searched is seen in what was left on it: the fallen man it is loses what
## was taken off him.
func strip_corpse(c: RaidContainer) -> void:
	if c == null or c.kind != "body":
		return
	var fallen: Variant = _corpses.get(c.id)
	if typeof(fallen) != TYPE_OBJECT or not is_instance_valid(fallen):
		fallen = _fallen_at(c.pos)
		_corpses[c.id] = fallen
	if fallen != null:
		(fallen as Raider).strip_to(c.gear)


## The dead man lying nearest a place, if one lies within a few paces that no body has claimed.
func _fallen_at(at: Vector2) -> Raider:
	var nearest: Raider = null
	var best := BODY_GAP
	for child in scene.get_children():
		if not (child is Raider) or not (child as Raider).dead or _corpses.values().has(child):
			continue
		var p := (child as Raider).global_position
		var d := Vector2(p.x, p.z).distance_to(at)
		if d < best:
			best = d
			nearest = child
	return nearest
