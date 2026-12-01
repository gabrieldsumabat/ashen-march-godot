extends Node3D
## The forged body on the game's skeleton, frozen at points in clips, for checking joints.
##   res://scenes/body_check.tscn -- --clips=A_TPose,mx/walk_f --at=0.3 [--turn=deg] [--zoom=1.5] [--height=1.0]
##   --strip=fm/sword_cut_high: one clip as a strip, a figure at each key (or --frames=N evenly)
##   --play [--speed=0.5]: the clips run, looping, instead of standing frozen
##   --weapon=sword|axe|halberd: held in the right hand
##   --outfits=a+b+c,d+e: each figure's own pieces, worn as --show wears them
##   --show=a,b: pieces worn as the game wears them (skin and hair hidden by WornDb)   --turns=0,30,160: each figure's own turn
##   --captive=osric: that trader bound and kneeling, as a raid shows them, and no one else
##   --body=body_osric: whose body (default the fighting man's)   --hair=hair_osric (or --hair= for none)
##   --shapes=mouth_open:1,smile:0.5: a face made (a trader's body has the shapes)
##   --pieces=a,b: also worn (files in assets/people)   --hide=torso,hips: body regions hidden (BodyRegions)

var clips: PackedStringArray = ["A_TPose"]


func _ready() -> void:
	if Args.given("--clips"):
		clips = Args.list("--clips")
	var at := Args.number("--at", 0.3)
	var times: Array[float] = []
	if Args.given("--strip"):
		clips = []
		var strip := Args.text("--strip")
		var frames := Args.whole("--frames", 0)
		if frames == 0 and strip.begins_with("fm/"):   # a forged move: one figure at each of its keys
			for key in MoveBook.full_keys(strip.trim_prefix("fm/")):
				times.append(float(key.t) / MoveBook.length(strip.trim_prefix("fm/")))
		else:
			for f in maxi(frames, 2):
				times.append(f / float(maxi(frames, 2) - 1))
		for t in times:
			clips.append(strip)
	var turn := Args.number("--turn", 0.0)
	var zoom := Args.number("--zoom", 1.0)
	var height := Args.number("--height", 0.95)
	_stage()
	if Args.given("--captive"):   # a trader held bound, as a raid shows them: --captive=osric [--turn=150]
		var held := CaptiveProp.new()
		add_child(held)
		held.build({"key": Args.text("--captive"), "name": Args.text("--captive").capitalize()}, false)
		held.rotation_degrees.y = turn
		clips = []
	for i in clips.size():
		var built := CharacterModel.build()
		var root: Node3D = built[0]
		var ap: AnimationPlayer = built[2]
		add_child(root)
		root.position.x = (i - (clips.size() - 1) * 0.5) * 1.1
		var turns := Args.list("--turns")
		root.rotation_degrees.y = float(turns[i]) if turns.size() > i else turn
		var body := WornMesh.on(built[1], Args.text("--body", "body"))
		var hidden: Array = Array(Args.list("--hide"))
		var hair := Args.given("--show")
		var outfits := Args.list("--outfits")
		var shown: PackedStringArray = outfits[i].split("+") if outfits.size() > i else Args.list("--show")
		hair = hair or not shown.is_empty()
		for piece in shown:   # worn as the game wears it: its skin hidden, hair under a hood gone (WornDb)
			WornMesh.on(built[1], piece)
			hidden.append_array(WornDb.PIECES[piece].hides)
			hair = hair and bool(WornDb.PIECES[piece].get("hair", true))
		if hair and Args.text("--hair", "hair_short") != "":
			WornMesh.on(built[1], Args.text("--hair", "hair_short"))
		WornMesh.hide_regions(body, hidden)
		for piece in Args.list("--pieces"):
			WornMesh.on(built[1], piece)
		for shape in Args.list("--shapes"):   # a face made: "mouth_open:1,smile:0.5" on every mesh that has the shape
			for mesh: MeshInstance3D in built[1].find_children("*", "MeshInstance3D", true, false):
				var index := mesh.find_blend_shape_by_name(shape.get_slice(":", 0))
				if index >= 0:
					mesh.set_blend_shape_value(index, float(shape.get_slice(":", 1)))
		if Args.given("--weapon"):
			_arm(built[1], Args.text("--weapon"), clips[i].begins_with("fm/"))
		if ap.has_animation(clips[i]):
			ap.play(clips[i])
			ap.seek((times[i] if not times.is_empty() else at) * ap.get_animation(clips[i]).length, true)
			if Args.has("--play"):
				ap.get_animation(clips[i]).loop_mode = Animation.LOOP_LINEAR
				ap.speed_scale = Args.number("--speed", 1.0)
			else:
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
func _arm(skel: Skeleton3D, kind: String, forged: bool) -> void:
	var grip := BoneAttachment3D.new()
	grip.bone_name = "hand_r"
	skel.add_child(grip)
	var weapon := Sword.new(kind)
	weapon.position = Vector3(0.0, 0.08, 0.02)
	weapon.rotation_degrees = Vector3(0, 0, -90)
	if forged:   # the moves made from scratch seat the weapon their own way (PoseRig)
		weapon.transform = Transform3D(PoseRig.SEAT, PoseRig.SEAT_AT)
	grip.add_child(weapon)
	var rig := GripRig.new()
	rig.weapon = weapon
	rig.off_hand_at = 0.0 if forged else {"halberd": 0.55, "greatsword": -0.14}.get(weapon.kind, 0.0)   # a forged move puts the left hand on the weapon itself
	skel.add_child(rig)

func _stage() -> void:
	# an overcast day: soft light from the whole sky, which steel reflects, and shadow where things meet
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
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 2.5
	env.ssil_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 32, 0)
	sun.light_energy = 0.85
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.light_angular_distance = 0.6   # a little softness: wider, and the shadow on a face under a brim breaks into dots
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(14, 14)
	floor_mesh.mesh = plane
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.24, 0.21, 0.18)
	grey.roughness = 1.0
	floor_mesh.material_override = grey
	add_child(floor_mesh)
