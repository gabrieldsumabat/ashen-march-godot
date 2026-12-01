class_name RaidScene
extends Node3D
## The raid in 3D. Builds the map from MapDb, puts you at your way in wearing your kit, gives the
## director's parties bodies, and runs the raid: the clock and the failing light, searching,
## freeing captives, eating and dressing wounds, and getting out.
## Run directly (no raid rolled at camp) it rolls one for itself, for testing:
##   godot --path . res://scenes/raid.tscn -- --raid-minutes=3

const INTERACT_RANGE := 2.6
const DOOR_REACH := 2.6
const DOOR_SCORE := 2.6     # how a door ranks against things to search (_aim_score): one looked at squarely comes before it
const EXTRACT_TIME := 5.0
const END_DELAY := 2.5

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
var _searched_here := {}   # a guest: containers you have gone through yourself (your eye for them)
var vitals := Vitals.new()
var using := {}            # an item being used: {"item", "grid", "t", "dur", "health"}
var props := {}            # container id -> ContainerProp
var _corpses := {}         # a body's container id -> the fallen Raider it is
var exits: Array[ExitMarker] = []
var captive_props := {}    # captive key -> CaptiveProp
var wanted := {}           # item ids active quests want
var visit_targets := {}    # zone id -> zone dict, for active "visit" objectives on this map
var target := {}           # what E acts on: {"kind", "id", "label", "colour"}
var extract_exit := ""
var extract_t := 0.0
var zone := ""
var ending := ""
var _end_t := 0.0
var _second := 0.0
var _empty := {}          # "energy" / "water" -> run out (told once each time it happens)
var sky: RaidSky
var rng := RandomNumberGenerator.new()
var _test_at := Vector2.INF
var _test_face := 0.0
var _test_still := false
var _trace := false
var _test_open := ""
var _test_smite := false
var _test_hurt := false
var _test_map := false
var _test_free := false
var _test_pause := false
var _test_swing := false
var _test_watch := false
var _test_hunt := 0.0
var _hunt_reached := {}   # Raider -> seconds he took to come to you
var _frame_ms := 0.0      # --trace: the time from each physics frame to the next, summed (run headless, that is all a frame costs)
var _frames := 0
var _frame_began := 0
var _swing_t := 0.0


## For captures and checks: --at=x,z puts you somewhere, --face=degrees turns you,
## --open=<id>|kit|body opens a container (or your kit, or a knight's body dropped beside you), --hurt
## wounds you, --still keeps the player out of the input loop (the camera holds still for the shot),
## --trace prints every party every five seconds, --smite fells the nearest enemy every 4 s, --map
## opens the map, --free cuts the nearest captive loose, --pause opens the Esc menu; in co-op --watch
## turns you to the nearest other player and --swing strikes every second and a half (with --still).
## --hunt=metres: every man within that far of you is set on you and told each second where you are
## (for checking how they find their way to you); with --trace each prints when he reaches you,
## every man who stands stuck prints where and against what (STUCK), and every five seconds the
## count of it all is printed (TALLY, MINDS). --navmap=x,z prints the walk grid round a place.
## --rules checks the map against the rules every map must keep (MapRules) and leaves.
func _read_test_args() -> void:
	_test_at = Args.vec2("--at")
	_test_face = Args.number("--face", 0.0)
	_test_still = Args.has("--still")
	_trace = Args.has("--trace")
	if _trace:
		Fighter.trace = true
	_test_open = Args.text("--open")
	_test_smite = Args.has("--smite")
	_test_hurt = Args.has("--hurt")
	_test_map = Args.has("--map")
	_test_free = Args.has("--free")
	_test_pause = Args.has("--pause")
	_test_swing = Args.has("--swing")
	_test_watch = Args.has("--watch")
	_test_hunt = Args.number("--hunt", 0.0)


func _ready() -> void:
	Game.ensure_campaign()
	camp = Game.campaign
	me = Net.me if Net.is_on() else 0
	if Game.raid == null:
		_roll_own_raid()
	raid = Game.raid
	director = Game.director
	rng.seed = raid.seed_value
	sky = RaidSky.build(self, raid.weather)
	_read_test_args()
	Raider.nav = null   # the last raid's walk grid: this one draws its own (_true_the_grid)
	world = TileWorld.build(self, MapDb.layout(raid.map_id), raid.map, rng)
	if world.dress:
		_true_the_grid.call_deferred()
	_find_quest_targets()
	_place_containers()
	_place_exits()
	_place_captives()
	_spawn_player()
	if director:
		bridge = WarbandBridge.new()
		add_child(bridge)
		bridge.setup(self, director, raid, player)
		bridge.body_dropped.connect(_on_body_dropped)
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	hud = RaidHud.new()
	ui_layer.add_child(hud)
	hud.setup(self)
	loot = InventoryScreen.new()
	ui_layer.add_child(loot)
	loot.closed.connect(_on_loot_closed)
	loot.used.connect(_on_item_used)
	_opening_lines()
	_start_sound()
	_apply_sky()
	_apply_test_args()
	if Net.is_on():
		sync = RaidSync.attach(self)


## What the test options ask for once the raid stands (_read_test_args).
func _apply_test_args() -> void:
	hud.show_map = _test_map
	if _trace:
		for k in captive_props:
			var cp: Node3D = captive_props[k]
			print("CAPTIVE %s at (%.0f, %.0f)" % [k, cp.global_position.x, cp.global_position.z])
	if _test_pause:
		_pause_menu.call_deferred()
	if _test_free and not captive_props.is_empty():
		var near: String = captive_props.keys()[0]
		for k in captive_props:
			if (captive_props[k] as Node3D).global_position.distance_to(player.global_position) < (captive_props[near] as Node3D).global_position.distance_to(player.global_position):
				near = k
		_free_captive(near)
	if _test_hurt:
		player.body.hurt("left_arm", 25.0)
		player.body.hurt("chest", 30.0)
		player.body.heavy.left_arm = true
		player.body.light.belly = 1
		player.body.broken.right_leg = true
	if _test_open == "body":
		var at := player.map_pos() + Vector2(1.5, 0)
		_test_open = raid.add_body(at, LootRoller.roll("pockets_rich", raid.tier, Dice.new(3)), "Knight (Order of the White Hart)", UnitKits.roll("knight", Dice.new(3)))
	if _test_open == "kit":
		_open_window(null)
	elif _test_open != "" and raid.open_container(_test_open, 0, camp.loadout.carrier_view(camp.coin)).ok:
		_search(raid.container(_test_open))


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


# ------------------------------------------------------------------ building the raid

func _find_quest_targets() -> void:
	wanted = camp.quests.wanted(camp)
	for zone_id in camp.quests.places_to_visit(camp, raid.map_id):
		var z := MapDb.zone_in(raid.map, zone_id)
		if not z.is_empty():
			visit_targets[zone_id] = z


func _place_containers() -> void:
	for c: RaidContainer in raid.containers.values():
		_add_prop(c)


## A container in the world; one placed with the map is turned any which way, a body lies as it fell.
func _add_prop(c: RaidContainer, turned := true) -> void:
	var p := ContainerProp.new()
	add_child(p)
	p.build(c)
	p.global_position = ground(c.pos.x, c.pos.y)
	if turned:
		p.rotation.y = rng.randf() * TAU
	p.refresh(c, wanted)
	props[c.id] = p


func _place_exits() -> void:
	for e in raid.map.exits:
		var m := ExitMarker.new()
		add_child(m)
		m.build(e)
		m.global_position = ground(e.pos.x, e.pos.y)
		exits.append(m)
	_refresh_exits()


func _place_captives() -> void:
	var quests_want := camp.quests.captives_wanted(camp)
	for c in raid.captives.values():
		var p := CaptiveProp.new()
		add_child(p)
		p.build(c, quests_want.has(str(c.id)))
		p.global_position = ground(c.pos.x, c.pos.y)
		captive_props[c.key] = p


func _spawn_player() -> void:
	player = Player.new()
	player.arena_controls = false
	add_child(player)
	var start := MapDb.start_def(raid.map_id, raid.start_id)
	var at: Vector2 = start.get("pos", Vector2.ZERO)
	player.global_position = ground(at.x, at.y) + Vector3(0, 0.2, 0)
	var hub: Vector2 = raid.map.anchors.hub
	player.yaw = atan2(-(hub.x - at.x), -(hub.y - at.y))
	if me > 0:   # a party comes in side by side, not in one spot
		player.global_position += Basis(Vector3.UP, player.yaw) * Vector3(1.4 * me, 0, 0)
	var rig := camp.loadout.weapon_rig()
	player.equip(rig if rig != "" else "axe", camp.loadout.weapon_model())
	player.armor = "none"   # a body takes blows part by part, through what is worn on each (Fighter.worn)
	_refresh_gear()
	player.shield_split.connect(_on_shield_split)
	player.take_up(camp.progress)
	player.body = Body.from_fractions(camp.wounds, float(player.mods.health))
	player.body.bleed_mult = float(player.mods.bleed)
	vitals.drain = float(player.mods.hunger)
	player.sync_health()
	player.wounded.connect(_on_wounded)
	if _test_at.x < INF:
		player.global_position = ground(_test_at.x, _test_at.y) + Vector3(0, 0.2, 0)
		player.yaw = deg_to_rad(_test_face)
	player.bot = _test_still
	player.torch_out = Args.has("--torch")


func _opening_lines() -> void:
	var start := MapDb.start_def(raid.map_id, raid.start_id)
	hud.say("You come in by %s. Get out by a green light before dark." % start.name, "info", "")
	if camp.mode == RunMode.HARDCORE:
		hud.say("One life: if you fall here, your march ends.", "threat", "")
	var wx: Dictionary = Weather.KINDS[raid.weather]
	hud.say("%s. %s" % [wx.name, wx.text], "info", "")
	if raid.event != "none":
		hud.say("%s: %s" % [Weather.EVENTS[raid.event].name, Weather.EVENTS[raid.event].text], "threat", "")
	if raid.captives.has("osric"):
		hud.say("Osric the smith is held somewhere in the village.", "quest", "")


# ------------------------------------------------------------------ the raid running

func _physics_process(dt: float) -> void:
	if ending != "":
		_end_t += dt
		if waiting:
			if sync.guests_up():
				_advance_world(dt)
			else:
				_end_raid()
		elif _end_t >= END_DELAY and ending != "done":
			if sync and sync.host and sync.guests_up():
				_wait_for_party()
			else:
				_end_raid()
		return
	_advance_world(dt)
	if _trace:
		_time_frame()
	vitals.tick(dt * (2.0 if player.sprinting else 1.0), player.body.ruined("belly"))
	player.stamina_regen_mult = vitals.breath_recovery_mult() * Burden.recovery(player.load_kg)
	player.max_stamina = player.full_breath * vitals.breath_cap_mult()   # starving: half your breath
	player.stamina = minf(player.stamina, player.max_stamina)
	var thirst := vitals.thirst_per_second() * dt
	if thirst > 0.0 and not player.dead:
		for limb in Body.LIMBS:
			player.body.hurt(limb, thirst)
	_update_use(dt)
	_second += dt
	if _second >= 1.0:
		_second -= 1.0
		_each_second()
	_update_target()
	_update_extraction(dt)
	if _test_swing or _test_watch:
		_test_party(dt)
	if player.dead:
		_finish("died")
	elif raid.is_over():
		hud.say("Night has fallen on you in the ruins. Nobody finds their way out in this.", "threat", "")
		player.dead = true
		player.on_death(null)
		_finish("died")


## --watch and --swing (co-op captures): look at the nearest other player; strike now and then.
func _test_party(dt: float) -> void:
	if _test_watch and sync:
		var near: Raider = null
		for r: Raider in sync.avatars.values():
			if is_instance_valid(r) and (near == null or r.global_position.distance_to(player.global_position) < near.global_position.distance_to(player.global_position)):
				near = r
		if near:
			player.bot_look_at = near.global_position + Vector3.UP * 1.3
			player.bot_has_look = true
	if _test_swing:
		_swing_t += dt
		if _swing_t >= 1.5:
			_swing_t = 0.0
			player.press_attack()
			get_tree().create_timer(0.08).timeout.connect(player.release_attack)


## The clock, and the director and its parties (on the host, or alone; a guest's men are the host's).
func _advance_world(dt: float) -> void:
	raid.advance(dt)
	_raiders_open_doors()
	if director == null:
		return
	director.host.bleeding = player.body != null and not (player.body.light.is_empty() and player.body.heavy.is_empty())
	var spots: Array[Vector2] = [player.map_pos()]
	if sync:
		spots = sync.player_spots()
	director.tick(dt, spots)
	for e in director.drain_events():
		hud.say(e.text, e.severity, e.faction)
		if sync:
			Net.to_guests("say", {"text": str(e.text), "sev": str(e.severity), "faction": str(e.faction)})
		if _trace:
			print("SAY t=%.0f %s" % [raid.elapsed, e.text])
	for b in director.drain_new_bands():
		bridge.spawn(b)
		_herald(b)


## The raid is over for you: home to the camp (or, a guest, to your own camp).
func _end_raid() -> void:
	var outcome := ending
	ending = "done"
	waiting = false
	var killer := _killer_of_you() if outcome == "died" else ""
	if sync and not sync.host:
		Game.finish_guest_raid(me, outcome, extract_exit, player.body.fractions(), killer)
	else:
		Game.finish_raid(outcome, extract_exit, player.body.fractions(), killer)


## Who killed you, as the chronicle names them (on a guest, the side of the host's man).
func _killer_of_you() -> String:
	if bridge:
		return bridge.killer_of(player.last_attacker)
	if player.last_attacker and is_instance_valid(player.last_attacker):
		return str(player.last_attacker.get_meta("faction", ""))
	return ""


## The host is out but their party is not: the raid runs on, unseen by the enemy, until they are.
func _wait_for_party() -> void:
	waiting = true
	if bridge:
		bridge.remove_player(player)
	player.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	hud.say("You are out, but your party is still in the ruins. The raid runs on until they are out.", "info", "")


## A guest whose host has gone: you make your way home with what you carry.
func host_gone() -> void:
	if ending == "":
		hud.say("Your host is gone. You make your way home with what you carry.", "threat", "")
		_finish("left")


func _each_second() -> void:
	_tell_vitals()
	if _test_hunt > 0.0:
		_hunt()
	if Raider.nav and world.dress:
		world.dress.true_doors(Raider.nav)
	if _trace and int(raid.elapsed) % 5 == 0:
		_print_trace()
	if _test_smite and int(raid.elapsed) % 4 == 0:
		_smite_nearest()
	_apply_sky()
	_refresh_exits()
	for id in props:
		var c := raid.container(id)
		if c:
			(props[id] as ContainerProp).refresh(c, wanted)
	var here := MapDb.zone_at(raid.map_id, player.map_pos())
	if here != zone:
		zone = here
		if here != "":
			var first := raid.record_visit(me, here)
			var name := MapDb.zone_name(raid.map_id, here)
			if visit_targets.has(here) and first:
				hud.say("You stand in %s. A quest wanted you here." % name, "quest", "")
				visit_targets.erase(here)
			hud.show_place(name)


## The moment you run out of food or water, what it costs you, once each time.
func _tell_vitals() -> void:
	for which: String in ["energy", "water"]:
		var empty := vitals.level(which) == "empty"
		if empty and not _empty.get(which, false):
			hud.say("You are starving: your breath is half what it was, and slow to come back. Eat something." if which == "energy" else "You are parched, and your limbs are weakening. Drink something.", "bad", "")
		_empty[which] = empty


## --trace: one line per party every five seconds, for checking the director from the console.
func _print_trace() -> void:
	if director == null:
		return
	print("RAID t=%.0f hp=%.0f at=%s sound=%.1f dB" % [raid.elapsed, player.health, str(Vector2i(int(player.global_position.x), int(player.global_position.z))), AudioServer.get_bus_peak_volume_left_db(0, 0)])
	print("MINDS %.2f ms a frame for every man's thinking and walking, of it %.2f ms finding ways" % [Raider.tally.mind_us / 1000.0 / Engine.get_physics_frames(), Raider.tally.way_us / 1000.0 / Engine.get_physics_frames()])
	print("TALLY t=%.0f stretches %d stuck %d blows %d landed %d checked %d, %.2f ms a frame all told, %d reached you" % [raid.elapsed, Raider.tally.stretches, Raider.tally.stuck, Raider.tally.blows, Raider.tally.landed, Raider.tally.checked, _frame_ms / maxf(_frames, 1), _hunt_reached.size()])
	for b in director.bands:
		if b.is_gone():
			continue
		var looking := bridge.members(b).filter(func(r: Raider) -> bool: return r.looking).size()
		print("  band %d %-8s %-12s obj=%-6s tactic=%-8s agg=%d engaged=%s alive=%d looking=%d pos=%s dest=%s" % [b.id, b.faction, b.template, b.objective_kind(),
			b.tactic, b.aggression, str(b.engaged), b.alive_count(), looking, str(Vector2i(b.pos)), str(Vector2i(b.dest)) if b.has_dest else "-"])
		var near := bridge.members(b).any(func(r: Raider) -> bool: return r.global_position.distance_to(player.global_position) < 30.0)
		if b.engaged or near:
			for r in bridge.members(b):
				var to := player.global_position - r.global_position
				var facing := rad_to_deg(r.facing().angle_to(Vector3(to.x, 0, to.z)))
				print("    %-10s %-5s %4.1f m  %s aware %.2f, you %d deg off his face, sees %s (sight %.0f m, clear %s, dusk %.2f, t %.0f)%s" % [r.kind, r.role, to.length(), r.state, r.awareness, roundi(facing), str(r.sees_target), Senses.sight(r.view, Raider.dusk, false, false, Raider.raid_time), str(r.sees_point(player.global_position)), Raider.dusk, Raider.raid_time, " (on your flank)" if r._on_flank() else ""])


## --trace: how long this physics frame took, by the clock, from the one before it; the first
## seconds (the world standing up, the walk grid drawn) are left out.
func _time_frame() -> void:
	var now := Time.get_ticks_usec()
	if raid.elapsed > 3.0 and _frame_began > 0:
		_frame_ms += (now - _frame_began) / 1000.0
		_frames += 1
	_frame_began = now


## --hunt: every man within reach of you is set on you, and knows where you are.
func _hunt() -> void:
	if bridge == null:
		return
	for b: Warband in director.bands:
		for r in bridge.members(b):
			var off := r.global_position.distance_to(player.global_position)
			if off > _test_hunt:
				continue
			r.friendly = false
			r.standoff = 0
			r.retarget(player)
			r.engage()
			r.last_seen = player.global_position
			r.lost_t = 0.0
			if off < 3.0 and not _hunt_reached.has(r):
				_hunt_reached[r] = raid.elapsed
				if _trace:
					print("REACHED %.0f %s" % [raid.elapsed, r.display_name])


func _smite_nearest() -> void:
	var best: Fighter = null
	for f in get_tree().get_nodes_in_group("fighters"):
		if f != player and not f.dead and not f.is_player_side() and (best == null or f.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = f
	if best:
		var blow := Blow.new(player, 9999.0, "head")
		blow.heavy = true
		blow.unblockable = true
		best.receive_blow(blow)
		print("SMITE %s, %d kills, %d containers" % [best.display_name, raid.ledger(0).kills.size(), raid.containers.size()])


func _apply_sky() -> void:
	world.set_horizon(sky.apply(raid.sky()))


func _refresh_exits() -> void:
	var carrier := camp.loadout.carrier_view(camp.coin)
	for m in exits:
		m.set_state(raid.exit_state(m.exit_id, carrier).state)


# ------------------------------------------------------------------ interacting

## Once the world has stood for a moment, whatever can be searched is moved off anything that
## really stands where the map put it and out of every doorway (TileWorld.settle_containers: no
## barrel inside a bench, none in the hall's door), the grid drawn from a village's plan is
## corrected by what really stands in it (VillageDress.correct), and the grid men find their way
## over is drawn from the walls, furniture, fences and trunks themselves (VillageDress.walk_grid,
## about 0.8 s): raiders then walk round a table as they do a wall, and in at the doors. A man the
## director set down inside a wall is stood on the open ground beside it.
func _true_the_grid() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var moved := world.settle_containers()
	for id: String in moved:
		var at: Vector2 = moved[id]
		if raid.container(id):
			raid.container(id).pos = at
		if props.has(id):
			(props[id] as Node3D).global_position = ground(at.x, at.y)
	if world.dress == null:
		return
	world.dress.correct(MapDb.layout(raid.map_id), MapDb.village(raid.map_id))
	var began := Time.get_ticks_msec()
	Raider.nav = world.dress.walk_grid(MapDb.village(raid.map_id))
	var moved_men := 0
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is Raider and (f as Raider).reseat():
			moved_men += 1
	if _trace:
		print("NAV drawn in %d ms: %d of %d cells shut; %d men stood where no man can, and were moved" % [Time.get_ticks_msec() - began, Raider.nav.shut.count(1), Raider.nav.shut.size(), moved_men])
	if Args.given("--navmap"):
		_print_nav(Args.vec2("--navmap"))
	if Args.has("--rules"):
		_check_rules()


## --rules: the map as it stands is held to the rules every map must keep (MapRules): each thing
## that breaks one is printed (RULE), then how many, and the game is left, with 1 if any did.
func _check_rules() -> void:
	var plan := MapDb.village(raid.map_id)
	var stood := []
	for c: RaidContainer in raid.containers.values():
		stood.append({"id": c.id, "pos": c.pos})
	var broken := MapRules.check(Raider.nav, plan, MapRules.places_of(raid.map), stood, world.dress.floor_heights(plan, Raider.nav))
	for b in broken:
		print("RULE %-10s at (%.1f, %.1f): %s" % [b.rule, b.at.x, b.at.y, b.text])
	print("RULES %s: %d broken, of %d buildings, %d things to search and %d places" % [raid.map_id, broken.size(), plan.buildings.size(), stood.size(), MapRules.places_of(raid.map).size()])
	get_tree().quit(1 if not broken.is_empty() else 0)


## --navmap=x,z: the walk grid for 12 m round a place, a letter to a cell ('#' shut, '.' open, 'o'
## on the way from the place to you), and how long that way took to find.
func _print_nav(middle: Vector2) -> void:
	var nav := Raider.nav
	var began := Time.get_ticks_usec()
	var way := nav.path(middle, player.map_pos())
	print("WAY from %s to you: %d corners, %.1f m, reached %s, %d us" % [str(middle), way.size(), NavGrid.length(middle, way), str(nav.reached), Time.get_ticks_usec() - began])
	began = Time.get_ticks_usec()
	nav.path(middle, player.map_pos())
	print("WAY again: %d us" % (Time.get_ticks_usec() - began))
	var on_way := {}
	var here := middle
	for p in way:
		for i in 60:
			on_way[nav.cell_of(here.lerp(p, i / 60.0))] = true
		here = p
	var c := nav.cell_of(middle)
	for y in range(c.y - 48, c.y + 49):
		var row := ""
		for x in range(c.x - 48, c.x + 49):
			row += "o" if on_way.has(Vector2i(x, y)) else ("." if nav.open(Vector2i(x, y)) else "#")
		print(row)


## A door in reach that he is looking at, or null.
func _door_ahead() -> Door:
	if world.dress == null:
		return null
	var eye := player.cam.global_position
	var ask := PhysicsRayQueryParameters3D.create(eye, eye - player.cam.global_transform.basis.z * DOOR_REACH, Fighter.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(ask)
	return Door.of(hit.collider) if not hit.is_empty() else null


## Raiders do not stand at a shut door: one who comes up to it throws it open.
func _raiders_open_doors() -> void:
	if world.dress == null or bridge == null:
		return
	for band: Array in bridge.bodies.values():
		for r: Variant in band:
			if is_instance_valid(r) and not (r as Raider).dead:
				var door := world.dress.shut_door_by((r as Raider).global_position + Vector3(0, 1.0, 0), 1.5)
				if door:
					door.use()


func _update_target() -> void:
	target = {}
	if player.dead or loot.visible:
		return
	var eye := player.cam.global_position
	var fwd := -player.cam.global_transform.basis.z
	var best := INF
	var door := _door_ahead()
	if door:
		best = DOOR_SCORE   # anything to search that he is looking at more squarely comes first
		target = {"kind": "door", "id": "", "door": door, "label": "Shut the door" if door.swing.open else "Open the door", "colour": Palette.COLD}
	for id in props:
		var p: ContainerProp = props[id]
		var c := raid.container(id)
		if c == null:
			continue
		var score := _aim_score(eye, fwd, p.global_position + Vector3(0, 0.5, 0))
		if score < best:
			best = score
			var state := ContainerProp.state_of(c, wanted)
			var verb := "Unlock and search" if state == "locked" else "Search"
			target = {"kind": "container", "id": id, "label": "%s: %s" % [verb, c.label], "colour": Palette.CONTAINER[state]}
	for key in captive_props.keys():
		var held: Variant = captive_props[key]
		if not is_instance_valid(held):
			captive_props.erase(key)   # got away: gone from the map
			continue
		var cp := held as CaptiveProp
		if cp.freed:
			continue
		var score := _aim_score(eye, fwd, cp.global_position + Vector3(0, 0.6, 0))
		if score < best:
			best = score
			target = {"kind": "captive", "id": key, "label": "Cut loose: %s" % cp.captive_name, "colour": Palette.COLD}


## Lower is better; INF when out of reach or behind you.
func _aim_score(eye: Vector3, fwd: Vector3, at: Vector3) -> float:
	var to := at - eye
	var flat := Vector2(to.x, to.z).length()
	if flat > INTERACT_RANGE:
		return INF
	var facing := fwd.dot(to.normalized())
	if facing < 0.55 and flat > 1.2:
		return INF
	return flat * (2.0 - facing)


func _unhandled_input(e: InputEvent) -> void:
	if ending != "":
		return
	if e.is_action_pressed("interact"):
		if loot.visible:
			loot.close()
		elif not target.is_empty():
			_interact()
	elif e.is_action_pressed("inventory"):
		if loot.visible:
			loot.close()
		elif not player.dead:
			_open_window(null)
	elif e.is_action_pressed("release_mouse"):
		if loot.visible:
			loot.close()
		elif hud.show_map:
			hud.show_map = false
		else:
			_pause_menu()
	elif loot.visible or player.dead:
		return
	elif e.is_action_pressed("treat"):
		_begin_use(ItemUse.treat_worst(camp.loadout.carry_grids(), player.body))
	elif e.is_action_pressed("map"):
		hud.show_map = not hud.show_map
	elif e.is_action_pressed("ways_out"):
		hud.show_exits = not hud.show_exits
	else:
		for i in 9:
			if e.is_action_pressed("quick_%d" % (i + 1)):
				_begin_use(ItemUse.quick(i + 1, camp.loadout.carry_grids(), player.body, camp.loadout.item_in("weapon")))
				break


## Esc: the pause menu. Alone, the raid stops while it is open; with a party it runs on, and you
## stand still meanwhile.
func _pause_menu() -> void:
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


func _interact() -> void:
	if target.kind == "door":
		(target.door as Door).use()
		Sounds.flat(self, "lock", -10.0)
		return
	if sync and not sync.host:
		if target.kind == "captive":
			sync.ask_free(target.id)
		else:
			sync.ask_open(target.id)   # the host's raid says whether it is yours to search (opened_by_host)
		return
	if target.kind == "captive":
		_free_captive(target.id)
		return
	var first := not raid.container(target.id).searched if raid.container(target.id) else false
	var res := raid.open_container(target.id, 0, camp.loadout.carrier_view(camp.coin))
	if not res.ok:
		hud.say(res.reason, "threat", "")
		Sounds.flat(self, "lock", -6.0)
		return
	if res.used_key != "" and camp.loadout.use_key(res.used_key):
		hud.say("The %s turns, and stays in the lock." % ItemDb.display_name(res.used_key), "info", "")
		Sounds.flat(self, "lock", -4.0)
	if first:
		_search_first(raid.container(target.id))
	_search(raid.container(target.id))


## The first time you go through a place your eye for it may turn up something more (Scavenging,
## Light Fingers), and your scavenging grows by every place you go through.
func _search_first(c: RaidContainer) -> void:
	player.gain("scavenging", 3.0)
	if c.kind == "body" or not LootTables.TABLES.has(c.kind) or randf() >= float(player.mods.get("find", 0.0)):
		return
	var more := LootRoller.roll(c.kind, raid.tier, Dice.new(randi()))
	if not more.is_empty():
		LootRoller.fill(c.grid, [more[0]] as Array[Item])
		hud.say("Your eye finds something more in it.", "good", "")


## Opening something to search it: a lid lifts on its hinge; a body or a sack is gone through by
## hand, a rustle and another as the hands go deeper.
func _search(c: RaidContainer) -> void:
	var at := player.global_position + player.facing()
	if c.by_hand():
		Sounds.at(self, "rummage", at, -2.0, 20.0)
		get_tree().create_timer(0.35).timeout.connect(func() -> void: Sounds.at(self, "rummage", at, -5.0, 20.0))
	else:
		Sounds.at(self, "open", at, -4.0, 20.0)
	_open_window(c)


func _open_window(c: RaidContainer) -> void:
	Sounds.flat(self, "cloth", -10.0)
	player.frozen = true
	player.raise_guard(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	loot.open(c, camp.loadout, wanted, vitals, player.body)


func _on_loot_closed(c: RaidContainer) -> void:
	_refresh_gear()
	_strip_corpse(c)
	if bridge and c and c.kind != "body" and c.grid.count("gilded_casket") == 0 and camp.loadout.all_items().any(func(it: Item) -> bool: return it.id == "gilded_casket"):
		bridge.casket_lifted(player.map_pos())
	if c and sync and not sync.host:
		sync.closed(c)
	if c:
		raid.release_container(c.id, me)
		if props.has(c.id):
			(props[c.id] as ContainerProp).refresh(c, wanted)
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_refresh_exits()


## What you wear may have changed in the inventory: your weapon (and its rig) and your armour.
func _refresh_gear() -> void:
	player.worn = {"head": camp.loadout.item_in("head"), "body": camp.loadout.item_in("body"), "legs": camp.loadout.item_in("legs")}
	player.dress_arms()
	player.weapon_item = camp.loadout.item_in("weapon")
	player.load_kg = camp.loadout.total_weight()
	var rig := camp.loadout.weapon_rig()
	var model := camp.loadout.weapon_model()
	var seen := model if model != "" or rig == "" else str(Weapons.ALL.get(rig, {}).get("model", ""))
	if rig != "" and (rig != player.weapon_id or seen != player.model_id):
		player.equip(rig, model)
	player.take_up_shield(camp.loadout.shield_in_use())


## Your shield split on a blow: it is gone from your kit.
func _on_shield_split() -> void:
	camp.loadout.unequip("shield")
	player.load_kg = camp.loadout.total_weight()
	hud.say("Your shield splits and falls away.", "bad", "")


func _on_item_used(res: Dictionary) -> void:
	if res.ok:
		Sounds.flat(self, str(res.get("sound", "cloth")), -6.0)
	hud.say(str(res.text), "good" if res.ok else "info", "")


## Binding a wound or eating takes a few breaths, as in the browser version: no blows meanwhile,
## and a blow that lands spoils it. found: from ItemUse.quick or treat_worst.
func _begin_use(found: Dictionary) -> void:
	if not using.is_empty():
		return
	if not found.has("item"):
		hud.say(str(found.why), "info", "")
		return
	var it: Item = found.item
	using = {"item": it, "grid": found.grid, "t": 0.0, "dur": ItemUse.seconds(it) * float(player.mods.get("treat", 1.0)), "health": player.body.total()}
	player.busy = true


func _update_use(dt: float) -> void:
	if using.is_empty():
		return
	if player.dead or player.body.total() < float(using.health) - 2.0 or player.phase != Player.Phase.READY:
		hud.say("You are interrupted.", "threat", "")
		using = {}
		player.busy = false
		return
	using.t += dt
	if using.t < using.dur:
		return
	var it: Item = using.item
	var res := ItemUse.use(it, vitals, player.body, camp.loadout.item_in("weapon"))
	if res.ok and res.used_up:
		(using.grid as ItemGrid).remove(it)
	if res.ok and it.category() == "med":
		player.gain("leechcraft", 5.0)
	_on_item_used(res)
	using = {}
	player.busy = false


## What a blow did beyond the hurt, said once as it happens.
func _on_wounded(part: String, what: String) -> void:
	var name := str(Body.NAMES[part])
	match what:
		"heavy_bleed":
			hud.say("Blood is pouring from your %s. A ligature (2), or H." % name, "threat", "")
		"bleed":
			hud.say("You are bleeding from the %s. A bandage (1), or H." % name, "threat", "")
		"broken":
			hud.say("Something in your %s breaks. A splint (4)." % name, "threat", "")
		"ruined":
			hud.say("Your %s is ruined." % name, "threat", "")


func _free_captive(key: String) -> void:
	if free_captive_for(key, me) and sync:
		Net.to_guests("freed", {"captive": key, "by": me})


## A captive cut loose by a party member (you, or on the host a guest): he runs for the nearest way
## out. Returns true if he was still held.
func free_captive_for(key: String, member: int) -> bool:
	var c: Dictionary = raid.captives.get(key, {})
	if c.is_empty() or not raid.free_captive(key, member):
		return false
	_runs_for_it(key, member)
	return true


## A guest hears that a captive was cut loose (by them, or by another).
func captive_freed(key: String, by: int) -> void:
	if raid.captives.has(key) and raid.free_captive(key, by):
		_runs_for_it(key, by)


func _runs_for_it(key: String, by: int) -> void:
	var c: Dictionary = raid.captives.get(key, {})
	if not captive_props.has(key) or not is_instance_valid(captive_props[key]):
		return
	var cp: CaptiveProp = captive_props[key]
	var exit := _nearest_exit_pos(cp.global_position)
	var route: Array[Vector3] = []
	for p in MapDb.layout(raid.map_id).path(Vector2(cp.global_position.x, cp.global_position.z), Vector2(exit.x, exit.z)):
		route.append(ground(p.x, p.y))
	cp.free_and_run(route)
	if by == me:
		hud.say("%s is free and running for the way out. Get out alive yourself to bring them home." % c.name, "quest", "")
	else:
		hud.say("%s cut %s loose." % [Net.name_of(by), c.name], "quest", "")


## A party coming in by a road is heard from that road, so you know which way trouble is coming:
## the Host and the Order blow a horn, bandits shout to each other and laugh.
const HERALD_REACH := 220.0


func _herald(b: Warband) -> void:
	herald_at(b.faction, b.pos, b.id)


func herald_at(faction: String, pos: Vector2, voice_id: int) -> void:
	var at := ground(pos.x, pos.y) + Vector3.UP * 1.6
	match faction:
		"host", "order":
			Sounds.at(self, "horn", at, 2.0, HERALD_REACH)
		_:
			Sounds.voice(self, voice_id, "call", at, false, 4.0, HERALD_REACH)
			get_tree().create_timer(1.1).timeout.connect(func() -> void:
				Sounds.voice(self, voice_id + 1, "laugh", at + Vector3(1.5, 0, 0), false, 2.0, HERALD_REACH))


func _nearest_exit_pos(from: Vector3) -> Vector3:
	var best := from
	var best_d := INF
	for m in exits:
		var d := m.global_position.distance_to(from)
		if d < best_d:
			best_d = d
			best = m.global_position
	return best


func _on_body_dropped(container_id: String) -> void:
	var c := raid.container(container_id)
	if c:
		_add_prop(c, false)


## A body that has been searched is seen in what was left on it: the fallen man it is loses what
## was taken off him.
func _strip_corpse(c: RaidContainer) -> void:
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
	var best := 3.0
	for child in get_children():
		if not (child is Raider) or not (child as Raider).dead or _corpses.values().has(child):
			continue
		var p := (child as Raider).global_position
		var d := Vector2(p.x, p.z).distance_to(at)
		if d < best:
			best = d
			nearest = child
	return nearest


# ------------------------------------------------------------------ co-op (RaidSync)

## A container changed elsewhere (a guest searched it, or the host told a guest of it).
func refresh_prop(container_id: String) -> void:
	var c := raid.container(container_id)
	_strip_corpse(c)
	if c and props.has(container_id):
		(props[container_id] as ContainerProp).refresh(c, wanted)


## A body the host dropped, on a guest's machine.
func add_body_prop(c: RaidContainer) -> void:
	if not props.has(c.id):
		_add_prop(c, false)


## A guest: the host has given you the container to search (with a key turned in its lock).
func opened_by_host(container_id: String, used_key: String) -> void:
	var c := raid.container(container_id)
	if c == null or ending != "" or player.dead:
		return
	if used_key != "" and camp.loadout.use_key(used_key):
		hud.say("The %s turns, and stays in the lock." % ItemDb.display_name(used_key), "info", "")
		Sounds.flat(self, "lock", -4.0)
	c.claimed_by = me
	if not _searched_here.has(container_id):
		_searched_here[container_id] = true
		_search_first(c)
	_search(c)


# ------------------------------------------------------------------ getting out

func _update_extraction(dt: float) -> void:
	var here: ExitMarker = null
	for m in exits:
		var flat := Vector2(m.global_position.x - player.global_position.x, m.global_position.z - player.global_position.z)
		if flat.length() <= ExitMarker.RADIUS:
			here = m
	if here == null or player.dead:
		extract_exit = ""
		extract_t = 0.0
		return
	var st := raid.exit_state(here.exit_id, camp.loadout.carrier_view(camp.coin))
	if st.state == "closed":
		extract_exit = here.exit_id
		extract_t = 0.0
		return
	if extract_exit != here.exit_id:
		extract_exit = here.exit_id
		extract_t = 0.0
	extract_t += dt
	if extract_t >= EXTRACT_TIME:
		Game.party.mark_out(Game.party.host().id, "extracted")
		hud.say("You slip out by %s." % here.exit_name, "good", "")
		_finish("extracted")


func _finish(outcome: String) -> void:
	if ending != "":
		return
	ending = outcome
	if sync:
		sync.tell_out(outcome, extract_exit)
	Sounds.music(self, "sting_out" if outcome == "extracted" else "sting_dead", -4.0)
	_end_t = 0.0
	player.frozen = true
	if loot.visible:
		loot.close()


# ------------------------------------------------------------------ sound

const WIND := {"clear": 0.35, "overcast": 0.55, "rain": 0.7, "fog": 0.25}
const FIGHT_NEAR := 25.0   # metres: a man this near who is set on you brings up the fight's drone and tabor

var ambience: Ambience
var _water_spots: Array[Vector2] = []
var _hit_t := -100.0


func _start_sound() -> void:
	Sounds.setup()
	Sounds.layout = MapDb.layout(raid.map_id)
	Sounds.listener = player
	var layout := Sounds.layout
	var stride := maxi(1, roundi(TileLayout.TILE / layout.tile))   # a spot to every 2 m of water, whatever the tile
	for y in range(0, layout.height, stride):
		for x in range(0, layout.width, stride):
			var k := layout.kind(Vector2i(x, y))
			if k == TileLayout.WATER or k == TileLayout.DEEP:
				_water_spots.append(layout.tile_centre(Vector2i(x, y)))
	ambience = Ambience.new()
	ambience.state_of = _sound_state
	for f in world.flames:
		ambience.fire_spots.append(f[0])
	add_child(ambience)
	player.wounded.connect(func(_part: String, _what: String) -> void: _hit_t = raid.elapsed)
	Sounds.music(self, "sting_begin", -6.0)


## What the place sounds like from where you stand, for the ambience.
func _sound_state() -> Dictionary:
	var here := player.map_pos()
	var fire_d := INF
	for f in world.flames:
		fire_d = minf(fire_d, here.distance_to(Vector2(f[0].x, f[0].z)))
	var water_d := INF
	for w in _water_spots:
		water_d = minf(water_d, here.distance_to(w))
	var tension := 1.0 if raid.elapsed - _hit_t < 5.0 or _in_a_fight() else 0.0
	return {
		"shelter": 1.0 if world.roofed.has(Sounds.layout.to_tile(here)) else 0.0,
		"fire": clampf(1.0 - (fire_d - 1.5) / 12.0, 0.0, 1.0),
		"water": clampf(1.0 - (water_d - 2.0) / 14.0, 0.0, 1.0),
		"tension": tension,
		"dusk": raid.darkness(),
		"wind": float(WIND.get(raid.weather, 0.5)),
		"rain": 0.6 if raid.weather == "rain" else 0.0,
	}


## Whether you are in a fight: a man near you is set on you, not just squaring up. Somebody
## else's fight is heard where it is (steel, shouts), but the drone and the tabor are yours.
func _in_a_fight() -> bool:
	for f in get_tree().get_nodes_in_group("fighters"):
		var r := f as Raider
		if r and not r.dead and r.engaged and r.target == player and r.standoff == 0 and r.global_position.distance_to(player.global_position) < FIGHT_NEAR:
			return true
	return false
