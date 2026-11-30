extends Node3D
## The forged body on the game's skeleton, frozen at points in clips, for checking joints.
##   res://scenes/body_check.tscn -- --clips=A_TPose,mx/walk_f --at=0.3 [--turn=deg] [--zoom=1.5] [--height=1.0]
##   --weapon=sword|axe|halberd: held in the right hand
##   --pieces=a,b: also worn (files in assets/people)   --hide=torso,hips: body regions hidden (BodyRegions)

var clips: PackedStringArray = ["A_TPose"]


func _ready() -> void:
	if Args.given("--clips"):
		clips = Args.list("--clips")
	var at := Args.number("--at", 0.3)
	var turn := Args.number("--turn", 0.0)
	var zoom := Args.number("--zoom", 1.0)
	var height := Args.number("--height", 0.95)
	_stage()
	for i in clips.size():
		var built := CharacterModel.build()
		var root: Node3D = built[0]
		var ap: AnimationPlayer = built[2]
		add_child(root)
		root.position.x = (i - (clips.size() - 1) * 0.5) * 1.1
		root.rotation_degrees.y = turn
		var body := WornMesh.on(built[1], "body")
		WornMesh.hide_regions(body, Args.list("--hide"))
		for piece in Args.list("--pieces"):
			WornMesh.on(built[1], piece)
		if Args.given("--weapon"):
			_arm(built[1], Args.text("--weapon"))
		if ap.has_animation(clips[i]):
			ap.play(clips[i])
			ap.seek(at * ap.get_animation(clips[i]).length, true)
			ap.pause()
		else:
			print("no clip ", clips[i])
	var cam := Camera3D.new()
	cam.fov = 40.0 / zoom
	add_child(cam)
	cam.position = Vector3(0, height + 0.25, 3.2 + clips.size() * 1.25)
	cam.look_at(Vector3(0, height, 0))
	cam.make_current()


## A weapon in the right hand, held as the game holds it (GripRig curls the fingers round it).
func _arm(skel: Skeleton3D, kind: String) -> void:
	var grip := BoneAttachment3D.new()
	grip.bone_name = "hand_r"
	skel.add_child(grip)
	var weapon := Sword.new(kind)
	weapon.position = Vector3(0.0, 0.08, 0.02)
	weapon.rotation_degrees = Vector3(0, 0, -90)
	grip.add_child(weapon)
	var rig := GripRig.new()
	rig.weapon = weapon
	rig.off_hand_at = {"halberd": 0.55, "greatsword": -0.14}.get(weapon.kind, 0.0)
	skel.add_child(rig)

func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.37, 0.39)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.64, 0.7)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(14, 14)
	floor_mesh.mesh = plane
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.3, 0.3, 0.31)
	floor_mesh.material_override = grey
	add_child(floor_mesh)
