extends Node3D
## The block-style cast side by side, for judging the look: each enemy type in its colours and
## armour, playing its idle (or --clip=), lit like the arena.
##   --clip=mx/idle   --at=0.0   --angle=0 (degrees, turns the camera round the lineup)

const TYPES := ["levy", "marauder", "thrall", "raider", "halberdier", "knight"]


func _ready() -> void:
	var clip := ""
	var at := 0.0
	var angle := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clip="):
			clip = a.substr(7)
		elif a.begins_with("--at="):
			at = float(a.substr(5))
		elif a.begins_with("--angle="):
			angle = float(a.substr(8))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.52, 0.57, 0.62)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	ground.mesh = pm
	ground.material_override = Sword.crunchy(Color(0.55, 0.5, 0.42))
	add_child(ground)
	for i in TYPES.size():
		var kind: String = TYPES[i]
		var t: Dictionary = Raider.TYPES[kind]
		var built := CharacterModel.build(t.outfit)
		var model: Node3D = built[0]
		var skel: Skeleton3D = built[1]
		var ap: AnimationPlayer = built[2]
		add_child(model)
		model.position = Vector3((i - (TYPES.size() - 1) * 0.5) * 1.1, 0, 0)
		model.scale = Vector3.ONE * float(t.get("scale", 1.0))
		Blocky.hide_skins(model)
		var look: Dictionary = (Blocky.LOOKS.get(kind, Blocky.LOOKS.levy) as Dictionary).duplicate()
		look["helmet"] = t.has("gear")
		Blocky.body(skel, look)
		if t.has("gear"):
			Armour.dress(skel, t.gear)
		var grip := BoneAttachment3D.new()
		grip.bone_name = "hand_r"
		skel.add_child(grip)
		var w := Sword.new(t.weapon)
		w.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, float(GripRig.spins().get(t.idle, 0.0)))
		grip.add_child(w)
		var c: String = clip if clip != "" else String(t.idle)
		if ap.has_animation(c):
			ap.play(c)
			ap.seek(at, true)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	var r := deg_to_rad(angle)
	cam.position = Vector3(sin(r) * 7.5, 1.4, cos(r) * 7.5)
	cam.look_at(Vector3(0, 0.95, 0), Vector3.UP)
	cam.make_current()
