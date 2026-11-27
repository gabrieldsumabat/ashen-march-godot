extends "res://scenes/lookdev.gd"
## The raid in 3D. Builds the map from MapDb, puts you at your way in wearing your kit, gives the
## director's parties bodies, and runs the raid: the clock and the failing light, searching,
## freeing captives, eating and dressing wounds, and getting out.
## Run directly (no raid rolled at camp) it rolls one for itself, for testing:
##   godot --path . res://scenes/raid.tscn -- --raid-minutes=3

const INTERACT_RANGE := 2.6
const EXTRACT_TIME := 5.0
const END_DELAY := 2.5
## The sky through the raid: day until halfway, dusk by two-thirds, near-night at the end.
## The sun stands in the south-west, as in the browser version, so the faces you see coming in
## from the south are lit.
const SUN_YAW := -59.0
const SKY := {
	"day": {"top": Color(0.3, 0.4, 0.52), "horizon": Color(0.6, 0.63, 0.62), "sun": Color(1.0, 0.9, 0.76), "energy": 1.05, "pitch": -30.0, "fog": 0.009, "ambient": 0.5},
	"dusk": {"top": Color(0.2, 0.25, 0.38), "horizon": Color(0.95, 0.6, 0.38), "sun": Color(1.0, 0.66, 0.4), "energy": 1.5, "pitch": -11.0, "fog": 0.022, "ambient": 0.45},
	"night": {"top": Color(0.03, 0.04, 0.07), "horizon": Color(0.12, 0.1, 0.14), "sun": Color(0.55, 0.65, 0.95), "energy": 0.2, "pitch": -30.0, "fog": 0.03, "ambient": 0.22},
}

var raid: RaidState
var director: RaidDirector
var camp: Campaign
var player: Player
var bridge: WarbandBridge
var world: TileWorld
var hud: RaidHud
var loot: InventoryScreen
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
var _end_t := 0.0
var _second := 0.0
var _env: Environment
var _sun: DirectionalLight3D
var _sky_mat: ProceduralSkyMaterial
var _fog_mult := 1.0
var _test_at := Vector2(INF, INF)
var _test_face := 0.0
var _test_still := false
var _trace := false
var _test_open := ""   # --open=<container id>: open it at once (Tab's kit view for "kit")
var _test_smite := false   # --smite: every 4 s the nearest enemy falls to an unblockable blow (checks kills and bodies)
var _test_church := ""     # --church=order|mamluks: that side holds the church, the other comes against it
var _test_notice := -1.0   # --notice=N: the Host knows you this well (HostNotice), N 0..100; --breaks=N: you have broken through N times
var _test_breaks := -1
var _test_hurt := false    # --hurt: start with a bleed, a heavy bleed and a broken leg (checks the body)
var _test_map := false     # --map: open the map at once
var _test_free := false    # --free: cut the nearest captive loose at once (checks them running)


## For captures: --at=x,z puts you somewhere, --face=degrees turns you, --open=<id>|kit|body opens
## a container (or your kit, or a knight's body dropped beside you), --hurt wounds you, --still keeps the
## player out of the input loop (the camera holds still for the shot).
func _read_test_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			var p := a.substr(5).split(",")
			_test_at = Vector2(float(p[0]), float(p[1]))
		elif a.begins_with("--face="):
			_test_face = float(a.substr(7))
		elif a == "--still":
			_test_still = true
		elif a == "--trace":
			_trace = true
			Fighter.trace = true
		elif a.begins_with("--open="):
			_test_open = a.substr(7)
		elif a == "--smite":
			_test_smite = true
		elif a == "--hurt":
			_test_hurt = true
		elif a == "--map":
			_test_map = true
		elif a == "--free":
			_test_free = true


func _ready() -> void:
	camp = Game.campaign
	if Game.raid == null:
		_roll_own_raid()
	raid = Game.raid
	director = Game.director
	time_of_day = "day"
	rng.seed = raid.seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	detail.frequency = 0.08
	_environment()
	_grab_environment()
	_sun.directional_shadow_max_distance = 70.0
	_sun.rotation_degrees.y = SUN_YAW
	_env.volumetric_fog_albedo = Color(0.5, 0.54, 0.54)
	_env.tonemap_exposure = 1.35
	_env.sdfgi_enabled = false
	_env.ssao_intensity = 1.2
	_fog_mult = float(Weather.KINDS[raid.weather].fog)
	_read_test_args()
	world = TileWorld.build(self, MapDb.layout(raid.map_id), raid.map, rng)
	_find_quest_targets()
	_place_containers()
	_place_exits()
	_place_captives()
	_spawn_player()
	bridge = WarbandBridge.new()
	add_child(bridge)
	bridge.setup(self, director, raid, player)
	bridge.body_dropped.connect(_on_body_dropped)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = RaidHud.new()
	layer.add_child(hud)
	hud.setup(self)
	loot = InventoryScreen.new()
	layer.add_child(loot)
	loot.closed.connect(_on_loot_closed)
	loot.used.connect(_on_item_used)
	_opening_lines()
	_start_sound()
	_apply_sky()
	hud.show_map = _test_map
	if _trace:
		for k in captive_props:
			var cp: Node3D = captive_props[k]
			print("CAPTIVE %s at (%.0f, %.0f)" % [k, cp.global_position.x, cp.global_position.z])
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
		var at := Vector2(player.global_position.x, player.global_position.z) + Vector2(1.5, 0)
		_test_open = raid.add_body(at, LootRoller.roll("pockets_rich", raid.tier, Dice.new(3)), "Knight (Order of the White Hart)", UnitKits.roll("knight", Dice.new(3)))
	if _test_open == "kit":
		_open_window(null)
	elif _test_open != "" and raid.open_container(_test_open, 0, camp.loadout.carrier_view(camp.coin)).ok:
		_search(raid.container(_test_open))


func _roll_own_raid() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--church="):
			_test_church = a.substr(9)   # read here: the raid is rolled before the other test options
		elif a.begins_with("--notice="):
			_test_notice = float(a.substr(9))
		elif a.begins_with("--breaks="):
			_test_breaks = int(a.substr(9))
	var minutes := Game.raid_minutes
	Game.raid = RaidSetup.create({"map_id": "dunmere", "seed": 7, "day": camp.day, "start_id": "south_ford",
		"minutes": minutes if minutes > 0.0 else 18.0, "rescued": camp.flags.rescued, "spent": camp.quests.spent_items()})
	Game.raid_seed = 7
	Game.party.start_raid("dunmere", "south_ford")
	Game.director = RaidDirector.new(Game.raid, camp.world.presence_for_raid("dunmere", camp.day), Dice.new(7), 1, Game.BUILT_UNITS)
	Game.director.gangs = camp.world.gangs
	Game.director.church_holder = _test_church if _test_church != "" else camp.world.church_holder("dunmere")
	if _test_notice >= 0.0:
		camp.world.notice.level = _test_notice
	if _test_breaks >= 0:
		camp.world.notice.breaks = _test_breaks
	Game.director.notice = camp.world.notice
	Game.director.populate()


## The browser version's maps are flat: walls, props and plants all stand at y = 0.
func height(_x: float, _z: float) -> float:
	return 0.0


# ------------------------------------------------------------------ building the raid

func _grab_environment() -> void:
	for c in get_children():
		if c is WorldEnvironment:
			_env = (c as WorldEnvironment).environment
			_sky_mat = _env.sky.sky_material as ProceduralSkyMaterial
		elif c is DirectionalLight3D:
			_sun = c


func _find_quest_targets() -> void:
	for q in camp.quests.all_quests():
		if camp.quests.state(q, camp) != "active":
			continue
		for i in q.objectives.size():
			var o: Dictionary = q.objectives[i]
			if o.kind == "hand":
				wanted[o.item] = true
			elif o.kind == "visit" and o.map == raid.map_id and camp.quests.objective_progress(q, i, camp).x < 1:
				for z in raid.map.zones:
					if z.id == o.zone:
						visit_targets[z.id] = z


func _place_containers() -> void:
	for c: RaidContainer in raid.containers.values():
		_add_prop(c)


func _add_prop(c: RaidContainer) -> void:
	var p := ContainerProp.new()
	add_child(p)
	p.build(c)
	p.global_position = ground(c.pos.x, c.pos.y)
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
	for c in raid.captives.values():
		var p := CaptiveProp.new()
		add_child(p)
		var quest_wants := false
		for q in camp.quests.all_quests():
			if camp.quests.state(q, camp) == "active":
				for o in q.objectives:
					if o.kind == "rescue" and str(o.get("captive", "")) == str(c.id) and str(c.id) != "":
						quest_wants = true
		p.build(c, quest_wants)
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
	var rig := camp.loadout.weapon_rig()
	player.equip(rig if rig != "" else "axe", camp.loadout.weapon_model())
	player.armor = "none"   # a body takes blows part by part, through what is worn on each (Fighter.worn)
	player.worn = {"head": camp.loadout.item_in("head"), "body": camp.loadout.item_in("body"), "legs": camp.loadout.item_in("legs")}
	player.weapon_item = camp.loadout.item_in("weapon")
	player.take_up_shield(camp.loadout.shield_in_use())
	player.shield_split.connect(_on_shield_split)
	player.load_kg = camp.loadout.total_weight()
	player.take_up(camp.progress)
	player.body = Body.from_fractions(camp.wounds, float(player.mods.health))
	player.body.bleed_mult = float(player.mods.bleed)
	vitals.drain = float(player.mods.hunger)
	player.health = player.max_health * player.body.total() / player.body.total_max()
	player.wounded.connect(_on_wounded)
	if _test_at.x < INF:
		player.global_position = ground(_test_at.x, _test_at.y) + Vector3(0, 0.2, 0)
		player.yaw = deg_to_rad(_test_face)
	player.bot = _test_still


func _opening_lines() -> void:
	var start := MapDb.start_def(raid.map_id, raid.start_id)
	hud.say("You come in by %s. Get out by a green light before dark." % start.name, "info", "")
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
		if _end_t >= END_DELAY:
			var outcome := ending
			ending = "done"
			Game.finish_raid(outcome, extract_exit, player.body.fractions(), bridge.killer_of(player.last_attacker) if outcome == "died" else "")
		return
	raid.advance(dt)
	var me: Array[Vector2] = [Vector2(player.global_position.x, player.global_position.z)]
	director.bleeding = player.body != null and not (player.body.light.is_empty() and player.body.heavy.is_empty())
	director.tick(dt, me)
	for e in director.drain_events():
		hud.say(e.text, e.severity, e.faction)
		if _trace:
			print("SAY t=%.0f %s" % [raid.elapsed, e.text])
	for b in director.drain_new_bands():
		bridge.spawn(b)
		_herald(b)
	vitals.tick(dt * (2.0 if player.sprinting else 1.0))
	player.stamina_regen_mult = vitals.breath_recovery_mult() * Burden.recovery(player.load_kg)
	var drain := vitals.health_drain_per_second() * dt
	if drain > 0.0 and not player.dead:
		player.body.hurt("chest", drain)
	_update_use(dt)
	_second += dt
	if _second >= 1.0:
		_second -= 1.0
		_each_second()
	_update_target()
	_update_extraction(dt)
	if player.dead:
		_finish("died")
	elif raid.is_over():
		hud.say("Night has fallen on you in the ruins. Nobody finds their way out in this.", "threat", "")
		player.dead = true
		player.on_death(null)
		_finish("died")


func _each_second() -> void:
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
	var here := MapDb.zone_at(raid.map_id, Vector2(player.global_position.x, player.global_position.z))
	if here != zone:
		zone = here
		if here != "":
			var first := raid.record_visit(0, here)
			var name := _zone_name(here)
			if visit_targets.has(here) and first:
				hud.say("You stand in %s. A quest wanted you here." % name, "quest", "")
				visit_targets.erase(here)
			hud.show_place(name)


## --trace: one line per party every five seconds, for checking the director from the console.
func _print_trace() -> void:
	print("RAID t=%.0f hp=%.0f at=%s sound=%.1f dB" % [raid.elapsed, player.health, str(Vector2i(int(player.global_position.x), int(player.global_position.z))), AudioServer.get_bus_peak_volume_left_db(0, 0)])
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


func _smite_nearest() -> void:
	var best: Fighter = null
	for f in get_tree().get_nodes_in_group("fighters"):
		if f != player and not f.dead and (best == null or f.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = f
	if best:
		best.receive_blow(player, 9999.0, "head", true, false, "cut", -1.0, true)
		print("SMITE %s, %d kills, %d containers" % [best.display_name, raid.ledger(0).kills.size(), raid.containers.size()])


func _apply_sky() -> void:
	var k := raid.elapsed / maxf(1.0, raid.duration)
	var a: Dictionary = SKY.day
	var b: Dictionary = SKY.dusk
	var t := 0.0
	if k < 0.45:
		t = 0.0
	elif k < 0.62:
		t = (k - 0.45) / 0.17
	elif k < 0.85:
		a = SKY.dusk
		b = SKY.dusk
	else:
		a = SKY.dusk
		b = SKY.night
		t = (k - 0.85) / 0.15
	t = clampf(t, 0.0, 1.0)
	var cover := float(Weather.KINDS[raid.weather].cover)
	_sky_mat.sky_horizon_color = (a.horizon as Color).lerp(b.horizon, t)
	_sky_mat.sky_top_color = (a.top as Color).lerp(b.top, t).lerp(_sky_mat.sky_horizon_color * 0.8, cover * 0.85)
	_sky_mat.ground_horizon_color = _sky_mat.sky_horizon_color * 0.55
	_sky_mat.ground_bottom_color = _sky_mat.ground_horizon_color * 0.5
	_sun.light_color = (a.sun as Color).lerp(b.sun, t)
	var wx: Dictionary = Weather.KINDS[raid.weather]
	_sun.light_energy = lerpf(a.energy, b.energy, t) * float(wx.sun)
	_sun.rotation_degrees.x = lerpf(a.pitch, b.pitch, t)
	_env.volumetric_fog_density = lerpf(a.fog, b.fog, t) * _fog_mult
	_env.ambient_light_energy = lerpf(a.ambient, b.ambient, t) * float(wx.sky_light)
	_env.fog_light_color = _sky_mat.sky_horizon_color
	world.set_horizon(_sky_mat.sky_horizon_color)


func _refresh_exits() -> void:
	var carrier := camp.loadout.carrier_view(camp.coin)
	for m in exits:
		m.set_state(raid.exit_state(m.exit_id, carrier).state)


# ------------------------------------------------------------------ interacting

func _update_target() -> void:
	target = {}
	if player.dead or loot.visible:
		return
	var eye := player.cam.global_position
	var fwd := -player.cam.global_transform.basis.z
	var best := INF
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
	elif e.is_action_pressed("release_mouse") and loot.visible:
		loot.close()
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


func _interact() -> void:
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
	if c and c.kind != "body" and c.grid.count("gilded_casket") == 0 and camp.loadout.all_items().any(func(it: Item) -> bool: return it.id == "gilded_casket"):
		bridge.casket_lifted(Vector2(player.global_position.x, player.global_position.z))
	if c:
		raid.release_container(c.id, 0)
		if props.has(c.id):
			(props[c.id] as ContainerProp).refresh(c, wanted)
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_refresh_exits()


## What you wear may have changed in the inventory: your weapon (and its rig) and your armour.
func _refresh_gear() -> void:
	player.worn = {"head": camp.loadout.item_in("head"), "body": camp.loadout.item_in("body"), "legs": camp.loadout.item_in("legs")}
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
	var c: Dictionary = raid.captives.get(key, {})
	if c.is_empty() or not raid.free_captive(key, 0):
		return
	var cp: CaptiveProp = captive_props[key]
	var exit := _nearest_exit_pos(cp.global_position)
	var route: Array[Vector3] = []
	for p in MapDb.layout(raid.map_id).path(Vector2(cp.global_position.x, cp.global_position.z), Vector2(exit.x, exit.z)):
		route.append(ground(p.x, p.y))
	cp.free_and_run(route)
	var named := str(c.id) != ""
	hud.say("%s is free and running for the way out. Get out alive to bring %s home." % [c.name, "him" if named else "them"], "quest" if named else "good", "")


## A party coming in by a road is heard from that road, so you know which way trouble is coming:
## the Host and the Order blow a horn, bandits shout to each other and laugh, wolves howl.
const HERALD_REACH := 220.0


func _herald(b: Warband) -> void:
	var at := ground(b.pos.x, b.pos.y) + Vector3.UP * 1.6
	match b.faction:
		"host", "order":
			Sounds.at(self, "horn", at, 2.0, HERALD_REACH)
		"beasts":
			Sounds.at(self, "howl", at, 0.0, HERALD_REACH)
		_:
			Sounds.voice(self, b.id, "call", at, false, 4.0, HERALD_REACH)
			get_tree().create_timer(1.1).timeout.connect(func() -> void:
				Sounds.voice(self, b.id + 1, "laugh", at + Vector3(1.5, 0, 0), false, 2.0, HERALD_REACH))


func _nearest_exit_pos(from: Vector3) -> Vector3:
	var best := from
	var best_d := INF
	for m in exits:
		var d := m.global_position.distance_to(from)
		if d < best_d:
			best_d = d
			best = m.global_position
	return best


func _on_body_dropped(container_id: String, at: Vector3) -> void:
	var c := raid.container(container_id)
	if c == null:
		return
	var p := ContainerProp.new()
	add_child(p)
	p.build(c)
	p.global_position = ground(at.x, at.z)
	p.refresh(c, wanted)
	props[container_id] = p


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
	Sounds.flat(self, "sting_out" if outcome == "extracted" else "sting_dead", -4.0)
	_end_t = 0.0
	player.frozen = true
	if loot.visible:
		loot.close()


func _zone_name(zone_id: String) -> String:
	for z in raid.map.zones:
		if z.id == zone_id:
			return z.name
	return zone_id


# ------------------------------------------------------------------ sound

const WIND := {"clear": 0.35, "overcast": 0.55, "rain": 0.7, "fog": 0.25}

var ambience: Ambience
var _water_spots: Array[Vector2] = []
var _hit_t := -100.0


func _start_sound() -> void:
	Sounds.setup()
	Sounds.layout = MapDb.layout(raid.map_id)
	Sounds.listener = player
	var layout := Sounds.layout
	for y in layout.height:
		for x in layout.width:
			var k := layout.kind(Vector2i(x, y))
			if k == TileLayout.WATER or k == TileLayout.DEEP:
				_water_spots.append(layout.tile_centre(Vector2i(x, y)))
	ambience = Ambience.new()
	ambience.state_of = _sound_state
	for f in world.flames:
		ambience.fire_spots.append(f[0])
	add_child(ambience)
	player.wounded.connect(func(_part: String, _what: String) -> void: _hit_t = raid.elapsed)
	Sounds.flat(self, "sting_begin", -6.0)


## What the place sounds like from where you stand, for the ambience.
func _sound_state() -> Dictionary:
	var here := Vector2(player.global_position.x, player.global_position.z)
	var fire_d := INF
	for f in world.flames:
		fire_d = minf(fire_d, here.distance_to(Vector2(f[0].x, f[0].z)))
	var water_d := INF
	for w in _water_spots:
		water_d = minf(water_d, here.distance_to(w))
	var tension := 1.0 if raid.elapsed - _hit_t < 5.0 else 0.0
	for b: Warband in director.bands:
		if b.engaged and b.pos.distance_to(here) < 40.0:
			tension = 1.0
	return {
		"shelter": 1.0 if world.roofed.has(Sounds.layout.to_tile(here)) else 0.0,
		"fire": clampf(1.0 - (fire_d - 1.5) / 12.0, 0.0, 1.0),
		"water": clampf(1.0 - (water_d - 2.0) / 14.0, 0.0, 1.0),
		"tension": tension,
		"dusk": raid.darkness(),
		"wind": float(WIND.get(raid.weather, 0.5)),
		"rain": 0.6 if raid.weather == "rain" else 0.0,
	}
