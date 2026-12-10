class_name RaidPerf
extends ScenePart
## --perf: where a raid's frame time goes, printed every PRINT_EVERY seconds (PERF) and summed up
## when it ends (PERF SUM), for weighing what a larger map would cost. Run headless with
## --fixed-fps the frames follow each other as fast as they can be worked, so the time between
## physics frames is what the raid costs the machine; run in a window it adds the drawing. Each
## second of raid has 60 physics frames and (at --fixed-fps 30) 30 idle ones; ms are per physics frame.
##   frame   ms from one physics frame to the next, idle frames included (mean, the worst tenth's
##           mean, and the longest: a frame that long is a freeze you see)
##   ways    ways found over the walk grid (NavGrid.path), the ms each took on average and the longest
##   bodies  parties given their bodies (WarbandBridge.spawn) and the longest that took, ms
## A frame longer than LONG_FRAME is told on its own (PERF LONG), with the steps of it that took
## longest: the raid's frame and the bridge's mark each of theirs as it ends (lap).
##   minds   every man's own frame (Raider._physics_process: senses, ways, fighting)
##   dir     the director's tick; bridge: WarbandBridge's frame (brawls, orders, reports)
##   rest    frame less minds, dir and bridge: the physics step, animation and skeletons, drawing
##   proc    Godot's own count of an idle frame (animation, skeletons, _process), ms per idle frame
##   men     bodies standing; near: within NEAR m of a player; spared: far from every player, so
##           posed only now and then (RaiderFar); torches: lights they carry
##           and why their parties have them (BodyRange.why; none: no need, under --all-bodies)
##   draws   draw calls and objects drawn (a window only); cpu/gpu: the viewport's render ms;
##           fps: frames drawn a second (a window only: the cap is Options.MOST_FPS, or --max-fps)

const PRINT_EVERY := 10
const SETTLE := 3.0
const NEAR := 150.0
const US_PER_MS := 1000.0
const WORST_SHARE := 0.1
const LONG_FRAME := 33.0   # ms: a frame this long is a hitch anyone sees

var on := false
var dir_us := 0
var bridge_us := 0
var spawns := 0           # parties given bodies since the last sample
var spawn_worst_us := 0   # and the longest that took
var longest := 0.0        # the longest frame of the whole run, ms
var long_frames := 0      # frames of the run longer than LONG_FRAME
var _lap_at := 0          # when the step being timed began
var _laps := {}           # step -> microseconds of this frame
var _mind_then := 0       # FightTrace.mind_us, the director's and the bridge's time as they stood a frame ago
var _dir_then := 0
var _bridge_then := 0
var _began := 0
var _frames: Array[float] = []   # this second's
var _all: Array[float] = []
var _mind_from := 0
var _sum := {}            # name -> summed per-second samples
var _samples := 0
var _men_peak := 0
var _men_seconds := 0     # body-seconds: every man standing, each second


func _init(owner_scene: RaidScene) -> void:
	super(owner_scene)
	on = Args.has("--perf")
	if on and DisplayServer.get_name() != "headless":
		RenderingServer.viewport_set_measure_render_time(scene.get_viewport().get_viewport_rid(), true)


func each_frame() -> void:
	var now := Time.get_ticks_usec()
	if scene.raid.elapsed > SETTLE and _began > 0:
		var ms := (now - _began) / US_PER_MS
		_frames.append(ms)
		_all.append(ms)
		longest = maxf(longest, ms)
		if ms > LONG_FRAME:
			long_frames += 1
			print("PERF LONG t=%.1f a frame of %.0f ms: minds %.1f, director %.1f, bridge %.1f (ways this second %d, the longest %.1f ms; bodies given %d, the longest %.1f ms)" % [scene.raid.elapsed, ms,
				(FightTrace.mind_us - _mind_then) / US_PER_MS, (dir_us - _dir_then) / US_PER_MS, (bridge_us - _bridge_then) / US_PER_MS,
				FightGround.nav.found if FightGround.nav else 0, (FightGround.nav.found_worst_us if FightGround.nav else 0) / US_PER_MS, spawns, spawn_worst_us / US_PER_MS])
			print("PERF LONG   of it: " + _longest_laps())
	_began = now
	_laps.clear()
	_lap_at = now
	_mind_then = FightTrace.mind_us
	_dir_then = dir_us
	_bridge_then = bridge_us


## A step of the frame has ended: the time since the last one ended is its own.
func lap(step: String) -> void:
	if not on:
		return
	var now := Time.get_ticks_usec()
	_laps[step] = int(_laps.get(step, 0)) + now - _lap_at
	_lap_at = now


## The steps of this frame that took longest, in words.
func _longest_laps() -> String:
	var steps := _laps.keys()
	steps.sort_custom(func(a: String, b: String) -> bool: return int(_laps[a]) > int(_laps[b]))
	var told: Array = steps.slice(0, 4).map(func(step: String) -> String: return "%s %.1f ms" % [step, int(_laps[step]) / US_PER_MS])
	return ", ".join(told) if not told.is_empty() else "nothing timed"


func each_second() -> void:
	if scene.raid.elapsed <= SETTLE:
		_all.clear()
		_reset_counters()
		return
	var s := _sample()
	_samples += 1
	for k in s:
		_sum[k] = float(_sum.get(k, 0.0)) + float(s[k])
	_men_peak = maxi(_men_peak, int(s.men))
	_men_seconds += int(s.men)
	if int(scene.raid.elapsed) % PRINT_EVERY == 0:
		print("PERF t=%.0f %s" % [scene.raid.elapsed, _line(s)])


func summary() -> void:
	if _samples == 0:
		return
	var mean := {}
	for k in _sum:
		mean[k] = float(_sum[k]) / _samples
	var all := _all.duplicate()
	all.sort()
	var worst := all.slice(int(all.size() * (1.0 - WORST_SHARE)))
	mean.frame = _mean(all)
	mean.worst = _mean(worst)
	print("PERF SUM over %.0f s, %d frames: %s, men peak %d, body-seconds %d, longest frame %.0f ms, %d frames over %.0f ms" % [scene.raid.elapsed, all.size(), _line(mean), _men_peak, _men_seconds, longest, long_frames, LONG_FRAME])


func _reset_counters() -> void:
	_frames.clear()
	_mind_from = FightTrace.mind_us
	dir_us = 0
	bridge_us = 0
	_dir_then = 0
	_bridge_then = 0
	spawns = 0
	spawn_worst_us = 0
	if FightGround.nav:
		FightGround.nav.found = 0
		FightGround.nav.found_us = 0
		FightGround.nav.found_worst_us = 0


## This second's figures: frame times since the last sample, and the counts as they stand.
func _sample() -> Dictionary:
	var fresh := _frames.duplicate()
	var sorted := fresh.duplicate()
	sorted.sort()
	var n := maxf(1.0, fresh.size())
	var men := 0
	var near := 0
	var torches := 0
	var spared := 0
	var why_men := {}   # BodyRange.why -> men standing for it ("": no need, under --all-bodies)
	var spots := _player_spots()
	if scene.bridge:
		for band_id in scene.bridge.bodies:
			var why: String = scene.bridge.why_of.get(band_id, "")
			for r in scene.bridge.bodies[band_id]:
				if not WarbandBridge.is_up(r):
					continue
				men += 1
				why_men[why] = int(why_men.get(why, 0)) + 1
				var at := Vector2((r as Raider).global_position.x, (r as Raider).global_position.z)
				if spots.any(func(p: Vector2) -> bool: return p.distance_to(at) <= NEAR):
					near += 1
				if (r as Raider).torch_arm:
					torches += 1
				if (r as Raider).distance.far:
					spared += 1
	var vp := scene.get_viewport().get_viewport_rid()
	var nav := FightGround.nav
	var s := {
		"frame": _mean(fresh),
		"worst": _mean(sorted.slice(int(sorted.size() * (1.0 - WORST_SHARE)))),
		"long": float(sorted[-1]) if not sorted.is_empty() else 0.0,
		"ways": nav.found if nav else 0,
		"way_ms": (nav.found_us / US_PER_MS / maxf(1.0, nav.found)) if nav else 0.0,
		"way_worst": (nav.found_worst_us / US_PER_MS) if nav else 0.0,
		"spawns": spawns,
		"spawn_worst": spawn_worst_us / US_PER_MS,
		"minds": (FightTrace.mind_us - _mind_from) / US_PER_MS / n,
		"dir": dir_us / US_PER_MS / n,
		"bridge": bridge_us / US_PER_MS / n,
		"proc": Performance.get_monitor(Performance.TIME_PROCESS) * US_PER_MS,
		"men": men,
		"for_fight": why_men.get(BodyRange.FIGHTING, 0),
		"for_player": why_men.get(BodyRange.PLAYER, 0),
		"for_foe": why_men.get(BodyRange.FOE, 0),
		"for_none": why_men.get("", 0),
		"near": near,
		"spared": spared,
		"torches": torches,
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"bodies3d": Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS),
		"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"cpu": RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(),
		"gpu": RenderingServer.viewport_get_measured_render_time_gpu(vp),
		"fps": Engine.get_frames_per_second(),
	}
	_reset_counters()
	return s


func _player_spots() -> Array[Vector2]:
	if scene.director and not scene.director.players.is_empty():
		return scene.director.players
	return [player.map_pos()]


func _line(s: Dictionary) -> String:
	return "frame %.2f worst %.2f longest %.1f | minds %.2f dir %.2f bridge %.2f rest %.2f | ways %d at %.2f longest %.1f | bodies %d longest %.1f | proc %.2f | men %d near %d spared %d torches %d (for a fight %d, a player %d, a foe %d, none %d) | nodes %d active %d | draws %d objects %d cpu %.2f gpu %.2f fps %d" % [
		s.frame, s.worst, s.long, s.minds, s.dir, s.bridge, s.frame - s.minds - s.dir - s.bridge, s.ways, s.way_ms, s.way_worst, s.spawns, s.spawn_worst, s.proc, s.men, s.near, s.spared, s.torches,
		s.for_fight, s.for_player, s.for_foe, s.for_none,
		s.nodes, s.bodies3d, s.draws, s.objects, s.cpu, s.gpu, s.fps]


static func _mean(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for v in values:
		total += float(v)
	return total / values.size()
