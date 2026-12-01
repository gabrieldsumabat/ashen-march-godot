extends Node3D
## A forged piece of the world on a bare stage under an overcast sky, with a man beside it for
## scale, for checking its look.
##   res://scenes/world_check.tscn -- --piece=cottage [--turn=35] [--far=13] [--height=2.2] [--look=1.6] [--shot=out.png]
##   --turns=35,215: one picture's worth of the piece seen from each side, side by side
##   --row=chest,sack,rack [--gap=2.5]: several small pieces in a row, with one man for scale


func _ready() -> void:
	var piece := Args.text("--piece", "cottage")
	var turns: PackedStringArray = Args.list("--turns") if Args.given("--turns") else PackedStringArray([str(Args.number("--turn", 35.0))])
	_stage()
	if Args.given("--row"):
		_row(Args.list("--row"), Args.number("--gap", 2.5), float(turns[0]))
		return
	for i in turns.size():
		var at := Vector3((i - (turns.size() - 1) * 0.5) * 16.0, 0, 0)
		var made := ForgedPiece.make(piece)
		made.position = at
		made.rotation_degrees.y = float(turns[i])
		add_child(made)
		_man(at + Basis(Vector3.UP, deg_to_rad(float(turns[i]))) * Vector3(0.6, 0, 3.6), float(turns[i]))
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.position = Vector3(0, Args.number("--height", 2.2), Args.number("--far", 13.0) + (turns.size() - 1) * 9.0)
	cam.look_at(Vector3(0, Args.number("--look", 1.7), 0))
	cam.make_current()


## Several pieces side by side, a man at the row's left end, and the camera drawn back to take them all in.
func _row(pieces: PackedStringArray, gap: float, turn: float) -> void:
	for i in pieces.size():
		var made := ForgedPiece.make(pieces[i])
		made.position = Vector3((i - (pieces.size() - 1) * 0.5) * gap, 0, 0)
		made.rotation_degrees.y = turn
		add_child(made)
	_man(Vector3(-(pieces.size() + 1) * 0.5 * gap, 0, 0), 0.0)
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.position = Vector3(0, Args.number("--height", 2.2), Args.number("--far", 4.0 + pieces.size() * gap * 0.85))
	cam.look_at(Vector3(0, Args.number("--look", 0.8), 0))
	cam.make_current()


## A dressed man standing by the door, for scale.
func _man(at: Vector3, turn: float) -> void:
	var built := CharacterModel.build("Male_Peasant")
	var root: Node3D = built[0]
	var skel: Skeleton3D = built[1]
	for part in skel.get_children():
		if part is MeshInstance3D:
			part.visible = false
	var look: Dictionary = WornLook.of({"head": "kettle_helm", "body": "gambeson"}, "")
	var body := WornMesh.on(skel, "body")
	WornMesh.hide_regions(body, look.hidden)
	for worn: String in (look.pieces as Dictionary).values():
		WornMesh.on(skel, worn)
	root.position = at
	root.rotation_degrees.y = turn + 20.0
	add_child(root)
	(built[2] as AnimationPlayer).play("fm/ease_stand")


func _stage() -> void:
	var sky_look := ProceduralSkyMaterial.new()
	sky_look.sky_top_color = Color(0.5, 0.54, 0.6)
	sky_look.sky_horizon_color = Color(0.72, 0.72, 0.7)
	sky_look.ground_bottom_color = Color(0.2, 0.18, 0.16)
	sky_look.ground_horizon_color = Color(0.6, 0.58, 0.55)
	var sky := Sky.new()
	sky.sky_material = sky_look
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 40, 0)
	sun.light_energy = 0.9
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.light_angular_distance = 0.6   # wider, and the shadow on a face under a brim breaks into dots
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(90, 90)
	ground.mesh = plane
	var earth := StandardMaterial3D.new()
	earth.albedo_texture = load("res://assets/polyhaven/tex/leafy_grass_diff.jpg")
	earth.albedo_color = Color(0.75, 0.75, 0.7)
	earth.uv1_scale = Vector3(30, 30, 30)
	earth.roughness = 1.0
	ground.material_override = earth
	add_child(ground)
