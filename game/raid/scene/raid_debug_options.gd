class_name RaidDebugOptions
extends RefCounted
## What the command line asks of a raid for captures and checks, read through Args: where to stand,
## what to open, who to wound, and the prints that show how the director and the men are doing.
##   --at=x,z puts you somewhere, --face=degrees turns you, --open=<id>|kit|body opens a container
##   (or your kit, or a knight's body dropped beside you), --hurt wounds you, --still keeps the
##   player out of the input loop (the camera holds still for the shot), --trace prints every party
##   every five seconds, --smite fells the nearest enemy every 4 s, --map opens the map, --free cuts
##   the nearest captive loose, --pause opens the Esc menu; in co-op --watch turns you to the
##   nearest other player and --swing strikes every second and a half (with --still); --watch-leader
##   turns you to the nearest man who leads a party (a gang's boss), for capturing him.
##   --hunt=metres: every man within that far of you is set on you and told each second where you
##   are (for checking how they find their way to you); with --trace each prints when he reaches
##   you, every man who stands stuck prints where and against what (STUCK), and every five seconds
##   the count of it all is printed (TALLY, MINDS). --navmap=x,z prints the walk grid round a place.
##   --rules checks the map against the rules every map must keep (MapRules) and leaves.
##   --there-and-back=S: S seconds in you are set down a dozen paces from where you came up, and two
##   seconds later back on it, and each second prints how far the cellar is from taking you (CELLAR):
##   for checking that it takes you out only once you have stepped away from it.
##   --above=metres: the raid is looked at from that far over the ground at --at, toward --look=x,z
##   (or straight down), in a plain noon light with no fog, for capturing the lie of the land: a
##   hill, a quarry.

const TRACE_EVERY := 5
const SMITE_EVERY := 4
const SMITE_DAMAGE := 9999.0
const SWING_EVERY := 1.5
const SWING_HOLD := 0.08
const WATCH_HEIGHT := 1.3
const FRAME_SETTLE := 3.0          # seconds the world takes to stand up, left out of the frame timing
const HUNT_REACHED := 3.0          # metres: a hunter this near has come to you
const TRACE_NEAR := 30.0           # metres: men this near you are printed in full under --trace
const FLANK_NOTE := " (on your flank)"
const OPEN_BODY_BESIDE := Vector2(1.5, 0.0)
const OPEN_BODY_SEED := 3
const STEPPED_AWAY := 12.0         # metres --there-and-back sets you down from where you came up
const HURT_ARM := 25.0
const HURT_CHEST := 30.0
const NAV_RADIUS := 48             # cells each way round the place --navmap prints
const NAV_SAMPLES := 60            # steps along each stretch of the way, to mark the cells it crosses
const MS_PER_S := 1000.0
const ABOVE_FAR := 700.0           # how far the eye over the ground sees (--above)
const ABOVE_NOON := 1.6            # the energy of the plain light it sees by

var scene: RaidScene
var at := Vector2.INF
var face := 0.0
var still := false
var trace := false
var open := ""
var smite := false
var hurt := false
var show_map := false
var cut_free := false
var pause := false
var swing := false
var watch := false
var watch_leader := false
var hunt := 0.0
var there_and_back := -1.0
var _there_step := 0      # --there-and-back: 0 not gone yet, 1 away, 2 back
var _hunt_reached := {}   # Raider -> seconds he took to come to you
var _frame_ms := 0.0      # --trace: the time from each physics frame to the next, summed (run headless, that is all a frame costs)
var _frames := 0
var _frame_began := 0
var _swing_t := 0.0


func _init(owner_scene: RaidScene) -> void:
	scene = owner_scene


func read() -> void:
	at = Args.vec2("--at")
	face = Args.number("--face", 0.0)
	still = Args.has("--still")
	trace = Args.has("--trace")
	if trace:
		FightTrace.on = true
	open = Args.text("--open")
	smite = Args.has("--smite")
	hurt = Args.has("--hurt")
	show_map = Args.has("--map")
	cut_free = Args.has("--free")
	pause = Args.has("--pause")
	swing = Args.has("--swing")
	watch = Args.has("--watch")
	watch_leader = Args.has("--watch-leader")
	hunt = Args.number("--hunt", 0.0)
	there_and_back = Args.number("--there-and-back", -1.0)


## What the options ask for once the raid stands.
func apply() -> void:
	scene.hud.show_map = show_map
	scene.hud.visible = not Args.has("--no-hud")   # a picture of the place, nothing over it
	if Args.given("--above"):
		_look_from_above(Args.number("--above"))
	if Args.given("--navmap"):
		print_nav(Args.vec2("--navmap"))   # here, not as the grid is drawn: the raid is built before you are put in it
	if trace:
		for k in scene.captive_props:
			var cp: Node3D = scene.captive_props[k]
			print("CAPTIVE %s at (%.0f, %.0f)" % [k, cp.global_position.x, cp.global_position.z])
	if pause:
		scene.pause_menu.call_deferred()
	if cut_free and not scene.captive_props.is_empty():
		scene.captives.free_captive(_nearest_captive())
	if hurt:
		_wound_the_player()
	if open == "body":
		var player_at := scene.player.map_pos() + OPEN_BODY_BESIDE
		open = scene.raid.add_body(player_at, LootRoller.roll("pockets_rich", scene.raid.tier, Dice.new(OPEN_BODY_SEED)), "Knight (Order of the White Hart)", UnitKits.roll("knight", Dice.new(OPEN_BODY_SEED)))
	if open == "kit":
		scene.searching.open_window(null)
	elif open != "" and scene.raid.open_container(open, 0, scene.camp.loadout.carrier_view(scene.camp.coin)).ok:
		scene.searching.search(scene.raid.container(open))
	for pair: String in Args.text("--carry").split(",", false):   # --carry=bread:6,honey:2 puts things found this raid in your pack
		var id := pair.get_slice(":", 0)
		for i in (int(pair.get_slice(":", 1)) if pair.contains(":") else 1):
			scene.camp.loadout.take_in(Item.found(id))
	if Args.given("--speak") and scene.war_dealings.men.has(Args.text("--speak")):   # --speak=order (or mamluks): that side's man speaks to you at once
		scene.war_dealings.speak(Args.text("--speak"))
		for press: String in Args.text("--press").split(",", false):   # --press=hand,take: as if those buttons were pressed, in turn
			var side := Args.text("--speak")
			match press:
				"take":
					scene.war_dealings.talk.take_asked.emit(side)
				"hand":
					scene.war_dealings.talk.hand_in_asked.emit(side)
				"gear":
					scene.war_dealings.talk.gear_asked.emit(side)
				"castle":
					scene.war_dealings.talk.castle_asked.emit(side)
				"close":
					scene.war_dealings.talk.close()
				"burn":
					scene.war_dealings.act({"kind": "burn"})


## An eye that far over the ground where you stand, turned to --look (or straight down), with the
## fog lifted and a plain light from overhead.
func _look_from_above(height: float) -> void:
	var sky := scene.builder.sky
	sky.env.fog_enabled = false
	sky.env.volumetric_fog_enabled = false
	var noon := DirectionalLight3D.new()
	noon.light_energy = ABOVE_NOON
	noon.rotation_degrees = Vector3(-60.0, 30.0, 0.0)
	scene.add_child(noon)
	var from := scene.player.map_pos()
	var eye := Camera3D.new()
	eye.far = ABOVE_FAR
	scene.add_child(eye)
	eye.global_position = scene.ground(from.x, from.y) + Vector3.UP * height
	if Args.given("--look"):
		var look := Args.vec2("--look")
		eye.look_at(scene.ground(look.x, look.y))
	else:
		eye.rotation_degrees.x = -90.0
	eye.make_current()
	scene.hud.visible = false


func _there_and_back(second: int) -> void:
	var came_up: Vector2 = MapDb.start_def(scene.raid.map_id, scene.raid.start_id).pos
	if _there_step == 0 and scene.raid.elapsed >= there_and_back:
		_there_step = 1
		scene.player.global_position = scene.ground(came_up.x + STEPPED_AWAY, came_up.y) + RaidBuilder.PLAYER_LIFT
	elif _there_step == 1 and scene.raid.elapsed >= there_and_back + 2.0:
		_there_step = 2
		scene.player.global_position = scene.ground(came_up.x, came_up.y) + RaidBuilder.PLAYER_LIFT
	print("CELLAR t=%d: you are %.1f m from it, %d%% of the way to slipping out, ending '%s'" % [second, scene.player.map_pos().distance_to(came_up), roundi(scene.way_out.progress() * 100.0), scene.ending])


func _nearest_captive() -> String:
	var props: Dictionary = scene.captive_props
	var near: String = props.keys()[0]
	for k in props:
		if (props[k] as Node3D).global_position.distance_to(scene.player.global_position) < (props[near] as Node3D).global_position.distance_to(scene.player.global_position):
			near = k
	return near


func _wound_the_player() -> void:
	var body := scene.player.body
	body.hurt("left_arm", HURT_ARM)
	body.hurt("chest", HURT_CHEST)
	body.heavy.left_arm = true
	body.light.belly = 1
	body.broken.right_leg = true


## Every physics frame.
func each_frame(dt: float) -> void:
	if trace:
		_time_frame()
	if watch_leader:
		_watch_leader()
	if swing or watch:
		_test_party(dt)


## Every second of the raid.
func each_second() -> void:
	if hunt > 0.0:
		_hunt()
	var second := int(scene.raid.elapsed)
	if there_and_back >= 0.0:
		_there_and_back(second)
	if trace and second % TRACE_EVERY == 0:
		_print_trace()
	if smite and second % SMITE_EVERY == 0:
		_smite_nearest()


## --watch and --swing (co-op captures): look at the nearest other player; strike now and then.
func _test_party(dt: float) -> void:
	var player := scene.player
	if watch and scene.sync:
		var near: Raider = null
		for r: Raider in scene.sync.avatars.values():
			if is_instance_valid(r) and (near == null or r.global_position.distance_to(player.global_position) < near.global_position.distance_to(player.global_position)):
				near = r
		if near:
			player.bot_look_at = near.global_position + Vector3.UP * WATCH_HEIGHT
			player.bot_has_look = true
	if swing:
		_swing_t += dt
		if _swing_t >= SWING_EVERY:
			_swing_t = 0.0
			player.press_attack()
			scene.get_tree().create_timer(SWING_HOLD).timeout.connect(player.release_attack)


## --trace: how long this physics frame took, by the clock, from the one before it; the first
## seconds (the world standing up, the walk grid drawn) are left out.
func _time_frame() -> void:
	var now := Time.get_ticks_usec()
	if scene.raid.elapsed > FRAME_SETTLE and _frame_began > 0:
		_frame_ms += (now - _frame_began) / MS_PER_S
		_frames += 1
	_frame_began = now


## --trace: one line per party every five seconds, for checking the director from the console.
func _print_trace() -> void:
	var director := scene.director
	if director == null:
		return
	var raid := scene.raid
	var player := scene.player
	var bridge := scene.bridge
	var frames := Engine.get_physics_frames()
	print("RAID t=%.0f hp=%.0f at=%s sound=%.1f dB" % [raid.elapsed, player.health, str(Vector2i(int(player.global_position.x), int(player.global_position.z))), AudioServer.get_bus_peak_volume_left_db(0, 0)])
	FightTrace.minds(frames, _frame_ms / maxf(_frames, 1))
	FightTrace.tally(raid.elapsed, ", %d reached you" % _hunt_reached.size())
	for b in director.bands:
		if b.is_gone():
			continue
		var looking := bridge.members(b).filter(func(r: Raider) -> bool: return r.looking).size()
		print("  band %d %-8s %-12s obj=%-6s tactic=%-8s agg=%d engaged=%s alive=%d looking=%d pos=%s dest=%s" % [b.id, b.faction, b.template, b.objective_kind(),
			b.tactic, b.aggression, str(b.engaged), b.alive_count(), looking, str(Vector2i(b.pos)), str(Vector2i(b.dest)) if b.has_dest else "-"])
		var near := bridge.members(b).any(func(r: Raider) -> bool: return r.global_position.distance_to(player.global_position) < TRACE_NEAR)
		if b.engaged or near:
			for r in bridge.members(b):
				var to := player.global_position - r.global_position
				var facing := rad_to_deg(r.facing().angle_to(Vector3(to.x, 0, to.z)))
				print("    %-10s %-5s %4.1f m  %s aware %.2f, you %d deg off his face, sees %s (sight %.0f m, clear %s, dusk %.2f, t %.0f)%s" % [r.kind, r.role, to.length(), r.state, r.awareness, roundi(facing), str(r.sees_target), Senses.sight(r.view, Raider.dusk, false, false, Raider.raid_time), str(r.sees_point(player.global_position)), Raider.dusk, Raider.raid_time, FLANK_NOTE if r.roles.on_flank() else ""])


## --hunt: every man within reach of you is set on you, and knows where you are.
func _hunt() -> void:
	var bridge := scene.bridge
	if bridge == null:
		return
	var player := scene.player
	for b: Warband in scene.director.bands:
		for r in bridge.members(b):
			var off := r.global_position.distance_to(player.global_position)
			if off > hunt:
				continue
			r.friendly = false
			r.standoff = 0
			r.retarget(player)
			r.engage()
			r.last_seen = player.global_position
			r.lost_t = 0.0
			if off < HUNT_REACHED and not _hunt_reached.has(r):
				_hunt_reached[r] = scene.raid.elapsed
				if trace:
					print("REACHED %.0f %s" % [scene.raid.elapsed, r.display_name])


func _smite_nearest() -> void:
	var player := scene.player
	var best: Fighter = null
	for f in scene.get_tree().get_nodes_in_group("fighters"):
		if f != player and not f.dead and not f.is_player_side() and (best == null or f.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = f
	if best:
		var blow := Blow.new(player, SMITE_DAMAGE, "head")
		blow.heavy = true
		blow.unblockable = true
		best.receive_blow(blow)
		print("SMITE %s, %d kills, %d containers" % [best.display_name, scene.raid.ledger(0).kills.size(), scene.raid.containers.size()])


## --navmap=x,z: the walk grid for 12 m round a place, a letter to a cell ('#' shut, '.' open, 'o'
## on the way from the place to you), and how long that way took to find.
func print_nav(middle: Vector2) -> void:
	var nav := Raider.nav
	var player := scene.player
	var began := Time.get_ticks_usec()
	var way := nav.path(middle, player.map_pos())
	print("WAY from %s to you: %d corners, %.1f m, reached %s, %d us" % [str(middle), way.size(), NavGrid.length(middle, way), str(nav.reached), Time.get_ticks_usec() - began])
	began = Time.get_ticks_usec()
	nav.path(middle, player.map_pos())
	print("WAY again: %d us" % (Time.get_ticks_usec() - began))
	var on_way := {}
	var here := middle
	for p in way:
		for i in NAV_SAMPLES:
			on_way[nav.cell_of(here.lerp(p, i / float(NAV_SAMPLES)))] = true
		here = p
	var c := nav.cell_of(middle)
	for y in range(c.y - NAV_RADIUS, c.y + NAV_RADIUS + 1):
		var row := ""
		for x in range(c.x - NAV_RADIUS, c.x + NAV_RADIUS + 1):
			row += "o" if on_way.has(Vector2i(x, y)) else ("." if nav.open(Vector2i(x, y)) else "#")
		print(row)


## --rules: the map as it stands is held to the rules every map must keep (MapRules): each thing
## that breaks one is printed (RULE), then how many, and the game is left, with 1 if any did.
func check_rules() -> void:
	var raid := scene.raid
	var plan := MapDb.village(raid.map_id)
	var stood := []
	for c: RaidContainer in raid.containers.values():
		stood.append({"id": c.id, "pos": c.pos})
	var broken := MapRules.check(Raider.nav, plan, MapRules.places_of(raid.map), stood, scene.world.dress.floor_heights(plan, Raider.nav))
	for b in broken:
		print("RULE %-10s at (%.1f, %.1f): %s" % [b.rule, b.at.x, b.at.y, b.text])
	print("RULES %s: %d broken, of %d buildings, %d things to search and %d places" % [raid.map_id, broken.size(), plan.buildings.size(), stood.size(), MapRules.places_of(raid.map).size()])
	scene.get_tree().quit(1 if not broken.is_empty() else 0)


## --watch-leader: you look at the nearest man who leads a party (a gang's boss or lieutenant), for
## capturing him (with --still).
func _watch_leader() -> void:
	var player := scene.player
	var near: Raider = null
	for f in scene.get_tree().get_nodes_in_group("fighters"):
		var r := f as Raider
		if r and not r.dead and r.display_name != "" and (near == null or r.global_position.distance_to(player.global_position) < near.global_position.distance_to(player.global_position)):
			near = r
	if near:
		player.bot_look_at = near.global_position + Vector3.UP * WATCH_HEIGHT
		player.bot_has_look = true
