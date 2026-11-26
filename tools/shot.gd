extends Node
## Automated capture for iteration without a person at the keyboard.
##
## Godot_console.exe --path <project> -- --shot=out.png [--wait=60] [--scene=res://...] [anything the scene reads]
## Waits the given number of frames (so fog, shadows and GI settle), saves the screen, quits.
## Several shots: --shot=a.png,b.png --every=30 saves one every N frames after the wait.
## --hover=x,y keeps the mouse there from halfway through the wait, so a tooltip opens.

var paths: PackedStringArray = []
var wait := 60
var every := 30
var _frame := 0
var _taken := 0
var hover := Vector2(-1, -1)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			paths = a.substr(7).split(",")
		elif a.begins_with("--wait="):
			wait = int(a.substr(7))
		elif a.begins_with("--every="):
			every = int(a.substr(8))
		elif a.begins_with("--hover="):
			var p := a.substr(8).split(",")
			hover = Vector2(float(p[0]), float(p[1]))
		elif a.begins_with("--scene="):
			get_tree().change_scene_to_file.call_deferred(a.substr(8))
	set_process(not paths.is_empty())


func _process(_delta: float) -> void:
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
