extends Node3D
## The forged weapons and shields stood in a row under an overcast sky, for checking their look.
##   res://scenes/gear_check.tscn -- [--only=sword,axe] [--far=4.5] [--height=1.0] [--turn=20] [--shot=out.png]
##   --shields: the four shields instead, plain, with the Order's cross and with the Host's band


func _ready() -> void:
	_stage()
	var row := Node3D.new()
	add_child(row)
	if Args.has("--shields"):
		var n := 0
		for mark: String in ["", "cross", "fess"]:
			for shape: String in ["buckler", "round", "kite", "heater"]:
				var shield := ShieldModel.new(shape, [Color("6b4a2b"), Color("d8d2c4"), Color("2f4a7a")][n / 4], mark)
				shield.position = Vector3((n % 4 - 1.5) * 0.95, 1.9 - (n / 4) * 0.95 - (0.3 if shape == "kite" else 0.0) * 0.0, 0)
				shield.rotation_degrees.y = Args.number("--turn", 20.0) * (1.0 if n % 2 == 0 else -1.0)
				row.add_child(shield)
				n += 1
	else:
		var kinds: PackedStringArray = Args.list("--only") if Args.given("--only") else PackedStringArray(Sword.KINDS)
		for i in kinds.size():
			var weapon := Sword.new(kinds[i])
			weapon.position = Vector3((i - (kinds.size() - 1) * 0.5) * 0.36, 0.9, 0)
			weapon.rotation_degrees.y = Args.number("--turn", 20.0)
			row.add_child(weapon)
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.position = Vector3(0, Args.number("--height", 1.3), Args.number("--far", 5.2))
	cam.look_at(Vector3(0, Args.number("--look", 1.25), 0))
	cam.make_current()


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
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 40, 0)
	sun.light_energy = 0.9
	sun.light_angular_distance = 0.6
	sun.shadow_enabled = true
	add_child(sun)
	var wall := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	wall.mesh = plane
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.5, 0.47, 0.42)
	cloth.roughness = 1.0
	wall.material_override = cloth
	add_child(wall)
