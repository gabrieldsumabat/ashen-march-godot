extends RefCounted
## Re-materials a built man (and his weapon) for a look: each surface keeps its colour, and the
## look decides how it is shaded. Looks: clean, pixel, psx, toon, ink, clay, painted.

const PSX := """
shader_type spatial;
render_mode cull_disabled, vertex_lighting, specular_disabled;
uniform vec4 colour : source_color = vec4(1.0);
uniform sampler2D tex : filter_nearest, source_color;
uniform vec2 snap = vec2(160.0, 90.0);
void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	clip.xy = floor(clip.xy / clip.w * snap + 0.5) / snap * clip.w;
	POSITION = clip;
}
void fragment() {
	ALBEDO = colour.rgb * texture(tex, UV * 2.0).rgb;
	ROUGHNESS = 1.0;
}
"""

const PAINTED := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 colour : source_color = vec4(1.0);
varying vec3 world_normal;
varying float height;
void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float up = world_normal.y * 0.5 + 0.5;
	float side = world_normal.x * 0.5 + 0.5;
	vec3 lit = colour.rgb * mix(0.34, 1.28, up) * mix(0.82, 1.06, side);
	lit = mix(lit * vec3(0.72, 0.82, 1.15), lit * vec3(1.12, 1.02, 0.84), up);
	lit *= mix(0.62, 1.06, clamp(height / 1.9, 0.0, 1.0));
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0);
	ALBEDO = lit + rim * 0.16;
}
"""

const OUTLINE := """
shader_type spatial;
render_mode cull_front, unshaded;
uniform vec4 colour : source_color = vec4(0.07, 0.05, 0.05, 1.0);
uniform float width = 0.0055;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = colour.rgb; }
"""

static var _shaders := {}
static var _textures := {}


static func apply(root: Node, look: String) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		if mi.material_override:
			mi.material_override = _make(mi.material_override, look)
			continue
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, _make(mi.get_active_material(s), look))


## A thin dark line round every piece: the mesh again, pushed out along its normals, back faces only.
static func outline(root: Node, width: float, colour := Color(0.07, 0.05, 0.05)) -> void:
	var m := ShaderMaterial.new()
	m.shader = _shader(OUTLINE)
	m.set_shader_parameter("width", width)
	m.set_shader_parameter("colour", colour)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_overlay = m


static func _make(base: Material, look: String) -> Material:
	var colour := Color(0.7, 0.7, 0.7)
	var metal := 0.0
	if base is StandardMaterial3D:
		colour = (base as StandardMaterial3D).albedo_color
		metal = (base as StandardMaterial3D).metallic
	elif base is ShaderMaterial:
		return base
	match look:
		"clean":
			var m := _std(_vivid(colour, 1.15, 1.04))
			m.roughness = 0.62
			m.metallic = metal * 0.5
			return m
		"pixel":
			var m := _std(colour)
			m.albedo_texture = _pixels(16, 0.72)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			m.uv1_scale = Vector3(2, 2, 1)
			m.roughness = 0.9
			m.metallic = metal * 0.6
			return m
		"voxel":
			var m := _std(colour)
			m.albedo_texture = _pixels(8, 0.62)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			m.uv1_scale = Vector3(0.5, 0.5, 1)
			m.roughness = 0.95
			return m
		"psx":
			var m := ShaderMaterial.new()
			m.shader = _shader(PSX)
			m.set_shader_parameter("colour", colour)
			m.set_shader_parameter("tex", _pixels(8, 0.65))
			return m
		"toon":
			var m := _std(_vivid(colour, 1.25, 1.08))
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			m.specular_mode = BaseMaterial3D.SPECULAR_TOON
			m.roughness = 0.9
			return m
		"ink":
			var m := _std(colour.lerp(Color(0.97, 0.94, 0.86), 0.18))
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			return m
		"clay":
			var m := _std(_vivid(colour, 0.85, 1.02).lerp(Color(0.85, 0.7, 0.55), 0.08))
			m.roughness = 0.74
			m.rim_enabled = true
			m.rim = 0.45
			m.rim_tint = 0.6
			return m
		"painted":
			var m := ShaderMaterial.new()
			m.shader = _shader(PAINTED)
			m.set_shader_parameter("colour", colour)
			return m
		"ink_dark":
			var m := _std(_vivid(colour, 0.85, 1.05).lerp(Color(0.58, 0.44, 0.3), 0.12))
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			m.roughness = 1.0
			return m
		"grime":
			var m := _std(colour)
			m.albedo_texture = _grime()
			m.uv1_scale = Vector3(1.5, 1.5, 1)
			m.roughness = 0.95
			m.metallic = metal * 0.5
			return m
	return base


static func _std(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _vivid(c: Color, saturation: float, value: float) -> Color:
	return Color.from_hsv(c.h, clampf(c.s * saturation, 0.0, 1.0), clampf(c.v * value, 0.0, 1.0))


static func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]


## Dirt, soot and scratches: dark blotches and pale nicks over a mottled ground.
static func _grime() -> Texture2D:
	if _textures.has("grime"):
		return _textures["grime"]
	var size := 128
	var blotch := FastNoiseLite.new()
	blotch.seed = 11
	blotch.frequency = 0.035
	blotch.fractal_octaves = 4
	var fine := FastNoiseLite.new()
	fine.seed = 23
	fine.frequency = 0.3
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var img := Image.create(size, size, true, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var v := 0.9 + 0.1 * fine.get_noise_2d(x, y)
			var b := blotch.get_noise_2d(x, y)
			if b > 0.12:
				v *= lerpf(1.0, 0.45, clampf((b - 0.12) * 3.0, 0.0, 1.0))
			img.set_pixel(x, y, Color(v, v * 0.97, v * 0.93))
	for i in 140:
		var x := rng.randi_range(0, size - 8)
		var y := rng.randi_range(0, size - 2)
		var len := rng.randi_range(2, 7)
		for k in len:
			img.set_pixel(x + k, y + (k / 3), Color(1.25, 1.22, 1.18) * 0.82)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_textures["grime"] = t
	return t


## A tile of flat-coloured pixels around 1.0 (the surface colour tints it).
static func _pixels(size: int, low: float) -> Texture2D:
	var key := "%d:%f" % [size, low]
	if _textures.has(key):
		return _textures[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = size * 7919
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var v := rng.randf_range(low, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	var t := ImageTexture.create_from_image(img)
	_textures[key] = t
	return t
