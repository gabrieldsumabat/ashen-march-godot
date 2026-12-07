class_name TutorialScene
extends "res://scenes/lookdev.gd"
## The tutorial, a place of its own before a campaign (Game.start_tutorial): the Grey Company's
## camp in a clearing north of Dunmere, on the day the Duke came. What happens is Prologue's (the
## ring's lessons are Drill's); this stands it up: you, the captain's ring (TutorialRing), the
## Company and the Duke's men (TutorialField), the way out down the south track, and the HUD.
## Getting out begins the campaign, and so does falling in the fight: the tutorial is cut short
## there and never played over (the user, 2026-12-07).
## For captures and checks: --lesson=<id> begins the ring at that lesson; --stage=fight begins at
## the scouts; --night=0..1 how far night has fallen (0: dusk); --at=x,z stands you there; --untouched: no blow reaches you;
## --trace prints each lesson and each turn of the day (TUTORIAL lines); --bot goes through the
## ring on its own (TutorialBot); --perf prints what it costs the machine (TutorialPerf);
## --no-hud for a picture of the place.

const PLACE := "the Grey Company's camp"
const RING_AT := CLEARING + Vector3(5.0, 0, 0.5)
const EXIT_AT := CLEARING + Vector3(0, 0, 38.0)
const FIGHT_START := CLEARING + Vector3(0.5, 0, 5.0)   # where you stand when the scene is begun at the fight (--stage=fight)
const START_HEIGHT := 0.1
const WEAPON := "arming_sword"
const WORN := "gambeson"
## The raid's own dusk (RaidSky), which fills its shadows: under the look-dev scene's low sun the
## men and the ground near you were black (the user, 2026-12-07: dark, but "the player should not
## be radiating darkness").
const NIGHT_FALLEN := 0.0
const ENDS_AFTER := 3.5        # seconds the last words stand before the scene is left
const HOLD_THEM_AFTER := 3.0   # seconds after the scout's cry before the captain sends you off
const TRACE_FOES_AFTER := 4.0   # seconds after a turn of the day that --trace prints who each Company man is on
const SHADOWS_WITHIN := 26.0   # metres from the fire within which the wood casts shadows
const WIND := 0.35             # a clear evening's
const FIRE_CLOSE := RaidSoundscape.FIRE_CLOSE
const FIRE_SPAN := RaidSoundscape.FIRE_SPAN

var day := Prologue.new()
var player: Player
var ring: TutorialRing
var field: TutorialField
var hud: TutorialHud
var way_out: ExitMarker
var loading: LoadingScreen
var started := false
var _layer: CanvasLayer
var _pause: PauseMenu
var _ending := ""          # Prologue.AWAY or FELL once the scene is on its way to the campaign
var _end_t := 0.0
var _trace := false
var _bot: TutorialBot
var _perf: TutorialPerf


func _ready() -> void:
	Raider.tokens.clear()
	Raider.layout = null
	Raider.nav = null
	Raider.land = Relief.new()
	Raider.max_attackers = 1
	Raider.hold_all()
	_trace = Args.has("--trace")
	FightTrace.on = _trace
	loading = Game.loading_for(PLACE)
	await loading.step(RaidLoading.SOUNDS, PLACE)
	WarmUp.sounds()
	await loading.step(RaidLoading.ARMS, PLACE)
	WarmUp.arms()
	await loading.step(RaidLoading.CLOTHES, PLACE)
	WarmUp.clothes()
	await loading.step(RaidLoading.WORLD, PLACE)
	rng.seed = 7
	var sky := RaidSky.build(self, "clear")
	_world()
	world.set_horizon(sky.apply({"from": "dusk", "to": "night", "t": clampf(Args.number("--night", NIGHT_FALLEN), 0.0, 1.0)}))
	if Args.text("--stage") == "fight":
		day.begin_fight()
	elif Args.given("--lesson"):
		day.drill.skip_to(Args.text("--lesson"))
	await loading.step(RaidLoading.MEN, PLACE)
	_stand_player()
	_place_way_out()
	field = TutorialField.new(self)
	field.muster_company()
	ring = TutorialRing.new(self)
	ring.build()
	_layer = CanvasLayer.new()
	add_child(_layer)
	hud = TutorialHud.new()
	_layer.add_child(hud)
	hud.setup(self)
	hud.visible = not Args.has("--no-hud")
	Fighter.blow_heard = ring.on_blow
	_open_air()
	if Args.has("--perf"):
		_perf = TutorialPerf.new(self)
	if Args.has("--bot"):
		_bot = TutorialBot.new(self)
	Raider.release()
	loading.lift()
	Game.loading = null
	started = true
	if day.in_fight():
		_turned(Prologue.SKIRMISH)
	else:
		ring.begin_lesson()


## What the camp sounds like: open air, the fire where it burns, the wind, and the fight's drone
## once the Duke's men are on the field. The echo the last place left (the main menu's is a
## cellar's: the user, 2026-12-07, "super echoy") and the map it muffled sounds by are put away.
func _open_air() -> void:
	Sounds.setup()
	Sounds.layout = world.layout
	Sounds.listener = player
	Sounds.set_roofed(0.0)
	var ambience := Ambience.new()
	ambience.state_of = _sound_here
	for f in world.flames:
		ambience.fire_spots.append(f[0])
	add_child(ambience)


func _sound_here() -> Dictionary:
	var here := player.map_pos()
	var fire_d := INF
	for f in world.flames:
		fire_d = minf(fire_d, here.distance_to(Vector2(f[0].x, f[0].z)))
	return {"shelter": 0.0, "fire": clampf(1.0 - (fire_d - FIRE_CLOSE) / FIRE_SPAN, 0.0, 1.0), "wind": WIND,
		"tension": 1.0 if day.in_fight() else 0.0, "dusk": NIGHT_FALLEN}


## The camp's clearing and its wood. Only what grows near the clearing casts a shadow: every tree,
## fern and tuft of the wood drawn again into the sun's shadows cost two frames in three (47 frames
## a second against 135, measured 2026-12-07), and at dusk no shadow is seen that far into it.
func _world(wooded := true) -> void:
	var middle := Vector2(CLEARING.x, CLEARING.z)
	var layout := ClearingGrid.build(SIDE, TILE, middle, BARE, TREES_FROM, wooded, rng)
	world = TileWorld.build(self, layout, {"buildings": [], "containers": []}, rng)
	var within := SHADOWS_WITHIN
	for node in find_children("*", "MultiMeshInstance3D", true, false):
		var plants := node as MultiMeshInstance3D
		var at := plants.global_transform * plants.get_aabb().get_center()
		if Vector2(at.x, at.z).distance_to(middle) > within:
			plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _stand_player() -> void:
	player = Player.new()
	player.arena_controls = false
	add_child(player)
	var at := FIGHT_START if day.in_fight() else RING_AT + Vector3(0, 0, TutorialRing.RADIUS - 1.0)
	var asked := Args.vec2("--at")
	if asked.x < INF:
		at = Vector3(asked.x, 0, asked.y)
	player.global_position = ground(at.x, at.z) + Vector3(0, START_HEIGHT, 0)
	player.invincible = Args.has("--untouched")
	player.armor = "none"
	player.worn = {"body": Item.make(WORN)}
	player.body = Body.new()
	player.body.bleed_mult = 0.0   # nothing here to bind a wound with: no wound bleeds you out
	player.sync_health()
	player.weapon_item = Item.make(WEAPON)
	player.equip(str(player.weapon_item.def().rig), str(player.weapon_item.def().get("model", "")))


func _place_way_out() -> void:
	way_out = ExitMarker.new()
	add_child(way_out)
	way_out.build({"id": "south_road", "name": Prologue.EXIT_NAME})
	way_out.global_position = ground(EXIT_AT.x, EXIT_AT.z)


func _process(dt: float) -> void:
	if _perf and started:
		_perf.each_frame(dt)


func _physics_process(dt: float) -> void:
	if not started:
		return
	if _ending != "":
		_end_t += dt
		if _end_t >= ENDS_AFTER:
			_leave()
		return
	if day.stage == Prologue.RING:
		ring.tick(dt)
		if _bot:
			_bot.tick(dt)
	field.tick(dt)
	var turned := day.advance(dt, {"scouts": field.scouts_standing(), "warned": field.warned, "at_exit": at_way_out(), "dead": player.dead})
	if turned != "":
		_turned(turned)


func trace_on() -> bool:
	return _trace


func at_way_out() -> bool:
	var to := way_out.global_position - player.global_position
	return Vector2(to.x, to.z).length() <= ExitMarker.RADIUS


## The day has turned: what is said, who comes, and how it ends.
func _turned(stage: String) -> void:
	if _trace:
		print("TUTORIAL t=%.0f %s: company %d, scouts %d, host %d" % [Fighter.now(), stage, field.standing(field.company).size(), field.scouts_standing(), field.standing(field.host).size()])
		get_tree().create_timer(TRACE_FOES_AFTER).timeout.connect(field.print_foes)
	way_out.set_state("open" if day.exit_open() else "closed")
	if Prologue.SAID.has(stage):
		hud.speak(str(Prologue.SAID[stage][0]), str(Prologue.SAID[stage][1]))
	match stage:
		Prologue.SKIRMISH:
			ring.end()
			hud.clear_lesson()
			Sounds.flat(self, "horn")
			field.send_scouts()
		Prologue.WARNING:
			field.send_runner()
		Prologue.ROUT:
			Sounds.flat(self, "horn", 0.0, 0.8)
			field.send_host()
			get_tree().create_timer(HOLD_THEM_AFTER).timeout.connect(func() -> void:
				if day.stage == Prologue.ROUT:
					hud.speak(str(Prologue.HOLD_THEM[0]), str(Prologue.HOLD_THEM[1])))
		Prologue.AWAY:
			player.invincible = true
			player.frozen = true
			player.raise_guard(false)
			Sounds.music(self, "sting_out", RaidEnding.STING_DB)
			hud.end_with("You got away.", "Behind you the Grey Company dies where it stands.", true)
			_ending = stage
		Prologue.FELL:
			Sounds.music(self, "sting_dead", RaidEnding.STING_DB)
			hud.end_with("You fall.", "Left for dead among the Company's dead. After dark you crawl away south.", false)
			_ending = stage


func _leave() -> void:
	started = false
	Game.end_tutorial()


func _unhandled_input(e: InputEvent) -> void:
	if started and _ending == "" and _pause == null and e.is_action_pressed("release_mouse"):
		_open_pause()


func _open_pause() -> void:
	player.frozen = true
	player.raise_guard(false)
	_pause = PauseMenu.open(_layer, true, true)
	_pause.resumed.connect(func() -> void:
		_pause = null
		if _ending == "":
			player.frozen = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)


func _exit_tree() -> void:
	Fighter.blow_heard = Callable()
	Raider.release()
	if is_instance_valid(loading) and Game.loading == loading:
		loading.lift()
		Game.loading = null
