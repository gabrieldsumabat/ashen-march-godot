extends Node3D
## Look test: today's block raider beside a downloaded realistic model driven by the same clips.
## Nothing in the game uses this. The model is found under lab/raider_look/knight/ (or --model=).
##   --clip=mx/idle  --at=0.0  --still (hold the frame at --at)  --angle=0  --dist=4.2
##   --mood=lineup|dusk  --only=knight  --hide=<mesh names, comma-separated>

const PoseCopy := preload("res://lab/raider_look/pose_copy.gd")
const AutoRig := preload("res://lab/raider_look/auto_rig.gd")
const FingerCurl := preload("res://lab/raider_look/finger_curl.gd")
const KNIGHT_DIR := "res://lab/raider_look/knight/"

var copier: Node
var knight_skel: Skeleton3D
var holder: Node3D


func _ready() -> void:
	var clip := Args.text("--clip", "")
	var at := Args.number("--at", 0.0)
	var still := Args.has("--still")
	var angle := Args.number("--angle", 0.0)
	var dist := Args.number("--dist", 4.2)
	var mood := Args.text("--mood", "lineup")
	var only := Args.text("--only", "")
	_environment(mood)
	var t: Dictionary = Raider.TYPES["raider"]
	var c: String = clip if clip != "" else String(t.idle)
	var centre := Vector3.ZERO
	if only != "knight":
		_block_raider(t, c, at, still, Vector3(-0.7, 0, 0))
	var path := Args.text("--model", _find_model(KNIGHT_DIR))
	if path == "":
		push_error("no model under " + KNIGHT_DIR)
	else:
		var x := 0.0 if only == "knight" else 0.7
		_knight(path, t, c, at, still, Vector3(x, 0, 0))
		if only == "knight":
			centre = Vector3(x, 0, 0)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	var r := deg_to_rad(angle)
	cam.position = centre + Vector3(sin(r) * dist, 1.35, cos(r) * dist)
	cam.look_at(centre + Vector3(0, 0.95, 0), Vector3.UP)
	cam.make_current()


func _init() -> void:
	process_priority = 1001   # after the clip, the finger curl and the pose copy


## The sword sits in the closed fist, between the wrist and the knuckles, at our hand's angle.
func _process(_delta: float) -> void:
	if copier == null or holder == null:
		return
	var at := _bone_at(knight_skel, "hand_r")
	var knuckles := PoseCopy.find(knight_skel, "middle_01_r")
	if knuckles >= 0:
		at = at.lerp(_bone_at(knight_skel, "middle_01_r"), GRIP_ALONG)
	holder.global_transform = Transform3D(copier.world_turn_of_source("hand_r"), at)


const GRIP_ALONG := 0.6


func _bone_at(skel: Skeleton3D, bone: String) -> Vector3:
	return (skel.global_transform * skel.get_bone_global_pose(PoseCopy.find(skel, bone))).origin


func _block_raider(t: Dictionary, clip: String, at: float, still: bool, pos: Vector3) -> void:
	var built := CharacterModel.build(t.outfit)
	var model: Node3D = built[0]
	var skel: Skeleton3D = built[1]
	var ap: AnimationPlayer = built[2]
	add_child(model)
	model.position = pos
	Blocky.hide_skins(model)
	var look: Dictionary = (Blocky.LOOKS.get("raider", Blocky.LOOKS.levy) as Dictionary).duplicate()
	look["helmet"] = t.has("gear")
	Blocky.body(skel, look)
	var grip := BoneAttachment3D.new()
	grip.bone_name = "hand_r"
	skel.add_child(grip)
	grip.add_child(_sword(t))
	_play(ap, clip, at, still)


func _knight(path: String, t: Dictionary, clip: String, at: float, still: bool, pos: Vector3) -> void:
	var scene := load(path) as PackedScene
	if scene == null:
		push_error("can't load " + path)
		return
	var model: Node3D = scene.instantiate()
	add_child(model)
	model.position = pos
	if Args.given("--textures"):
		_dress(model, Args.text("--textures"), Args.text("--variant", "Battered"))
	var skels := model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		_stand(model, 1.8)
		if not Args.has("--rig"):
			print("LOOK no skeleton in ", path, ": shown as it stands")
			return
		var rests: Node3D = CharacterModel.build(t.outfit)[0]
		add_child(rests)
		var body := Node3D.new()
		add_child(body)
		body.position = Vector3(pos.x, 0, pos.z)
		var started := Time.get_ticks_msec()
		knight_skel = AutoRig.build(model, rests.get_node("Armature/Skeleton3D"), body)
		print("LOOK rigged in ", Time.get_ticks_msec() - started, " ms")
		rests.queue_free()
		model.queue_free()
		model = body
	else:
		knight_skel = skels[0]
	for n in Args.list("--hide"):
		for m in model.find_children(n, "Node3D", true, false):
			(m as Node3D).visible = false
	_face_forward(model, knight_skel)
	var built := CharacterModel.build(t.outfit)
	var rig: Node3D = built[0]
	var skel: Skeleton3D = built[1]
	var ap: AnimationPlayer = built[2]
	add_child(rig)
	rig.position = pos
	_play(ap, clip, at, still)
	var fist := FingerCurl.new()
	fist.skel = skel
	add_child(fist)
	copier = PoseCopy.new()
	add_child(copier)
	copier.setup(skel, knight_skel)
	holder = Node3D.new()
	add_child(holder)
	holder.add_child(_sword(t))
	_report(model, knight_skel)


## Turn the model about the vertical so its left shoulder points along +X (our rig's left), size
## it to our men (hips at our rig's height) and stand its feet on the ground.
func _face_forward(model: Node3D, skel: Skeleton3D) -> void:
	var l := PoseCopy.find(skel, "upperarm_l")
	var r := PoseCopy.find(skel, "upperarm_r")
	if l < 0 or r < 0:
		return
	var left := _rest_at(skel, l) - _rest_at(skel, r)
	left.y = 0.0
	model.rotate_y(-atan2(-left.z, left.x))
	var pelvis := PoseCopy.find(skel, "pelvis")
	if pelvis >= 0 and Args.text("--size", "ours") == "ours":
		var hips := _rest_at(skel, pelvis).y - _lowest(skel)
		model.scale *= OUR_HIPS / maxf(0.1, hips)
	model.position.y -= _lowest(skel) - 0.015


const OUR_HIPS := 0.934   # our rig's pelvis above the soles


## A model with no rig: sized to a man's height by its bounds, centred where it was put, feet down.
func _stand(model: Node3D, height: float) -> void:
	var box := _bounds(model)
	if box.size.y <= 0.0:
		return
	var at := model.position
	model.scale *= height / box.size.y
	box = _bounds(model)
	model.position += Vector3(at.x - box.get_center().x, -box.position.y, at.z - box.get_center().z)


static func _bounds(model: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _lowest(skel: Skeleton3D) -> float:
	var lowest := INF
	for b in ["ball_l", "ball_r", "foot_l", "foot_r"]:
		var i := PoseCopy.find(skel, b)
		if i >= 0:
			lowest = minf(lowest, _rest_at(skel, i).y)
	return lowest if lowest < INF else 0.0


func _rest_at(skel: Skeleton3D, bone: int) -> Vector3:
	return (skel.global_transform * skel.get_bone_global_rest(bone)).origin


## Materials from a texture folder named like T_Armour_<Variant>_<Cloth|Metal>_<Map>.*, for models
## whose own files point at textures that aren't there: each surface whose material name says
## cloth or metal gets that set.
func _dress(model: Node3D, dir: String, variant: String) -> void:
	var sets := {}
	for part in ["Cloth", "Metal"]:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _map(dir, variant, part, "BaseColor")
		m.normal_enabled = true
		m.normal_texture = _map(dir, variant, part, "Normal")
		m.roughness_texture = _map(dir, variant, part, "Roughness")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.metallic = 1.0
		m.metallic_texture = _map(dir, variant, part, "Metallic")
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.ao_enabled = true
		m.ao_texture = _map(dir, variant, part, "AO")
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		var opacity := _map(dir, variant, part, "Opacity") if Args.has("--opacity") else null
		if opacity:
			m.albedo_texture = _with_alpha(m.albedo_texture, opacity)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		sets[part.to_lower()] = m
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			var name := (mat.resource_name if mat else "").to_lower()
			for part in sets:
				if name.contains(part):
					mi.set_surface_override_material(s, sets[part])
	print("LOOK dressed in ", variant, " from ", dir)


func _map(dir: String, variant: String, part: String, kind: String) -> Texture2D:
	for ext in ["jpeg", "jpg", "png"]:
		var p := "%sT_Armour_%s_%s_%s.%s" % [dir, variant, part, kind, ext]
		if ResourceLoader.exists(p):
			return load(p)
	if variant != "Clean":
		return _map(dir, "Clean", part, kind) if kind == "Opacity" else null
	return null


func _with_alpha(colour: Texture2D, alpha: Texture2D) -> Texture2D:
	var c := colour.get_image()
	var a := alpha.get_image()
	c.decompress()
	a.decompress()
	c.convert(Image.FORMAT_RGBA8)
	a.resize(c.get_width(), c.get_height())
	for y in c.get_height():
		for x in c.get_width():
			var px := c.get_pixel(x, y)
			px.a = a.get_pixel(x, y).r
			c.set_pixel(x, y, px)
	return ImageTexture.create_from_image(c)


func _sword(t: Dictionary) -> Node3D:
	var w := Sword.new(t.weapon)
	w.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, float(GripRig.spins().get(t.idle, 0.0)))
	return w


func _play(ap: AnimationPlayer, clip: String, at: float, still: bool) -> void:
	if not ap.has_animation(clip):
		push_error("no clip " + clip)
		return
	ap.play(clip)
	ap.seek(at, true)
	if still:
		ap.pause()


func _report(model: Node3D, skel: Skeleton3D) -> void:
	var mapped := 0
	for i in skel.get_bone_count():
		if copier._map.has(i):
			mapped += 1
	print("LOOK bones=", skel.get_bone_count(), " mapped=", mapped, " height scale=", snappedf(copier._height, 0.001))
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var mats := []
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			mats.append(mat.resource_name if mat else "-")
		print("LOOK mesh ", mi.name, " tris~", mi.mesh.get_faces().size() / 3, " size=", mi.mesh.get_aabb().size.snapped(Vector3.ONE * 0.01), " mats=", mats)


func _find_model(dir: String) -> String:
	var d := DirAccess.open(dir)
	if d == null:
		return ""
	for f in d.get_files():
		if f.get_extension().to_lower() in ["glb", "gltf", "fbx"]:
			return dir + f
	for sub in d.get_directories():
		var found := _find_model(dir + sub + "/")
		if found != "":
			return found
	return ""


func _environment(mood: String) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var e := env.environment
	e.background_mode = Environment.BG_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.ssao_enabled = true   # the soft contact shadow between blocks that gives carved pieces their depth
	# metal needs something to reflect: a sky for light and reflections, behind a flat backdrop
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.45, 0.52, 0.62) if mood != "dusk" else Color(0.28, 0.31, 0.38)
	sky_mat.sky_horizon_color = Color(0.7, 0.72, 0.74) if mood != "dusk" else Color(0.5, 0.45, 0.42)
	sky_mat.ground_bottom_color = Color(0.3, 0.27, 0.22)
	sky_mat.ground_horizon_color = Color(0.55, 0.52, 0.48) if mood != "dusk" else Color(0.38, 0.35, 0.32)
	e.sky = Sky.new()
	e.sky.sky_material = sky_mat
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	if mood == "dusk":
		e.background_color = Color(0.32, 0.34, 0.38)
		e.ambient_light_color = Color(0.42, 0.44, 0.5)
		e.ambient_light_energy = 0.7
		e.fog_enabled = true
		e.fog_light_color = Color(0.36, 0.38, 0.42)
		e.fog_density = 0.035
		e.glow_enabled = true
		sun.rotation_degrees = Vector3(-18, 50, 0)
		sun.light_color = Color(1.0, 0.82, 0.62)
		sun.light_energy = 1.3
	elif mood == "studio":
		# a dark stage: a warm key from the front left and a cool rim from behind, so flat planes read
		e.background_color = Color(0.15, 0.15, 0.17)
		e.ambient_light_color = Color(0.32, 0.34, 0.4)
		e.ambient_light_energy = 0.55
		sun.rotation_degrees = Vector3(-32, 38, 0)
		sun.light_color = Color(1.0, 0.9, 0.78)
		sun.light_energy = 1.35
		var rim := DirectionalLight3D.new()
		rim.rotation_degrees = Vector3(-15, 200, 0)
		rim.light_color = Color(0.55, 0.75, 1.0)
		rim.light_energy = 1.6
		add_child(rim)
	else:
		e.background_color = Color(0.52, 0.57, 0.62)
		e.ambient_light_color = Color(0.55, 0.55, 0.6)
		sun.rotation_degrees = Vector3(-40, 35, 0)
	add_child(env)
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	ground.mesh = pm
	ground.material_override = Sword.crunchy(Color(0.55, 0.5, 0.42) if mood == "lineup" else (Color(0.33, 0.31, 0.26) if mood == "dusk" else Color(0.2, 0.2, 0.21)))
	add_child(ground)
