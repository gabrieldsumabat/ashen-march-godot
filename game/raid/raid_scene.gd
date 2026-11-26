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
var hud: RaidHud
var loot: LootWindow
var vitals := Vitals.new()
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


## For captures: --at=x,z puts you somewhere, --face=degrees turns you, --still keeps the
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
		elif a.begins_with("--open="):
			_test_open = a.substr(7)
		elif a == "--smite":
			_test_smite = true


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
	_env.volumetric_fog_albedo = Color(0.5, 0.54, 0.54)
	_env.tonemap_exposure = 0.9
	_fog_mult = float(Weather.KINDS[raid.weather].fog)
	_read_test_args()
	_terrain()
	_tint_ground()
	VillageBuilder.build(self, raid.map, rng)
	_grass()
	_thin_grass()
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
	loot = LootWindow.new()
	layer.add_child(loot)
	loot.closed.connect(_on_loot_closed)
	loot.used.connect(_on_item_used)
	_opening_lines()
	_apply_sky()
	if _test_open == "kit":
		_open_window(null)
	elif _test_open != "" and raid.open_container(_test_open, 0, camp.loadout.carrier_view(camp.coin)).ok:
		_open_window(raid.container(_test_open))


func _roll_own_raid() -> void:
	var minutes := Game.raid_minutes
	Game.raid = RaidSetup.create({"map_id": "dunmere", "seed": 7, "day": camp.day, "start_id": "south_ford",
		"minutes": minutes if minutes > 0.0 else 18.0, "rescued": camp.flags.rescued})
	Game.raid_seed = 7
	Game.party.start_raid("dunmere", "south_ford")
	Game.director = RaidDirector.new(Game.raid, camp.world.presence_for_raid("dunmere", camp.day), Dice.new(7), 1, Game.BUILT_UNITS)
	Game.director.populate()


## A gentle bowl: flat in the village, rising into the woods at the edge.
func height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var h := noise.get_noise_2d(x, z) * 2.2 * (0.2 + 0.8 * smoothstep(30.0, 70.0, r))
	return h + clampf((r - 64.0) * 0.45, 0.0, 7.0)


# ------------------------------------------------------------------ building the raid

func _grab_environment() -> void:
	for c in get_children():
		if c is WorldEnvironment:
			_env = (c as WorldEnvironment).environment
			_sky_mat = _env.sky.sky_material as ProceduralSkyMaterial
		elif c is DirectionalLight3D:
			_sun = c


## The look-dev ground is tuned for dusk; a raid starts in daylight, so it is toned down.
func _tint_ground() -> void:
	var terrain := _last_child_of(MeshInstance3D) as MeshInstance3D
	if terrain and terrain.material_override is StandardMaterial3D:
		(terrain.material_override as StandardMaterial3D).albedo_color = Color(0.76, 0.8, 0.7)


## The look-dev meadow is dense; in the village it is trampled: a quarter of it, none inside
## buildings or on the roads.
func _thin_grass() -> void:
	var mmi := _last_child_of(MultiMeshInstance3D) as MultiMeshInstance3D
	if mmi == null:
		return
	var mm := mmi.multimesh
	var keep: Array[Transform3D] = []
	for i in mm.instance_count:
		var t := mm.get_instance_transform(i)
		var p := Vector2(t.origin.x, t.origin.z)
		if rng.randf() < 0.25 and not _in_building(p, 1.0) and _road_distance(p) > 2.0:
			keep.append(t)
	mm.instance_count = keep.size()
	for i in keep.size():
		mm.set_instance_transform(i, keep[i])


func _in_building(p: Vector2, margin: float) -> bool:
	for b in raid.map.get("buildings", []):
		var half: Vector2 = b.size * 0.5 + Vector2(margin, margin)
		if absf(p.x - b.pos.x) < half.x and absf(p.y - b.pos.y) < half.y:
			return true
	return false


func _road_distance(p: Vector2) -> float:
	var hub: Vector2 = raid.map.anchors.hub
	var best := INF
	for list_name in ["starts", "exits"]:
		for e in raid.map.get(list_name, []):
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, e.pos, hub).distance_to(p))
	return best


func _last_child_of(type: Variant) -> Node:
	for i in range(get_child_count() - 1, -1, -1):
		if is_instance_of(get_child(i), type):
			return get_child(i)
	return null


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
	player.equip(rig if rig != "" else "axe")
	player.armor = camp.loadout.armor_class()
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
			Game.finish_raid(outcome, extract_exit)
		return
	raid.advance(dt)
	var me: Array[Vector2] = [Vector2(player.global_position.x, player.global_position.z)]
	director.tick(dt, me)
	for e in director.drain_events():
		hud.say(e.text, e.severity, e.faction)
	for b in director.drain_new_bands():
		bridge.spawn(b)
	vitals.tick(dt)
	player.stamina_regen_mult = vitals.breath_recovery_mult()
	var drain := vitals.health_drain_per_second() * dt
	if drain > 0.0 and not player.dead:
		player.health -= drain
		if player.health <= 0.0:
			player.health = 0.0
			player.dead = true
			player.on_death(null)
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
	print("RAID t=%.0f hp=%.0f at=%s" % [raid.elapsed, player.health, str(Vector2i(int(player.global_position.x), int(player.global_position.z)))])
	for b in director.bands:
		if b.is_gone():
			continue
		print("  band %d %-8s %-12s obj=%-6s tactic=%-8s agg=%d engaged=%s alive=%d pos=%s dest=%s" % [b.id, b.faction, b.template, b.objective_kind(),
			b.tactic, b.aggression, str(b.engaged), b.alive_count(), str(Vector2i(b.pos)), str(Vector2i(b.dest)) if b.has_dest else "-"])


func _smite_nearest() -> void:
	var best: Fighter = null
	for f in get_tree().get_nodes_in_group("fighters"):
		if f != player and not f.dead and (best == null or f.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = f
	if best:
		best.receive_blow(player, 9999.0, "head", true, false, false, false, -1.0, true)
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
	_sky_mat.sky_top_color = (a.top as Color).lerp(b.top, t)
	_sky_mat.sky_horizon_color = (a.horizon as Color).lerp(b.horizon, t)
	_sky_mat.ground_horizon_color = _sky_mat.sky_horizon_color * 0.55
	_sky_mat.ground_bottom_color = _sky_mat.ground_horizon_color * 0.5
	_sun.light_color = (a.sun as Color).lerp(b.sun, t)
	_sun.light_energy = lerpf(a.energy, b.energy, t)
	_sun.rotation_degrees.x = lerpf(a.pitch, b.pitch, t)
	_env.volumetric_fog_density = lerpf(a.fog, b.fog, t) * _fog_mult
	_env.ambient_light_energy = lerpf(a.ambient, b.ambient, t)
	_env.fog_light_color = _sky_mat.sky_horizon_color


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
	for key in captive_props:
		var cp: CaptiveProp = captive_props[key]
		if not is_instance_valid(cp) or cp.freed:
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


func _interact() -> void:
	if target.kind == "captive":
		_free_captive(target.id)
		return
	var res := raid.open_container(target.id, 0, camp.loadout.carrier_view(camp.coin))
	if not res.ok:
		hud.say(res.reason, "threat", "")
		return
	_open_window(raid.container(target.id))


func _open_window(c: RaidContainer) -> void:
	player.frozen = true
	player.raise_guard(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	loot.open(c, camp.loadout, wanted, vitals)


func _on_loot_closed(c: RaidContainer) -> void:
	if c:
		raid.release_container(c.id, 0)
		if props.has(c.id):
			(props[c.id] as ContainerProp).refresh(c, wanted)
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_refresh_exits()


func _on_item_used(res: Dictionary) -> void:
	if float(res.heal) > 0.0:
		player.health = minf(player.max_health, player.health + float(res.heal))
	hud.say("Used: %s." % res.text, "good", "")


func _free_captive(key: String) -> void:
	var c: Dictionary = raid.captives.get(key, {})
	if c.is_empty() or not raid.free_captive(key, 0):
		return
	var cp: CaptiveProp = captive_props[key]
	var exit := _nearest_exit_pos(cp.global_position)
	var route: Array[Vector3] = []
	for p in MapPaths.route(raid.map, Vector2(cp.global_position.x, cp.global_position.z), Vector2(exit.x, exit.z)):
		route.append(ground(p.x, p.y))
	cp.free_and_run(route)
	var named := str(c.id) != ""
	hud.say("%s is free and running for the way out. Get out alive to bring %s home." % [c.name, "him" if named else "them"], "quest" if named else "good", "")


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
	p.global_position = Vector3(at.x, block_top(at.x, at.z), at.z)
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
	_end_t = 0.0
	player.frozen = true
	if loot.visible:
		loot.close()


func _zone_name(zone_id: String) -> String:
	for z in raid.map.zones:
		if z.id == zone_id:
			return z.name
	return zone_id
