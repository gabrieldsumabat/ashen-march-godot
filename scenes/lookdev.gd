extends Node3D
## Look-development scene for the art direction: Valheim-like low-poly world under heavy light.
## Everything is generated here so it can be tuned from code and captured with tools/shot.gd.
##   -- --time=dusk|day|night

const SIZE := 160.0        # metres across
const CELLS := 80          # terrain grid (2 m cells: chunky, faceted)
const CLEARING := Vector3(0, 0, -6)

var time_of_day := "dusk"
var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--time="):
			time_of_day = a.substr(7)
	rng.seed = 7
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	detail.frequency = 0.08
	_environment()
	_terrain()
	_forest()
	_grass()
	_rocks()
	_person("Male_Peasant", "Superhero_Male_FullBody", "Idle_FoldArms", CLEARING + Vector3(1.7, 0, -0.6), 230.0)
	_person("Male_Ranger", "Superhero_Male_FullBody", "Idle_Shield", CLEARING + Vector3(-1.5, 0, -1.2), 150.0)
	_campfire(CLEARING)
	_camera()


# ------------------------------------------------------------------ helpers

func height(x: float, z: float) -> float:
	var h := noise.get_noise_2d(x, z) * 9.0
	# ridges rise toward the back so there is a skyline
	h += clamp((-z - 20.0) * 0.12, 0.0, 14.0) * (0.6 + 0.4 * noise.get_noise_2d(x * 0.5, 300.0))
	# a flat clearing for the camp
	var d := Vector2(x - CLEARING.x, z - CLEARING.z).length()
	var flat := smoothstep(6.0, 16.0, d)
	return lerp(noise.get_noise_2d(CLEARING.x, CLEARING.z) * 9.0, h, flat)


func ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)


func crunchy_texture(size: int, lo: float, hi: float, freq: float) -> ImageTexture:
	## A small noisy greyscale tile, shown with nearest filtering: the "crunchy" Valheim surface.
	var n := FastNoiseLite.new()
	n.seed = rng.randi()
	n.frequency = freq
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var v: float = lerp(lo, hi, n.get_noise_2d(x, y) * 0.5 + 0.5)
			v += rng.randf_range(-0.04, 0.04)
			img.set_pixel(x, y, Color(v, v, v))
	return ImageTexture.create_from_image(img)


func flat_material(col: Color, tex: Texture2D = null, triplanar_scale := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.95
	if tex:
		m.albedo_texture = tex
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * triplanar_scale
	return m


# ------------------------------------------------------------------ light and air

func _environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	sun.light_volumetric_fog_energy = 1.6

	match time_of_day:
		"day":
			sm.sky_top_color = Color(0.32, 0.46, 0.62)
			sm.sky_horizon_color = Color(0.68, 0.72, 0.72)
			sm.ground_horizon_color = Color(0.5, 0.52, 0.5)
			sun.rotation_degrees = Vector3(-42, 150, 0)
			sun.light_color = Color(1.0, 0.93, 0.82)
			sun.light_energy = 1.4
			env.volumetric_fog_density = 0.012
			env.volumetric_fog_albedo = Color(0.8, 0.84, 0.86)
		"night":
			sm.sky_top_color = Color(0.015, 0.02, 0.04)
			sm.sky_horizon_color = Color(0.05, 0.06, 0.09)
			sm.ground_horizon_color = Color(0.03, 0.03, 0.04)
			sun.rotation_degrees = Vector3(-35, 40, 0)
			sun.light_color = Color(0.55, 0.65, 0.95)
			sun.light_energy = 0.12
			env.volumetric_fog_density = 0.03
			env.volumetric_fog_albedo = Color(0.5, 0.55, 0.7)
		_:  # dusk
			sm.sky_top_color = Color(0.2, 0.25, 0.38)
			sm.sky_horizon_color = Color(0.95, 0.6, 0.38)
			sm.ground_horizon_color = Color(0.35, 0.28, 0.24)
			sun.rotation_degrees = Vector3(-11, 95, 0)  # low and from the side: long shadows, lit faces
			sun.light_color = Color(1.0, 0.66, 0.4)
			sun.light_energy = 1.8
			env.volumetric_fog_density = 0.022
			env.volumetric_fog_albedo = Color(0.95, 0.78, 0.62)
	sm.ground_bottom_color = sm.ground_horizon_color * 0.5
	sm.sun_angle_max = 25.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6 if time_of_day != "night" else 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0 if time_of_day != "night" else 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.ssao_enabled = true
	env.ssao_intensity = 2.0
	env.sdfgi_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_anisotropy = 0.7
	env.volumetric_fog_length = 140.0
	env.fog_enabled = true
	env.fog_light_color = sm.sky_horizon_color
	env.fog_density = 0.006
	env.fog_aerial_perspective = 0.6
	env.fog_sky_affect = 0.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.85
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(sun)


# ------------------------------------------------------------------ world

func _terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)  # flat-shaded facets
	var step := SIZE / CELLS
	var half := SIZE * 0.5
	var grass := Color(0.36, 0.42, 0.22)
	var dry := Color(0.5, 0.46, 0.28)
	var dirt := Color(0.38, 0.3, 0.22)
	var rock := Color(0.42, 0.41, 0.4)
	for iz in CELLS:
		for ix in CELLS:
			var x0 := -half + ix * step
			var z0 := -half + iz * step
			var q := [ground(x0, z0), ground(x0 + step, z0), ground(x0 + step, z0 + step), ground(x0, z0 + step)]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = q[tri[0]]
				var b: Vector3 = q[tri[1]]
				var c: Vector3 = q[tri[2]]
				var n := (c - a).cross(b - a).normalized()
				if n.y < 0.0:
					n = -n
				var mid := (a + b + c) / 3.0
				var col := grass.lerp(dry, clamp(detail.get_noise_2d(mid.x, mid.z) + 0.3, 0.0, 1.0))
				if Vector2(mid.x - CLEARING.x, mid.z - CLEARING.z).length() < 7.0:
					col = col.lerp(dirt, 0.7)
				col = col.lerp(rock, smoothstep(0.82, 0.62, n.y))
				col = col.darkened(rng.randf_range(0.0, 0.08))  # per-facet variation
				for v in [a, b, c]:
					st.set_color(col)
					st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var mat := flat_material(Color.WHITE, crunchy_texture(32, 0.72, 1.0, 0.18), 0.35)
	mat.vertex_color_use_as_albedo = true
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	add_child(body)


func _pine_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.22
	trunk.height = 3.0
	trunk.radial_segments = 6
	trunk.rings = 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(trunk, 0, Transform3D(Basis(), Vector3(0, 1.5, 0)))
	st.commit(mesh)
	mesh.surface_set_material(0, flat_material(Color(0.3, 0.22, 0.16), crunchy_texture(16, 0.7, 1.0, 0.5), 2.0))
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 2.1 - i * 0.42
		cone.height = 2.6 - i * 0.3
		cone.radial_segments = 7
		cone.rings = 1
		st.append_from(cone, 0, Transform3D(Basis(Vector3.UP, i * 0.7), Vector3(0, 2.2 + i * 1.35, 0)))
	st.commit(mesh)
	mesh.surface_set_material(1, flat_material(Color(0.16, 0.24, 0.15), crunchy_texture(16, 0.6, 1.0, 0.6), 1.5))
	return mesh


func _forest() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _pine_mesh()
	var spots: Array[Transform3D] = []
	for i in 2600:
		var x := rng.randf_range(-SIZE * 0.48, SIZE * 0.48)
		var z := rng.randf_range(-SIZE * 0.48, SIZE * 0.48)
		var d := Vector2(x - CLEARING.x, z - CLEARING.z).length()
		if d < 13.0 or (z > 0.0 and abs(x) < 10.0):
			continue  # keep the camp and the view open
		if detail.get_noise_2d(x * 0.3, z * 0.3) < -0.15 and d < 50.0:
			continue  # glades
		var s := rng.randf_range(0.8, 1.6)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.25), s))
		spots.append(Transform3D(b, ground(x, z) - Vector3(0, 0.2, 0)))
	mm.instance_count = spots.size()
	var trunks := StaticBody3D.new()
	add_child(trunks)
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		# solid trunks (wide enough that the low boughs don't swallow the camera)
		if spots[i].origin.distance_to(CLEARING) < 60.0:
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.8 * spots[i].basis.get_scale().x
			cyl.height = 4.0
			cs.shape = cyl
			cs.position = spots[i].origin + Vector3(0, 2.0, 0)
			trunks.add_child(cs)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func _grass() -> void:
	var blade := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.09, 0, 0), Vector3(0.09, 0, 0), Vector3(0.02, 0.55, 0.05)])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	blade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 base_col = vec3(0.16, 0.22, 0.09);
uniform vec3 tip_col = vec3(0.52, 0.55, 0.26);
varying float t;
void vertex() {
	t = clamp(VERTEX.y / 0.55, 0.0, 1.0);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.6 + wp.x * 0.35 + wp.z * 0.27) + 0.4 * sin(TIME * 3.1 + wp.z * 0.9);
	VERTEX.x += sway * 0.07 * t * t;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = mix(base_col, tip_col, t);
	ROUGHNESS = 1.0;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	blade.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade
	var spots: Array[Transform3D] = []
	for i in 220000:
		var x := rng.randf_range(-40.0, 40.0)
		var z := rng.randf_range(-45.0, 20.0)
		var dc := Vector2(x - CLEARING.x, z - CLEARING.z).length()
		if dc < 5.0 or (dc < 7.5 and rng.randf() < 0.7):
			continue
		var s := rng.randf_range(0.5, 1.1)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), ground(x, z)))
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _rocks() -> void:
	var mat := flat_material(Color(0.5, 0.49, 0.47), crunchy_texture(32, 0.55, 1.0, 0.25), 0.8)
	for i in 70:
		var x := rng.randf_range(-60.0, 60.0)
		var z := rng.randf_range(-70.0, 20.0)
		if Vector2(x - CLEARING.x, z - CLEARING.z).length() < 6.0:
			continue
		var m := SphereMesh.new()
		m.radial_segments = 7
		m.rings = 4
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		var s := rng.randf_range(0.4, 2.2)
		mi.scale = Vector3(s * rng.randf_range(0.8, 1.6), s * rng.randf_range(0.5, 0.9), s * rng.randf_range(0.8, 1.4))
		mi.rotation = Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)
		mi.position = ground(x, z) + Vector3(0, s * 0.15, 0)
		add_child(mi)


# ------------------------------------------------------------------ stand-ins for people and props

const Q := "res://assets/quaternius/"
const OUTFITS := Q + "outfits_fantasy/Exports/glTF (Godot-Unreal)/Outfits/"
const BODIES := Q + "base_characters/Base Characters/Godot - UE/"
const ANIMS := Q + "animation_library_2/Unreal-Godot/UAL2_Standard.glb"
var _anim_lib: AnimationLibrary


func _person(outfit: String, body: String, anim: String, at: Vector3, yaw_deg: float) -> Node3D:
	## A Quaternius outfit over a base body, all on the shared skeleton, playing a library animation.
	var root: Node3D = load(OUTFITS + outfit + ".gltf").instantiate()
	root.position = ground(at.x, at.z)
	root.rotation_degrees.y = yaw_deg
	add_child(root)
	var skel: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	# take the head (and the rest of the body) from the base character, bound to the outfit's skeleton
	var base: Node = load(BODIES + body + ".gltf").instantiate()
	for mi in base.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh and m.skin and m.mesh.get_surface_count() == 1 and m.name.begins_with("SuperHero"):
			m.mesh = _head_only(m.mesh, m.skin)  # the outfit supplies everything below the neck
		m.owner = null
		m.get_parent().remove_child(m)
		skel.add_child(m)
		m.transform = Transform3D()
		m.skeleton = NodePath("..")
	base.free()
	# animation: borrow the library's clips; the track paths match because the skeletons do
	if _anim_lib == null:
		var lib_scene: Node = load(ANIMS).instantiate()
		var src: AnimationPlayer = lib_scene.find_children("*", "AnimationPlayer", true, false)[0]
		_anim_lib = src.get_animation_library(src.get_animation_library_list()[0])
		_anim_lib_root_path = src.get_node(src.root_node).get_path_to(lib_scene.find_children("*", "Skeleton3D", true, false)[0])
		lib_scene.free()
	# the library's tracks address "Armature/Skeleton3D:<bone>"
	skel.name = "Skeleton3D"
	var holder := skel.get_parent()
	holder.name = "Armature"
	var ap := AnimationPlayer.new()
	root.add_child(ap)
	ap.root_node = ap.get_path_to(holder.get_parent())
	ap.add_animation_library("", _anim_lib)
	if ap.has_animation(anim):
		ap.get_animation(anim).loop_mode = Animation.LOOP_LINEAR
		ap.play(anim)
		ap.seek(rng.randf() * 2.0, true)
	else:
		print("missing animation ", anim)
	return root


var _anim_lib_root_path := NodePath()
var _head_cache := {}


func _head_only(mesh: Mesh, skin: Skin) -> ArrayMesh:
	## Keep only triangles whose vertices are mostly bound to the head or neck.
	if _head_cache.has(mesh):
		return _head_cache[mesh]
	var keep_bones := {}
	for i in skin.get_bind_count():
		var bn := String(skin.get_bind_name(i))
		if bn == "Head" or bn == "neck_01":
			keep_bones[i] = true
	var arr := mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var per := bones.size() / (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var head_vert := PackedByteArray()
	head_vert.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	for v in head_vert.size():
		var w := 0.0
		for k in per:
			if keep_bones.has(bones[v * per + k]):
				w += weights[v * per + k]
		head_vert[v] = 1 if w > 0.5 else 0
	var new_idx := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if head_vert[idx[t]] and head_vert[idx[t + 1]] and head_vert[idx[t + 2]]:
			new_idx.append_array([idx[t], idx[t + 1], idx[t + 2]])
	arr[Mesh.ARRAY_INDEX] = new_idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(0, mesh.surface_get_material(0))
	_head_cache[mesh] = out
	return out


func _villager(at: Vector3, yaw_deg: float) -> void:
	## Placeholder until real characters are in: a hooded figure for scale and palette.
	var root := Node3D.new()
	root.position = ground(at.x, at.z)
	root.rotation_degrees.y = yaw_deg
	add_child(root)
	var cloth := flat_material(Color(0.34, 0.27, 0.2), crunchy_texture(16, 0.65, 1.0, 0.7), 3.0)
	var cloak := flat_material(Color(0.24, 0.26, 0.22), crunchy_texture(16, 0.6, 1.0, 0.7), 3.0)
	var skin := flat_material(Color(0.62, 0.47, 0.38))
	var leather := flat_material(Color(0.2, 0.15, 0.11))
	# [mesh, material, position, rotation degrees]
	var parts := [
		[_box(0.13, 0.8, 0.15), cloth, Vector3(-0.11, 0.4, 0), Vector3.ZERO],      # legs
		[_box(0.13, 0.8, 0.15), cloth, Vector3(0.11, 0.4, 0), Vector3.ZERO],
		[_box(0.15, 0.12, 0.26), leather, Vector3(-0.11, 0.06, 0.04), Vector3.ZERO], # boots
		[_box(0.15, 0.12, 0.26), leather, Vector3(0.11, 0.06, 0.04), Vector3.ZERO],
		[_cyl(0.2, 0.3, 0.7, 7), cloth, Vector3(0, 1.05, 0), Vector3.ZERO],        # tunic
		[_box(0.46, 0.06, 0.28), leather, Vector3(0, 0.82, 0), Vector3.ZERO],      # belt
		[_cyl(0.24, 0.34, 0.62, 7), cloak, Vector3(0, 1.12, -0.04), Vector3.ZERO], # cloak
		[_box(0.1, 0.55, 0.11), cloth, Vector3(-0.3, 1.1, 0.05), Vector3(0, 0, -8)], # arms
		[_box(0.1, 0.55, 0.11), cloth, Vector3(0.3, 1.1, 0.05), Vector3(0, 0, 8)],
		[_sphere(0.13), skin, Vector3(0, 1.58, 0.02), Vector3.ZERO],               # head
		[_cyl(0.05, 0.2, 0.34, 6), cloak, Vector3(0, 1.64, -0.02), Vector3(-10, 0, 0)], # hood
		[_box(0.04, 1.6, 0.04), leather, Vector3(0.42, 0.85, 0.12), Vector3(6, 0, 0)],   # staff
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.material_override = p[1]
		mi.position = p[2]
		mi.rotation_degrees = p[3]
		root.add_child(mi)


func _campfire(at: Vector3) -> void:
	var base := ground(at.x, at.z)
	var wood := flat_material(Color(0.26, 0.18, 0.12), crunchy_texture(16, 0.6, 1.0, 0.6), 2.0)
	for i in 5:
		var stick := MeshInstance3D.new()
		stick.mesh = _cyl(0.07, 0.08, 0.9, 5)
		stick.material_override = wood
		stick.position = base + Vector3(0, 0.12, 0)
		stick.rotation = Vector3(deg_to_rad(70), i * TAU / 5.0, 0)
		add_child(stick)
	var stones := flat_material(Color(0.4, 0.39, 0.37))
	for i in 9:
		var s := MeshInstance3D.new()
		s.mesh = _sphere(0.16)
		s.material_override = stones
		var a := i * TAU / 9.0
		s.position = base + Vector3(cos(a) * 0.7, 0.05, sin(a) * 0.7)
		s.scale = Vector3(1.2, 0.7, 1.0)
		add_child(s)
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color(1.0, 0.45, 0.1)
	ember.emission_enabled = true
	ember.emission = Color(1.0, 0.42, 0.08)
	ember.emission_energy_multiplier = 6.0
	var flame := MeshInstance3D.new()
	flame.mesh = _cyl(0.0, 0.25, 0.6, 6)
	flame.material_override = ember
	flame.position = base + Vector3(0, 0.35, 0)
	add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.25)
	light.light_energy = 3.0 if time_of_day == "night" else 1.2
	light.omni_range = 11.0
	light.shadow_enabled = true
	light.light_volumetric_fog_energy = 2.0
	light.position = base + Vector3(0, 0.9, 0)
	add_child(light)


func _cyl(top: float, bottom: float, h: float, seg: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m


func _box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 7
	m.rings = 4
	return m


func _camera() -> void:
	var cam := Camera3D.new()
	cam.fov = 75.0
	for a in OS.get_cmdline_user_args():
		if a == "--close":  # portrait shot of the two by the fire
			cam.fov = 45.0
			cam.position = ground(CLEARING.x + 0.2, CLEARING.z + 2.6) + Vector3(0, 1.55, 0)
			add_child(cam)
			cam.look_at(ground(CLEARING.x, CLEARING.z - 1.0) + Vector3(0, 1.1, 0))
			cam.make_current()
			return
	var eye := ground(CLEARING.x - 1.0, CLEARING.z + 4.2) + Vector3(0, 1.65, 0)
	cam.position = eye
	add_child(cam)
	cam.look_at(ground(CLEARING.x, CLEARING.z - 6.0) + Vector3(0, 1.3, 0))
	cam.make_current()
