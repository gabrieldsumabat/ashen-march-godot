class_name TutorialPerf
extends RefCounted
## --perf: what the tutorial costs the machine, printed every PRINT_EVERY seconds (PERF): frames
## drawn a second, the longest frame of those seconds, Godot's own count of an idle and a physics
## frame, the men's minds (FightTrace.mind_us), and what was drawn. A frame longer than LONG_FRAME
## is told on its own (PERF LONG) with the day's stage, for finding what froze it.

const PRINT_EVERY := 5.0
const LONG_FRAME := 33.0   # ms: a frame this long is a hitch anyone sees

var scene: TutorialScene
var _t := 0.0
var _frames := 0
var _worst := 0.0
var _last_us := 0
var _minds_us := 0


func _init(owner_scene: TutorialScene) -> void:
	scene = owner_scene
	_last_us = Time.get_ticks_usec()
	_minds_us = FightTrace.mind_us


## Once every frame drawn.
func each_frame(dt: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last_us) / 1000.0
	_last_us = now
	_frames += 1
	_worst = maxf(_worst, ms)
	if ms > LONG_FRAME:
		print("PERF LONG %.0f ms at t=%.1f in %s" % [ms, Fighter.now(), scene.day.stage])
	_t += dt
	if _t < PRINT_EVERY:
		return
	var minds := (FightTrace.mind_us - _minds_us) / 1000.0 / maxf(1.0, _t * Engine.physics_ticks_per_second)
	print("PERF t=%.0f %s fps %.0f worst %.0f ms | idle %.2f physics %.2f minds %.2f ms | draws %d objects %d prims %dk | men %d" % [
		Fighter.now(), scene.day.stage, _frames / _t, _worst,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, minds,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0), scene.get_tree().get_nodes_in_group("fighters").size()])
	_t = 0.0
	_frames = 0
	_worst = 0.0
	_minds_us = FightTrace.mind_us
