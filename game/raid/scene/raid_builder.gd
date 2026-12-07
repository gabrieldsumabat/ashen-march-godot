class_name RaidBuilder
extends RefCounted
## Setting the raid up: what the active quests want from this map, you at your way in wearing your
## kit, the light of the sky, and the settling of the built world once it has stood a moment (what
## can be searched moved off furniture and out of doorways, and the grid the men find their way over
## drawn from what really stands there).

const PLAYER_LIFT := Vector3(0, 0.2, 0)
const PARTY_SPACING := 1.4      # metres between party members coming in side by side
const SETTLE_FRAMES := 2        # physics frames the world stands before it is settled
const NAV_REPORT := "NAV drawn in %d ms: %d of %d cells shut; %d men stood where no man can, and were moved"

var scene: RaidScene
var sky: RaidSky


func _init(owner_scene: RaidScene) -> void:
	scene = owner_scene


func find_quest_targets() -> void:
	var camp := scene.camp
	scene.wanted = camp.quests.wanted(camp)
	for zone_id in camp.quests.places_to_visit(camp, scene.raid.map_id):
		var z := MapDb.zone_in(scene.raid.map, zone_id)
		if not z.is_empty():
			scene.visit_targets[zone_id] = z


func spawn_player() -> void:
	var raid := scene.raid
	var camp := scene.camp
	var debug := scene.debug
	var player := Player.new()
	scene.player = player
	player.dice = Dice.new(raid.seed_value).fork("you")
	player.arena_controls = false
	scene.add_child(player)
	var start := MapDb.start_def(raid.map_id, raid.start_id)
	var at: Vector2 = start.get("pos", Vector2.ZERO)
	player.global_position = scene.ground(at.x, at.y) + PLAYER_LIFT
	var hub: Vector2 = raid.map.anchors.hub
	player.yaw = atan2(-(hub.x - at.x), -(hub.y - at.y))
	if scene.me > 0:   # a party comes in side by side, not in one spot
		player.global_position += Basis(Vector3.UP, player.yaw) * Vector3(PARTY_SPACING * scene.me, 0, 0)
	var rig := camp.loadout.weapon_rig()
	player.equip(rig if rig != "" else "axe", camp.loadout.weapon_model())
	player.armor = "none"   # a body takes blows part by part, through what is worn on each (Fighter.worn)
	scene.kit.refresh_gear()
	player.shield_split.connect(scene.kit.on_shield_split)
	player.take_up(camp.progress)
	player.body = Body.from_fractions(camp.wounds, float(player.mods.health))
	player.body.bleed_mult = float(player.mods.bleed)
	scene.vitals.drain = float(player.mods.hunger)
	player.sync_health()
	player.wounded.connect(scene.kit.on_wounded)
	if debug.at.x < INF:
		player.global_position = scene.ground(debug.at.x, debug.at.y) + PLAYER_LIFT
		player.yaw = deg_to_rad(debug.face)
	player.bot = debug.still
	player.torch_out = Args.has("--torch")


func build_sky() -> void:
	sky = RaidSky.build(scene, scene.raid.weather)


func apply_sky() -> void:
	var now := scene.raid.sky()
	Raider.night = float(now.t)
	scene.world.set_horizon(sky.apply(now))


## Once the world has stood for a moment, whatever can be searched is moved off anything that
## really stands where the map put it and out of every doorway (TileWorld.settle_containers: no
## barrel inside a bench, none in the hall's door), the grid drawn from a village's plan is
## corrected by what really stands in it (VillageDress.correct), and the grid men find their way
## over is drawn from the walls, furniture, fences and trunks themselves (VillageDress.walk_grid,
## about 0.8 s): raiders then walk round a table as they do a wall, and in at the doors. A man the
## director set down inside a wall is stood on the open ground beside it.
func true_the_grid() -> void:
	var raid := scene.raid
	for i in SETTLE_FRAMES:
		await scene.get_tree().physics_frame
	var moved := scene.world.settle_containers()
	for id: String in moved:
		var at: Vector2 = moved[id]
		if raid.container(id):
			raid.container(id).pos = at
		if scene.props.has(id):
			(scene.props[id] as Node3D).global_position = scene.ground(at.x, at.y)
	if scene.world.dress == null:
		return
	scene.world.dress.correct(MapDb.layout(raid.map_id), MapDb.village(raid.map_id))
	var began := Time.get_ticks_msec()
	Raider.nav = scene.world.dress.walk_grid(MapDb.village(raid.map_id))
	var moved_men := 0
	for f in scene.get_tree().get_nodes_in_group("fighters"):
		if f is Raider and (f as Raider).reseat():
			moved_men += 1
	Raider.hold_a_frame()   # the world has just been settled under them
	if scene.debug.trace or scene.perf.on:
		print(NAV_REPORT % [Time.get_ticks_msec() - began, Raider.nav.shut.count(1), Raider.nav.shut.size(), moved_men])
	if Args.given("--navmap"):
		scene.debug.print_nav(Args.vec2("--navmap"))
	if Args.has("--rules"):
		scene.debug.check_rules()
