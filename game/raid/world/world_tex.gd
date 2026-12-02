class_name WorldTex
extends RefCounted
## The raid world's textures and materials, made once and shared. Photographs are Poly Haven's
## (assets/polyhaven); the drawn ones (fir boughs, leaf clumps, timber-framed daub, noise) are the
## browser version's own, saved to assets/drawn.

const POLY := "res://assets/polyhaven/tex/%s.jpg"
const DRAWN := "res://assets/drawn/%s.png"
const MODELS := "res://assets/polyhaven/models/%s/%s.gltf"
const GROUND_NORMALS := ["leafy_grass", "dirt", "brown_mud", "mossy_cobblestone", "rock_tile_floor", "old_wood_floor", "forest_ground_04", "river_small_rocks"]

static var _tex := {}
static var _mat := {}
static var _shaders := {}


static func tex(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load(path)
	return _tex[path]


static func poly(name: String) -> Texture2D:
	return tex(POLY % name)


static func drawn(name: String) -> Texture2D:
	return tex(DRAWN % name)


static func shader(name: String) -> Shader:
	if not _shaders.has(name):
		_shaders[name] = load("res://game/raid/world/shaders/%s.gdshader" % name)
	return _shaders[name]


## Images of one size and format, so they can be stacked into a texture array.
static func layered(paths: Array) -> Texture2DArray:
	var images: Array[Image] = []
	for p in paths:
		images.append((load(p) as Texture2D).get_image())
	var first := images[0]
	var same := images.all(func(i: Image) -> bool: return i.get_format() == first.get_format() and i.get_size() == first.get_size() and i.has_mipmaps() == first.has_mipmaps())
	if not same:
		for i in images:
			if i.is_compressed():
				i.decompress()
			i.convert(Image.FORMAT_RGBA8)
			i.resize(1024, 1024)
			i.generate_mipmaps()
	var arr := Texture2DArray.new()
	arr.create_from_images(images)
	return arr


static func ground_material(layer_index: Texture2D, tone: Texture2D, tiles: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader("ground")
	var albedo := []
	for i in 8:
		albedo.append(DRAWN % ("ground_%d" % i))
	var normals := []
	for n in GROUND_NORMALS:
		normals.append(POLY % (n + "_nor"))
	m.set_shader_parameter("layer_albedo", layered(albedo))
	m.set_shader_parameter("layer_normal", layered(normals))
	m.set_shader_parameter("layer_index", layer_index)
	m.set_shader_parameter("tone", tone)
	m.set_shader_parameter("grime", drawn("grime"))
	m.set_shader_parameter("map_tiles", tiles)
	return m


## A plain textured surface: iron or rock.
static func surface(kind: String) -> StandardMaterial3D:
	var key := "surface_" + kind
	if _mat.has(key):
		return _mat[key]
	var m := StandardMaterial3D.new()
	m.roughness = 0.95
	match kind:
		"iron":
			m.albedo_texture = poly("rust_coarse_01_diff")
			m.albedo_color = Color(0.45, 0.43, 0.42)
			m.metallic = 0.5
			m.roughness = 0.7
		"rock":
			m.albedo_texture = poly("rock_boulder_dry_diff")
			m.albedo_color = Color(0.62, 0.6, 0.56)
	_mat[key] = m
	return m


## Cut-out foliage. kind: bush, fern, grass_clump
static func foliage(kind: String) -> ShaderMaterial:
	var key := "foliage_" + kind
	if _mat.has(key):
		return _mat[key]
	var m := ShaderMaterial.new()
	m.shader = shader("foliage")
	match kind:
		"bush":
			m.set_shader_parameter("albedo_tex", drawn("clumpt"))
			m.set_shader_parameter("sway", 0.035)
			m.set_shader_parameter("rounded", true)
		"fern":
			m.set_shader_parameter("albedo_tex", tex("res://assets/polyhaven/models/fern_02/textures/fern_02_diff_1k.jpg"))
			m.set_shader_parameter("alpha_tex", tex("res://assets/polyhaven/models/fern_02/textures/fern_02_alpha_1k.jpg"))
			m.set_shader_parameter("use_alpha_tex", true)
			m.set_shader_parameter("sway", 0.02)
			m.set_shader_parameter("fade_from", 28.0)
			m.set_shader_parameter("fade_to", 38.0)
		"grass_clump":
			m.set_shader_parameter("albedo_tex", tex("res://assets/polyhaven/models/grass_medium_02/textures/grass_medium_02_diff_1k.jpg"))
			m.set_shader_parameter("alpha_tex", tex("res://assets/polyhaven/models/grass_medium_02/textures/grass_medium_02_alpha_1k.jpg"))
			m.set_shader_parameter("use_alpha_tex", true)
			m.set_shader_parameter("sway", 0.05)
			m.set_shader_parameter("fade_from", 18.0)
			m.set_shader_parameter("fade_to", 26.0)
	_mat[key] = m
	return m


static func grass(sway: float, fade_to: float) -> ShaderMaterial:
	var key := "grass_%.2f_%.0f" % [sway, fade_to]
	if _mat.has(key):
		return _mat[key]
	var m := ShaderMaterial.new()
	m.shader = shader("grass")
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("fade_from", fade_to * 0.66)
	m.set_shader_parameter("fade_to", fade_to)
	_mat[key] = m
	return m


## The meshes inside one of the Poly Haven models, by name, with their own materials.
static func model_meshes(name: String) -> Dictionary:
	var key := "model_" + name
	if _mat.has(key):
		return _mat[key]
	var out := {}
	var scene: PackedScene = load(MODELS % [name, name])
	var root := scene.instantiate()
	_collect(root, out)
	root.free()
	_mat[key] = out
	return out


static func _collect(n: Node, out: Dictionary) -> void:
	if n is MeshInstance3D:
		out[str(n.name)] = (n as MeshInstance3D).mesh
	for c in n.get_children():
		_collect(c, out)
