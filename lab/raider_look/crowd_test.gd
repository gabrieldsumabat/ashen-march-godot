extends Node3D
## Frame-time test for a look: a crowd of walking raiders and knights at dusk, with or without the
## ink pass, vsync off; prints the average frame time and quits.
##   --look=block|dark  --men=24  --ink  --frames=300

const RefStyle := preload("res://lab/raider_look/refstyle_body.gd")
const Sheet := preload("res://lab/raider_look/style_sheet.gd")

var frames := 300
var _count := -60
var _start := 0
var _gpu := 0.0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	frames = Args.whole("--frames", frames)
	var helper: Node3D = Sheet.new()
	helper._environment(Args.text("--mood", "dusk"))
	for c in helper.get_children():
		c.reparent(self, false)
	helper.free()
	var look := Args.text("--look", "dark")
	var men := Args.whole("--men", 24)
	var t: Dictionary = Raider.TYPES["raider"]
	for i in men:
		var outfit := "raider" if i % 2 == 0 else "knight"
		var built := CharacterModel.build(t.outfit)
		var model: Node3D = built[0]
		var skel: Skeleton3D = built[1]
		var ap: AnimationPlayer = built[2]
		add_child(model)
		model.position = Vector3((i % 6 - 2.5) * 1.3, 0, -float(i / 6) * 1.6)
		if look == "block":
			Blocky.hide_skins(model)
			var lk: Dictionary = (Blocky.LOOKS.get(outfit, Blocky.LOOKS.levy) as Dictionary).duplicate()
			lk["helmet"] = outfit == "knight"
			Blocky.body(skel, lk)
			if outfit == "knight":
				Armour.dress(skel, Raider.TYPES["knight"].gear)
		else:
			RefStyle.dress(skel, "plate", outfit, Sheet.DARK[outfit])
		var grip := BoneAttachment3D.new()
		grip.bone_name = "hand_r"
		skel.add_child(grip)
		var w := Sword.new(t.weapon)
		w.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, float(GripRig.spins().get(t.idle, 0.0)))
		grip.add_child(w)
		var anim := ap.get_animation("mx/walk_f")
		anim.loop_mode = Animation.LOOP_LINEAR
		ap.play("mx/walk_f")
		ap.seek(float(i) * 0.13, true)
	if Args.has("--ink"):
		var quad := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(2, 2)
		quad.mesh = qm
		quad.extra_cull_margin = 16384.0
		var sh := Shader.new()
		sh.code = Sheet.INK
		var mat := ShaderMaterial.new()
		mat.shader = sh
		quad.material_override = mat
		add_child(quad)
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.position = Vector3(0, 3.2, 7.5)
	cam.look_at(Vector3(0, 0.8, -2.5), Vector3.UP)
	cam.make_current()


func _process(_delta: float) -> void:
	_count += 1
	if _count == 0:
		_start = Time.get_ticks_usec()
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	elif _count > 0:
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if _count == frames:
		var ms := (Time.get_ticks_usec() - _start) / 1000.0 / frames
		print("CROWD look=%s ink=%s men=%d  frame=%.2f ms (%.0f fps)  gpu=%.2f ms  draw calls=%d  primitives=%d" % [
			Args.text("--look", "dark"), Args.has("--ink"), Args.whole("--men", 24), ms, 1000.0 / ms, _gpu / frames,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		get_tree().quit()
