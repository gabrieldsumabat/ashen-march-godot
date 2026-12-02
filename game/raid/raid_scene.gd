class_name RaidScene
extends Node3D
## The raid in 3D. Builds the map from MapDb, puts you at your way in wearing your kit, gives the
## director's parties bodies, and runs the raid: the clock and the failing light, searching,
## freeing captives, eating and dressing wounds, and getting out. The parts are in game/raid/scene/,
## each holding a back-reference to this node and working on its fields: RaidBuilder, RaidSearching,
## RaidExits, RaidCaptives, RaidInteraction, RaidKit, RaidSoundscape, RaidEnding, RaidDebugOptions.
## Run directly (no raid rolled at camp) it rolls one for itself, for testing:
##   godot --path . res://scenes/raid.tscn -- --raid-minutes=3

const INTERACT_RANGE := RaidInteraction.INTERACT_RANGE
const EXTRACT_TIME := RaidExits.EXTRACT_TIME
const END_DELAY := RaidEnding.END_DELAY
const HERALD_REACH := RaidSoundscape.HERALD_REACH
const SPRINT_HUNGER := 2.0         # how much faster a run empties you of food and water
const EACH_SECOND := 1.0
const DEATH_BY_NIGHT := "Night has fallen on you in the ruins. Nobody finds their way out in this."

var raid: RaidState
var director: RaidDirector
var camp: Campaign
var player: Player
var bridge: WarbandBridge
var world: TileWorld
var hud: RaidHud
var loot: InventoryScreen
var ui_layer: CanvasLayer
var _pause: PauseMenu
var sync: RaidSync         # co-op (Net on): the raid kept in step with the other machines
var waiting := false       # the host is out and their party is not: the raid runs on until it is
var me := 0                # your party member id (0 alone or hosting)
var vitals := Vitals.new()
var using := {}            # an item being used: {"item", "grid", "t", "dur", "health"}
var props := {}            # container id -> ContainerProp
var exits: Array[ExitMarker] = []
var captive_props := {}    # captive key -> CaptiveProp
var wanted := {}           # item ids active quests want
var visit_targets := {}    # zone id -> zone dict, for active "visit" objectives on this map
var target := {}           # what E acts on: {"kind", "id", "label", "colour"}
var extract_exit := ""
var extract_t := 0.0
var zone := ""
var ending := ""
var sky: RaidSky
var rng := RandomNumberGenerator.new()
var ambience: Ambience
var debug: RaidDebugOptions
var builder: RaidBuilder
var searching: RaidSearching
var way_out: RaidExits
var captives: RaidCaptives
var interaction: RaidInteraction
var kit: RaidKit
var soundscape: RaidSoundscape
var finale: RaidEnding
var _second := 0.0
var _empty := {}          # "energy" / "water" -> run out (told once each time it happens)


func _ready() -> void:
	Game.ensure_campaign()
	camp = Game.campaign
	me = Net.me if Net.is_on() else 0
	if Game.raid == null:
		_roll_own_raid()
	raid = Game.raid
	director = Game.director
	rng.seed = raid.seed_value
	debug = RaidDebugOptions.new(self)
	builder = RaidBuilder.new(self)
	searching = RaidSearching.new(self)
	way_out = RaidExits.new(self)
	captives = RaidCaptives.new(self)
	interaction = RaidInteraction.new(self)
	kit = RaidKit.new(self)
	soundscape = RaidSoundscape.new(self)
	finale = RaidEnding.new(self)
	sky = RaidSky.build(self, raid.weather)
	debug.read()
	Raider.nav = null   # the last raid's walk grid: this one draws its own (RaidBuilder.true_the_grid)
	world = TileWorld.build(self, MapDb.layout(raid.map_id), raid.map, rng)
	if world.dress:
		builder.true_the_grid.call_deferred()
	builder.find_quest_targets()
	searching.place_containers()
	way_out.place()
	captives.place()
	builder.spawn_player()
	if director:
		bridge = WarbandBridge.new()
		add_child(bridge)
		bridge.setup(self, director, raid, player)
		bridge.body_dropped.connect(searching.on_body_dropped)
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	hud = RaidHud.new()
	ui_layer.add_child(hud)
	hud.setup(self)
	loot = InventoryScreen.new()
	ui_layer.add_child(loot)
	loot.closed.connect(searching.on_loot_closed)
	loot.used.connect(kit.on_item_used)
	_opening_lines()
	soundscape.start()
	builder.apply_sky()
	debug.apply()
	if Net.is_on():
		sync = RaidSync.attach(self)


## Run on its own, the scene rolls a raid as the camp would (RaidLaunch), on the first built map
## from its first way in with seed 7 unless --map=, --start= or --seed= say otherwise. --church=order
## or mamluks: that side holds the church, the other comes against it; --notice=N: the Host knows
## you this well (0..100); --breaks=N: you have broken through N times.
func _roll_own_raid() -> void:
	var map_id := Args.text("--map", MapDb.built()[0])
	var start_id := Args.text("--start", str(MapDb.get_map(map_id).starts[0].id))
	if Args.given("--notice"):
		camp.world.notice.level = Args.number("--notice")
	if Args.given("--breaks"):
		camp.world.notice.breaks = Args.whole("--breaks")
	Game.raid_seed = Game.fixed_seed if Game.fixed_seed >= 0 else 7
	Game.launch(map_id, start_id, {"church_holder": Args.text("--church")} if Args.given("--church") else {})


## Where a point on the map meets the ground: the browser version's maps are flat, so walls, props
## and plants all stand at y = 0.
func ground(x: float, z: float) -> Vector3:
	return Vector3(x, 0.0, z)


## Nothing is told of the day's weather, of what is going round the camps or of who is held here:
## you see the one, and find out the rest.
func _opening_lines() -> void:
	if camp.mode == RunMode.HARDCORE:
		hud.notice("One life: if you fall here, your march ends.", "threat")


# ------------------------------------------------------------------ the raid running

func _physics_process(dt: float) -> void:
	if ending != "":
		finale.step(dt)
		return
	advance_world(dt)
	debug.each_frame(dt)
	vitals.tick(dt * (SPRINT_HUNGER if player.sprinting else 1.0), player.body.ruined("belly"))
	player.stamina_regen_mult = vitals.breath_recovery_mult()   # hunger and thirst slow it; a load slows only your feet (Burden)
	player.max_stamina = player.full_breath * vitals.breath_cap_mult()   # starving: half your breath
	player.stamina = minf(player.stamina, player.max_stamina)
	var thirst := vitals.thirst_per_second() * dt
	if thirst > 0.0 and not player.dead:
		for limb in Body.LIMBS:
			player.body.hurt(limb, thirst)
	kit.update_use(dt)
	_second += dt
	if _second >= EACH_SECOND:
		_second -= EACH_SECOND
		_each_second()
	interaction.update_target()
	way_out.update_extraction(dt)
	if player.dead:
		finish("died")
	elif raid.is_over():
		hud.notice(DEATH_BY_NIGHT, "threat")
		player.dead = true
		player.on_death(null)
		finish("died")


## The clock, and the director and its parties (on the host, or alone; a guest's men are the host's).
func advance_world(dt: float) -> void:
	raid.advance(dt)
	interaction.raiders_open_doors()
	if director == null:
		return
	director.host.bleeding = player.body != null and not (player.body.light.is_empty() and player.body.heavy.is_empty())
	var spots: Array[Vector2] = [player.map_pos()]
	if sync:
		spots = sync.player_spots()
	director.tick(dt, spots)
	for e in director.drain_events():   # what the parties are doing is not told: only what a man says
		if e.has("line"):
			hud.speak(str(e.who), str(e.line), str(e.faction))
			if sync:
				Net.to_guests("say", {"who": str(e.who), "line": str(e.line), "faction": str(e.faction)})
		if debug.trace:
			print("SAY t=%.0f %s" % [raid.elapsed, e.text])
	for b in director.drain_new_bands():
		bridge.spawn(b)
		soundscape.herald(b)


func finish(outcome: String) -> void:
	finale.finish(outcome)


## A guest whose host has gone: you make your way home with what you carry.
func host_gone() -> void:
	finale.host_gone()


func _each_second() -> void:
	_tell_vitals()
	if Raider.nav and world.dress:
		world.dress.true_doors(Raider.nav)
	debug.each_second()
	builder.apply_sky()
	way_out.refresh()
	searching.refresh_props()
	var here := MapDb.zone_at(raid.map_id, player.map_pos())
	if here != zone:
		zone = here
		if here != "":
			var first := raid.record_visit(me, here)
			var name := MapDb.zone_name(raid.map_id, here)
			if visit_targets.has(here) and first:
				hud.notice("You stand in %s. A quest wanted you here." % name, "quest")
				visit_targets.erase(here)
			hud.show_place(name)


## The moment you run out of food or water, what it costs you, once each time.
func _tell_vitals() -> void:
	for which: String in ["energy", "water"]:
		var empty := vitals.level(which) == "empty"
		if empty and not _empty.get(which, false):
			hud.notice("You are starving: your breath is half what it was, and slow to come back. Eat something." if which == "energy" else "You are parched, and your limbs are weakening. Drink something.", "bad")
		_empty[which] = empty


# ------------------------------------------------------------------ input

func _unhandled_input(e: InputEvent) -> void:
	if ending != "":
		return
	if e.is_action_pressed("interact"):
		if loot.visible:
			loot.close()
		elif not target.is_empty():
			interaction.interact()
	elif e.is_action_pressed("inventory"):
		if loot.visible:
			loot.close()
		elif not player.dead:
			searching.open_window(null)
	elif e.is_action_pressed("release_mouse"):
		if loot.visible:
			loot.close()
		elif hud.show_map:
			hud.show_map = false
		else:
			pause_menu()
	elif loot.visible or player.dead:
		return
	elif e.is_action_pressed("treat"):
		kit.begin_use(ItemUse.treat_worst(camp.loadout.carry_grids(), player.body))
	elif e.is_action_pressed("map"):
		hud.show_map = not hud.show_map
	else:
		for i in 9:
			if e.is_action_pressed("quick_%d" % (i + 1)):
				kit.begin_use(ItemUse.quick(i + 1, camp.loadout.carry_grids(), player.body, camp.loadout.item_in("weapon")))
				break


## Esc: the pause menu. Alone, the raid stops while it is open; with a party it runs on, and you
## stand still meanwhile.
func pause_menu() -> void:
	if _pause:
		return
	player.frozen = true
	player.raise_guard(false)
	_pause = PauseMenu.open(ui_layer, true, not Net.is_on())
	_pause.resumed.connect(func() -> void:
		_pause = null
		if ending == "" and not loot.visible:
			player.frozen = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)


# ------------------------------------------------------------------ co-op (RaidSync)

func free_captive_for(key: String, member: int) -> bool:
	return captives.free_for(key, member)


func captive_freed(key: String, by: int) -> void:
	captives.freed(key, by)


func herald_at(faction: String, pos: Vector2, voice_id: int) -> void:
	soundscape.herald_at(faction, pos, voice_id)


func refresh_prop(container_id: String) -> void:
	searching.refresh_prop(container_id)


func add_body_prop(c: RaidContainer) -> void:
	searching.add_body_prop(c)


func opened_by_host(container_id: String, used_key: String) -> void:
	searching.opened_by_host(container_id, used_key)
