class_name RaidScene
extends Node3D
## The raid in 3D. Builds the map from MapDb, puts you at your way in wearing your kit, gives the
## director's parties bodies, and runs the raid: the clock and the failing light, searching,
## freeing captives, eating and dressing wounds, and getting out. The parts are in game/raid/scene/,
## each holding a back-reference to this node and working on its fields: RaidBuilder, RaidSearching,
## RaidExits, RaidCaptives, RaidInteraction, RaidKit, RaidSoundscape, RaidEnding, RaidVitals, RaidDebugOptions.
## Run directly (no raid rolled at camp) it rolls one for itself, for testing:
##   godot --path . res://scenes/raid.tscn -- --raid-minutes=3

const HERALD_REACH := RaidSoundscape.HERALD_REACH
const EACH_SECOND := 1.0
const ARENA_MINUTES := 600.0   # the arena's clock: long enough never to matter
const DEATH_BY_NIGHT := "Night has fallen on you in the ruins. Nobody finds their way out in this."
const PARTY_ASKED_EVERY := 0.25   # seconds between looks at whether the rest of the party has built the raid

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
var sandbox: RaidSandbox      # the arena (--arena): an empty map, parties called up from its console
var console: ArenaConsole
var sync: RaidSync         # co-op (Net on): the raid kept in step with the other machines
var waiting := false       # the host is out and their party is not: the raid runs on until it is
var started := false       # the raid has begun: until it is built, and in a party until everyone has built it, nothing in it moves (_build, _begin)
var loading: LoadingScreen # what you look at until then
var me := 0                # your party member id (0 alone or hosting)
var vitals := Vitals.new()
var vitals_part: RaidVitals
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
var rng := RandomNumberGenerator.new()
var debug: RaidDebugOptions
var builder: RaidBuilder
var searching: RaidSearching
var way_out: RaidExits
var captives: RaidCaptives
var war_dealings: RaidWarDealings
var interaction: RaidInteraction
var kit: RaidKit
var soundscape: RaidSoundscape
var finale: RaidEnding
var log_file: RaidLogFile
var perf: RaidPerf
var _second := 0.0


func _ready() -> void:
	_build()


## Builds the raid behind the loading screen, a step at a time so the screen can say what is being
## done (RaidLoading): everything a raid reads from the disk is read; the world is raised; the walk
## grid is drawn from it; only then are you and everyone else stood in it. In a party the raid then
## waits until every machine has built it (_wait_for_the_party). Nothing moves until it begins.
func _build() -> void:
	var began := Time.get_ticks_msec()
	Game.ensure_campaign()
	camp = Game.campaign
	me = Net.me if Net.is_on() else 0
	if Game.raid == null:
		_roll_own_raid()
	raid = Game.raid
	director = Game.director
	rng.seed = raid.seed_value
	debug = RaidDebugOptions.new(self)
	if Args.has("--trace"):
		print("PRESENCE ", director.presence)
	builder = RaidBuilder.new(self)
	searching = RaidSearching.new(self)
	way_out = RaidExits.new(self)
	captives = RaidCaptives.new(self)
	war_dealings = RaidWarDealings.new(self)
	interaction = RaidInteraction.new(self)
	kit = RaidKit.new(self)
	soundscape = RaidSoundscape.new(self)
	finale = RaidEnding.new(self)
	log_file = RaidLogFile.new(self)
	perf = RaidPerf.new(self)
	vitals_part = RaidVitals.new(self)
	Raider.hold_all()
	var place := str(raid.map.name)
	loading = Game.loading_for(place)
	await loading.step(RaidLoading.SOUNDS, place)
	WarmUp.sounds()
	await loading.step(RaidLoading.ARMS, place)
	WarmUp.arms()
	await loading.step(RaidLoading.CLOTHES, place)
	WarmUp.clothes()
	await loading.step(RaidLoading.WORLD, place)
	builder.build_sky()
	debug.read()
	Raider.nav = null   # the last raid's walk grid: this one draws its own (RaidBuilder.true_the_grid)
	world = TileWorld.build(self, MapDb.layout(raid.map_id), raid.map, rng, camp.war.gone)
	builder.find_quest_targets()
	searching.place_containers()
	way_out.place()
	captives.place()
	war_dealings.place()
	await loading.step(RaidLoading.GRID, place)
	if world.dress:
		await builder.true_the_grid()
	await loading.step(RaidLoading.MEN, place)
	builder.spawn_player()
	_hold_the_player(true)
	if director:
		bridge = WarbandBridge.new()
		add_child(bridge)
		bridge.setup(self, director, raid, player)
		bridge.body_dropped.connect(searching.on_body_dropped)
		bridge.set_physics_process(false)
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	hud = RaidHud.new()
	ui_layer.add_child(hud)
	hud.setup(self)
	loot = InventoryScreen.new()
	ui_layer.add_child(loot)
	loot.closed.connect(searching.on_loot_closed)
	loot.used.connect(kit.on_item_used)
	war_dealings.open_screens(ui_layer)
	if director and director.sandbox:
		_open_arena()
	builder.apply_sky()
	debug.apply()
	if Net.is_on():
		sync = RaidSync.attach(self)
		await loading.step(RaidLoading.PARTY, place)
		await _wait_for_the_party()
	if perf.on:
		print("PERF LOAD %d ms to build the raid" % (Time.get_ticks_msec() - began))
	_begin()


## In a party the raid begins for everyone at once (PartyReady): the host waits until every guest
## has said it has built the raid, then gives the word; a guest says so and waits for the word.
func _wait_for_the_party() -> void:
	var waited := 0.0
	if sync.host:
		while is_inside_tree() and not PartyReady.host_may_begin(Net.guests(), sync.loaded, waited):
			loading.waiting_for(PartyReady.still_loading(Net.guests(), sync.loaded).map(func(member: int) -> String: return Net.name_of(member)))
			await get_tree().create_timer(PARTY_ASKED_EVERY).timeout
			waited += PARTY_ASKED_EVERY
		Net.to_guests("go", {})
		return
	Net.to_host("loaded", {})
	while is_inside_tree() and not PartyReady.guest_may_begin(sync.go, Net.guesting(), waited):
		loading.waiting_for([Net.name_of(0)])
		await get_tree().create_timer(PARTY_ASKED_EVERY).timeout
		waited += PARTY_ASKED_EVERY


## The raid begins: you and everyone in it are let go, the loading screen lifts.
func _begin() -> void:
	started = true
	Raider.release()
	_hold_the_player(false)
	if bridge:
		bridge.set_physics_process(true)
	_opening_lines()
	soundscape.start()
	loading.lift()
	Game.loading = null


## You stand still and cannot act while the raid is built round you (held), and are let go when it begins.
func _hold_the_player(held: bool) -> void:
	player.set_physics_process(not held)
	player.set_process_unhandled_input(not held)


## The arena: its console on the ` key, and the parties --spawn=a,b asks for (two: one against the other).
func _open_arena() -> void:
	sandbox = RaidSandbox.new(self)
	console = ArenaConsole.new()
	ui_layer.add_child(console)
	console.setup(sandbox)
	hud.notice("The arena. Press ` to call up parties.", "info")
	var asked := Args.list("--spawn")
	if asked.size() == 2:
		sandbox.call_fight(asked[0], asked[1])
	else:
		for id in asked:
			sandbox.call_up(id)


## Run on its own, the scene rolls a raid as the camp would (RaidLaunch), on the first built map
## from its first way in with seed 7 unless --map=, --start= or --seed= say otherwise. --war=order:3
## (or mamluks:5, or open, or over): the holy war's two sides are on the map and you are that far into that
## side's quests, the next in your hand (order:3:offered: not yet taken; order:6:assault: the casket
## just handed in; order:6:owed: the assault beaten; order:6:castle: the kit given and a raid gone by); --notice=N: the Host knows
## you this well (0..100); --breaks=N: you have broken through N times; --gang-respawn=S: a gang party gone is followed in about
## S seconds. --arena: the arena, an empty map where
## nobody comes but whom you call up from its console (RaidSandbox, ArenaConsole), and nothing ends it.
func _roll_own_raid() -> void:
	var map_id := Args.text("--map", MapDb.built()[0])
	var start_id := Args.text("--start", str(MapDb.get_map(map_id).starts[0].id))
	if Args.given("--notice"):
		camp.world.notice.level = Args.number("--notice")
	if Args.given("--breaks"):
		camp.world.notice.breaks = Args.whole("--breaks")
	Game.raid_seed = Game.fixed_seed if Game.fixed_seed >= 0 else 7
	var options := {}
	if Args.given("--war"):
		for side: String in HolyWar.SIDES:
			camp.world.influence[map_id][side] = CampaignDirector.CHURCH_SIDE_COMES
		var far := Args.text("--war").split(":")
		if far[0] in HolyWar.SIDES:
			_war_as_far_as(far[0], int(far[1]) if far.size() > 1 else 0, far[2] if far.size() > 2 else "")
		elif far[0] == "over":   # both sides gone: the camp struck, the abbey the bandits'
			camp.war.gone.assign(HolyWar.SIDES)
			camp.world.gangs.open_hold(Gangs.KINGS_HOLD)
			camp.world.gangs.advance_day(Dice.new(1))
	if Args.has("--arena"):
		options.sandbox = true
		options.minutes = ARENA_MINUTES
	Game.launch(map_id, start_id, options)
	if Args.given("--gang-respawn"):   # seconds, give or take a quarter: how soon a gang party gone is followed
		var s := Args.number("--gang-respawn")
		Game.director.bandits.replace_after = Vector2(s * 0.75, s * 1.25)


## Where a point on the map meets the ground: flat, but where the village's plan has a hill or a
## pit (Relief).
func ground(x: float, z: float) -> Vector3:
	return world.land.on_the_ground(Vector2(x, z)) if world else Vector3(x, 0.0, z)


## Nothing is told of the day's weather, of what is going round the camps or of who is held here:
## you see the one, and find out the rest.
func _opening_lines() -> void:
	if camp.mode == RunMode.HARDCORE:
		hud.notice("One life: if you fall here, your march ends.", "threat")


# ------------------------------------------------------------------ the raid running

func _physics_process(dt: float) -> void:
	if not started:
		return
	if ending != "":
		finale.step(dt)
		return
	if perf.on:
		perf.lap("between frames (the men, the physics, the drawing)")
		perf.each_frame()
	advance_world(dt)
	debug.each_frame(dt)
	vitals_part.tick(dt)
	kit.update_use(dt)
	perf.lap("vitals and kit")
	_second += dt
	if _second >= EACH_SECOND:
		_second -= EACH_SECOND
		_each_second()
	interaction.update_target()
	way_out.update_extraction(dt)
	perf.lap("what you look at, the way out")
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
	perf.lap("the clock, doors opened")
	if director == null:
		return
	var spots: Array[Vector2] = [player.map_pos()]
	if sync:
		spots = sync.player_spots()
	var began := Time.get_ticks_usec()
	director.tick(dt, spots)
	perf.dir_us += Time.get_ticks_usec() - began
	perf.lap("the director")
	for e in director.drain_events():   # what the parties are doing is not told: only what a man says
		if e.has("line"):
			hud.speak(str(e.who), str(e.line), str(e.faction))
			if sync:
				Net.to_guests("say", {"who": str(e.who), "line": str(e.line), "faction": str(e.faction)})
		if debug.trace:
			print("SAY t=%.0f %s" % [raid.elapsed, e.text])
	perf.lap("what is said")
	for b in director.drain_new_bands():
		bridge.arrive(b)
		soundscape.herald(b)
	perf.lap("parties arriving, heralded")


func finish(outcome: String) -> void:
	if director:
		director.bandits.settle_the_rest()   # the gangs' parties still out get away, before the log is written
	log_file.write(outcome)
	finale.finish(outcome)


## A guest whose host has gone: you make your way home with what you carry.
func host_gone() -> void:
	finale.host_gone()


func _each_second() -> void:
	if sandbox:
		sandbox.each_second()
	vitals_part.tell()
	perf.lap("vitals told")
	if Raider.nav and world.dress:
		world.dress.true_doors(Raider.nav)
	perf.lap("doors on the walk grid")
	debug.each_second()
	war_dealings.each_second()
	log_file.each_second()
	perf.lap("the raid's log")
	if perf.on:
		perf.each_second()
	builder.apply_sky()
	perf.lap("the sky")
	way_out.refresh()
	searching.refresh_props()
	perf.lap("the way out, things to search")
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


## The holy war brought to a point, for a raid run on its own (--war).
func _war_as_far_as(side: String, index: int, how: String) -> void:
	var war := camp.war
	if index <= 0:
		if how != "offered":
			war.take(side)
		return
	war.skip_to(side, index - 1)
	war.hand_in(side)
	if how == "":
		war.take(side)
	if how in ["owed", "castle"]:
		war.assault_over()
	if how == "castle":
		war.give_gear()
		war.after_raid()


# ------------------------------------------------------------------ input

func _unhandled_input(e: InputEvent) -> void:
	if not started:
		return
	if console and e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).keycode == KEY_QUOTELEFT:
		console.toggle()
		get_viewport().set_input_as_handled()
		return
	if ending != "":
		return
	if war_dealings.talking():
		if e.is_action_pressed("interact") or e.is_action_pressed("release_mouse"):
			war_dealings.talk.close()
			get_viewport().set_input_as_handled()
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


func _exit_tree() -> void:
	Raider.release()
	if is_instance_valid(loading) and Game.loading == loading:
		loading.lift()
		Game.loading = null
	if log_file:
		log_file.finish()
	if perf and perf.on:
		perf.summary()
