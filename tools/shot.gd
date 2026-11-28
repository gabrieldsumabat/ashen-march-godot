extends Node
## Automated capture for iteration without a person at the keyboard.
##
## Godot_console.exe --path <project> -- --shot=out.png [--wait=60] [--scene=res://...] [anything the scene reads]
## Waits the given number of frames (so fog, shadows and GI settle), saves the screen, quits.
## Several shots: --shot=a.png,b.png --every=30 saves one every N frames after the wait.
## --hover=x,y keeps the mouse there from halfway through the wait, so a tooltip opens.
## --after=S starts counting the wait only S seconds after the game starts (co-op: two copies
## that reach the raid at their own pace).

var paths: PackedStringArray = []
var wait := 60
var every := 30
var _frame := 0
var _taken := 0
var hover := Vector2(-1, -1)
var after_ms := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # a paused game (the Esc menu) is captured too
	paths = Args.list("--shot")
	wait = Args.whole("--wait", wait)
	every = Args.whole("--every", every)
	hover = Args.vec2("--hover", hover)
	after_ms = int(Args.number("--after", 0.0) * 1000.0)
	if Args.given("--scene"):
		get_tree().change_scene_to_file.call_deferred(Args.text("--scene"))
	set_process(not paths.is_empty())


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() < after_ms:
		return
	_frame += 1
	if hover.x >= 0.0 and _frame > wait / 2 and _frame < wait:
		var m := InputEventMouseMotion.new()
		m.position = hover + Vector2(_frame % 2, 0)
		m.global_position = m.position
		Input.parse_input_event(m)
	if _frame < wait or (_frame - wait) % every != 0:
		return
	var img := get_viewport().get_texture().get_image()
	var path := paths[_taken]
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)
	print("SHOT ", path, "  fps=", Engine.get_frames_per_second(), "  draw calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "  primitives=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	_taken += 1
	if _taken >= paths.size():
		get_tree().quit()
