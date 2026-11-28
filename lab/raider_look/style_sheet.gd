extends Node3D
## One low-poly style, its raider and knight side by side on the same clip and frame, in the light
## that style wants, with its name on the picture: for comparing styles.
##   --look=<key of LOOKS>  --clip=mx/idle  --at=0.5  --angle=12

const PolyBody := preload("res://lab/raider_look/poly_body.gd")
const CarvedBody := preload("res://lab/raider_look/carved_body.gd")
const LowPoly := preload("res://lab/raider_look/lowpoly_body.gd")
const Minimal := preload("res://lab/raider_look/minimal_body.gd")
const Restyle := preload("res://lab/raider_look/restyle.gd")
const RefStyle := preload("res://lab/raider_look/refstyle_body.gd")

## 14d's colours: blackened steel and crimson for the knight, dark leather and bone for the raider.
const DARK := {
	"knight": {"colours": {"under": Color(0.09, 0.09, 0.1), "metal": Color(0.3, 0.31, 0.34), "metal_dark": Color(0.19, 0.19, 0.21),
		"trim": Color(0.55, 0.08, 0.08), "leather": Color(0.22, 0.14, 0.1), "cloth": Color(0.15, 0.15, 0.16)}},
	"raider": {"colours": {"under": Color(0.12, 0.1, 0.09), "metal": Color(0.3, 0.22, 0.16), "metal_dark": Color(0.2, 0.14, 0.1),
		"trim": Color(0.45, 0.42, 0.38), "leather": Color(0.18, 0.12, 0.08)}},
}

const LOOKS := {
	# related to 14d (dark fantasy heroic plate, the chosen base)
	"d_base": {"title": "D1  Dark fantasy (14d, your pick)", "build": "ref:plate", "mood": "dusk", "changes": DARK},
	"d_torch": {"title": "D2  Torchlit (souls-like)", "build": "ref:plate", "mood": "torch", "changes": DARK},
	"d_moon": {"title": "D3  Moonlit", "build": "ref:plate", "mood": "moon", "changes": DARK},
	"d_eclipse": {"title": "D4  Blood eclipse (grimdark manga)", "build": "ref:plate", "mood": "eclipse", "changes": DARK},
	"d_ink": {"title": "D5  Gothic ink (Darkest Dungeon-like)", "build": "ref:plate", "restyle": "ink_dark", "ink_post": true, "mood": "parchment", "changes": DARK},
	"d_psx": {"title": "D6  PS1 dark fantasy (King's Field-like)", "build": "ref:plate", "restyle": "psx", "mood": "night", "lowres": Vector2i(320, 180), "changes": DARK},
	"d_grime": {"title": "D7  Battle-worn grime", "build": "ref:plate", "restyle": "grime", "mood": "dusk", "changes": DARK},
	"d_fog": {"title": "D8  Fog silhouette", "build": "ref:plate", "mood": "fogsil", "changes": DARK},
	"d_base_ink": {"title": "D9  Dark fantasy with ink lines", "build": "ref:plate", "ink_post": true, "mood": "dusk", "changes": DARK},
	"d_fire": {"title": "D10  Firelit, warm against teal (Synty dark-fantasy spirit)", "build": "ref:plate", "restyle": "clean", "mood": "firelit", "changes": DARK},
	"d_fire_ink": {"title": "D11  Firelit with ink lines", "build": "ref:plate", "restyle": "clean", "ink_post": true, "mood": "firelit", "changes": DARK},
	"faceted": {"title": "1  Faceted flat", "build": "lowpoly", "mood": "studio"},
	"smooth": {"title": "2  Smooth low-poly", "build": "lowpoly_smooth", "restyle": "clean", "mood": "day"},
	"carved": {"title": "3  Carved blocks", "build": "carved", "outline": 0.0055, "mood": "day"},
	"voxel": {"title": "4  Voxel", "build": "voxel", "restyle": "voxel", "mood": "day"},
	"psx": {"title": "5  PS1 retro", "build": "lowpoly_smooth", "restyle": "psx", "mood": "night", "lowres": Vector2i(320, 180)},
	"lofi": {"title": "6  Lo-fi HD (pixel textures, moody light)", "build": "lowpoly", "restyle": "pixel", "mood": "dusk"},
	"toon": {"title": "7  Toon cel-shaded", "build": "poly:smooth", "restyle": "toon", "outline": 0.012, "mood": "day"},
	"ink": {"title": "8  Ink line art", "build": "poly:smooth", "restyle": "ink", "outline": 0.009, "mood": "paper"},
	"minimal": {"title": "9  Minimal diorama", "build": "minimal", "mood": "day"},
	"cartoon": {"title": "10  Chunky cartoon", "build": "poly:cartoon", "restyle": "clean", "mood": "day"},
	"clay": {"title": "11  Clay", "build": "poly:clay", "restyle": "clay", "mood": "warm"},
	"painted": {"title": "12  Hand-painted", "build": "lowpoly_smooth", "restyle": "painted", "mood": "day"},
	"cloth": {"title": "13  Layered cloth (your blue knight)", "build": "ref:cloth", "mood": "dais"},
	"plate": {"title": "14  Heroic plate (your grey knight)", "build": "ref:plate", "mood": "neutral"},
	# variations on 3 (carved blocks)
	"carved_real": {"title": "3b  Carved, realistic proportions", "build": "carved", "outline": 0.0055, "mood": "day",
		"changes": {"head": 0.72, "hands": 0.78}},
	"carved_mini": {"title": "3c  Carved, painted miniature", "build": "carved", "mood": "warm", "style_changes": {"edge_light": 0.5}},
	"carved_toon": {"title": "3d  Carved, toon-shaded", "build": "carved", "restyle": "toon", "outline": 0.01, "mood": "day"},
	"carved_dusk": {"title": "3e  Carved at dusk", "build": "carved", "outline": 0.0055, "mood": "dusk"},
	"carved_plate": {"title": "X1  Carved blocks in heroic-plate colours", "build": "carved", "outline": 0.0055, "mood": "neutral",
		"changes": {
			"knight": {"colours": {"shirt": Color(0.44, 0.45, 0.47), "sleeve": Color(0.31, 0.31, 0.33), "forearm": Color(0.31, 0.31, 0.33),
				"legs": Color(0.31, 0.31, 0.33), "hand": Color(0.11, 0.11, 0.12), "metal": Color(0.48, 0.49, 0.52), "trim": Color(0.72, 0.38, 0.17),
				"emblem": Color(0.72, 0.38, 0.17), "boots": Color(0.3, 0.21, 0.16), "belt": Color(0.38, 0.27, 0.21)}},
			"raider": {"colours": {"shirt": Color(0.48, 0.36, 0.26), "sleeve": Color(0.36, 0.25, 0.18), "legs": Color(0.24, 0.2, 0.18),
				"metal": Color(0.44, 0.45, 0.47), "sash": Color(0.62, 0.16, 0.12), "belt": Color(0.62, 0.16, 0.12), "boots": Color(0.28, 0.19, 0.12),
				"hand": Color(0.16, 0.12, 0.1)}}}},
	# variations on 14 (heroic plate)
	"plate_line": {"title": "14b  Heroic plate, outlined", "build": "ref:plate", "outline": 0.006, "mood": "neutral"},
	"plate_bighelm": {"title": "14c  Heroic plate, big helm", "build": "ref:plate", "mood": "neutral", "changes": {"head": 1.3}},
	"plate_dark": {"title": "14d  Heroic plate, dark fantasy", "build": "ref:plate", "mood": "dusk",
		"changes": {
			"knight": {"colours": {"under": Color(0.09, 0.09, 0.1), "metal": Color(0.3, 0.31, 0.34), "metal_dark": Color(0.19, 0.19, 0.21),
				"trim": Color(0.55, 0.08, 0.08), "leather": Color(0.22, 0.14, 0.1), "cloth": Color(0.15, 0.15, 0.16)}},
			"raider": {"colours": {"under": Color(0.12, 0.1, 0.09), "metal": Color(0.3, 0.22, 0.16), "metal_dark": Color(0.2, 0.14, 0.1),
				"trim": Color(0.45, 0.42, 0.38), "leather": Color(0.18, 0.12, 0.08)}}}},
	"plate_paint": {"title": "14e  Heroic plate, hand-painted", "build": "ref:plate", "restyle": "painted", "mood": "day"},
	"plate_carvedhead": {"title": "X2  Heroic plate with the carved head", "build": "ref:plate", "mood": "neutral",
		"changes": {
			"knight": {"carved_head": true, "carved_helm": "nasal", "head": 0.82, "moustache": true,
				"colours": {"eye_white": Color(0.96, 0.95, 0.9), "iris": Color(0.36, 0.2, 0.1), "hair": Color(0.42, 0.26, 0.15), "rivet": Color(0.22, 0.22, 0.25)}},
			"raider": {"carved_head": true, "carved_helm": "nasal", "head": 0.82, "moustache": true,
				"colours": {"eye_white": Color(0.96, 0.95, 0.9), "iris": Color(0.36, 0.2, 0.1), "hair": Color(0.55, 0.33, 0.15), "rivet": Color(0.2, 0.15, 0.1)}}}},
}


const INK := """
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform vec3 ink : source_color = vec3(0.07, 0.045, 0.03);
uniform float thickness = 1.6;
uniform float depth_edge = 0.035;
uniform float normal_edge = 0.35;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float distance_at(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}
void fragment() {
	vec2 px = thickness / VIEWPORT_SIZE;
	float d = distance_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 n = texture(normal_tex, SCREEN_UV).xyz * 2.0 - 1.0;
	float edge = 0.0;
	vec2 offsets[4] = vec2[](vec2(px.x, 0.0), vec2(-px.x, 0.0), vec2(0.0, px.y), vec2(0.0, -px.y));
	for (int i = 0; i < 4; i++) {
		vec2 uv = SCREEN_UV + offsets[i];
		float dd = abs(distance_at(uv, INV_PROJECTION_MATRIX) - d) / max(d, 0.001);
		vec3 n2 = texture(normal_tex, uv).xyz * 2.0 - 1.0;
		edge = max(edge, step(depth_edge, dd));
		edge = max(edge, step(normal_edge, 1.0 - dot(n, n2)));
	}
	ALBEDO = mix(texture(screen_tex, SCREEN_UV).rgb, ink, edge);
}
"""


## Ink lines drawn on the finished picture wherever depth or surface direction jumps: clean
## continuous outlines and creases, unlike pushed-out shells.
func _ink_post() -> void:
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	quad.mesh = qm
	quad.extra_cull_margin = 16384.0
	var sh := Shader.new()
	sh.code = INK
	var mat := ShaderMaterial.new()
	mat.shader = sh
	quad.material_override = mat
	add_child(quad)


## The changes a look makes to one man's outfit: per outfit if it names them, else for both.
func _changes(look: Dictionary, outfit: String) -> Dictionary:
	var c: Dictionary = look.get("changes", {})
	return c[outfit] if c.has(outfit) else (c if not (c.has("raider") or c.has("knight")) else {})


func _ready() -> void:
	var key := Args.text("--look", "faceted")
	var look: Dictionary = LOOKS[key]
	_environment(String(look.mood))
	var pairs := [["raider", Vector3(-0.62, 0, 0)], ["knight", Vector3(0.62, 0, 0)]]
	if Args.given("--only"):
		pairs = [[Args.text("--only"), Vector3.ZERO]]
	for pair in pairs:
		_man(String(pair[0]), look, pair[1])
	var r := deg_to_rad(Args.number("--angle", 12.0))
	var cam := Camera3D.new()
	cam.fov = 40.0
	if look.has("lowres"):
		var sv := SubViewport.new()
		sv.size = look.lowres
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(sv)
		sv.add_child(cam)
		var screen := CanvasLayer.new()
		add_child(screen)
		var shown := TextureRect.new()
		shown.texture = sv.get_texture()
		shown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shown.stretch_mode = TextureRect.STRETCH_SCALE
		shown.set_anchors_preset(Control.PRESET_FULL_RECT)
		screen.add_child(shown)
	else:
		add_child(cam)
	var dist := Args.number("--dist", 3.6)
	cam.position = Vector3(sin(r) * dist, Args.number("--cam_y", 1.3), cos(r) * dist)
	cam.look_at(Vector3(0, Args.number("--aim_y", 0.98), 0), Vector3.UP)
	cam.make_current()
	if look.get("ink_post", false):
		_ink_post()
	_title(String(look.title))


func _man(outfit: String, look: Dictionary, pos: Vector3) -> void:
	var t: Dictionary = Raider.TYPES["raider"]
	var built := CharacterModel.build(t.outfit)
	var model: Node3D = built[0]
	var skel: Skeleton3D = built[1]
	var ap: AnimationPlayer = built[2]
	add_child(model)
	model.position = pos
	var build := String(look.build)
	match build:
		"lowpoly":
			LowPoly.dress(skel, outfit)
		"lowpoly_smooth":
			LowPoly.dress(skel, outfit, false, true)
		"carved":
			CarvedBody.bevel_scale = 1.0
			CarvedBody.dress(skel, outfit, false, _changes(look, outfit), look.get("style_changes", {}))
		"voxel":
			CarvedBody.bevel_scale = 0.0
			CarvedBody.dress(skel, outfit)
		"minimal":
			Minimal.dress(skel, outfit)
		"ref:cloth", "ref:plate":
			RefStyle.dress(skel, build.trim_prefix("ref:"), outfit, _changes(look, outfit))
		_:
			PolyBody.dress(skel, outfit, build.trim_prefix("poly:"))
	var grip := BoneAttachment3D.new()
	grip.bone_name = "hand_r"
	skel.add_child(grip)
	var w: Node3D = CarvedBody.sword() if build in ["carved", "voxel", "minimal"] or build == "poly:cartoon" else Sword.new(t.weapon)
	w.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, float(GripRig.spins().get(t.idle, 0.0)))
	w.position = Vector3(0.0, 0.08, 0.02)   # where Raider._arm seats the grip: in the fist
	grip.add_child(w)
	if look.has("restyle"):
		Restyle.apply(model, String(look.restyle))
	if look.has("outline"):
		Restyle.outline(model, float(look.outline))
	var clip := Args.text("--clip", "mx/idle")
	if ap.has_animation(clip):
		ap.play(clip)
		ap.seek(Args.number("--at", 0.5), true)
		ap.pause()


func _title(text: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var label := Label.new()
	label.text = text
	label.position = Vector2(28, 18)
	var ls := LabelSettings.new()
	ls.font_size = 46
	ls.outline_size = 12
	ls.outline_color = Color(0, 0, 0)
	label.label_settings = ls
	layer.add_child(label)


func _environment(mood: String) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var e := env.environment
	e.background_mode = Environment.BG_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.ssao_enabled = true
	var sky_mat := ProceduralSkyMaterial.new()
	e.sky = Sky.new()
	e.sky.sky_material = sky_mat
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-40, 35, 0)
	var ground_colour := Color(0.55, 0.5, 0.42)
	match mood:
		"day":
			e.background_color = Color(0.56, 0.68, 0.8)
			e.ambient_light_color = Color(0.62, 0.64, 0.7)
			sun.light_energy = 1.2
			ground_colour = Color(0.45, 0.55, 0.32)
		"studio":
			e.background_color = Color(0.15, 0.15, 0.17)
			e.ambient_light_color = Color(0.32, 0.34, 0.4)
			e.ambient_light_energy = 0.55
			sun.rotation_degrees = Vector3(-32, 38, 0)
			sun.light_color = Color(1.0, 0.9, 0.78)
			sun.light_energy = 1.35
			_light(Vector3(-15, 200, 0), Color(0.55, 0.75, 1.0), 1.6)
			ground_colour = Color(0.2, 0.2, 0.21)
		"warm":
			e.background_color = Color(0.82, 0.74, 0.64)
			e.ambient_light_color = Color(0.7, 0.62, 0.55)
			sun.light_color = Color(1.0, 0.88, 0.72)
			sun.light_energy = 1.1
			_light(Vector3(-20, 210, 0), Color(1.0, 0.95, 0.9), 0.8)
			ground_colour = Color(0.72, 0.62, 0.5)
		"dusk":
			e.background_color = Color(0.3, 0.32, 0.37)
			e.ambient_light_color = Color(0.4, 0.42, 0.5)
			e.ambient_light_energy = 0.65
			e.fog_enabled = true
			e.fog_light_color = Color(0.36, 0.38, 0.42)
			e.fog_density = 0.04
			e.glow_enabled = true
			sun.rotation_degrees = Vector3(-14, 55, 0)
			sun.light_color = Color(1.0, 0.78, 0.55)
			sun.light_energy = 1.5
			ground_colour = Color(0.3, 0.33, 0.24)
		"night":
			e.background_color = Color(0.06, 0.06, 0.09)
			e.ambient_light_color = Color(0.25, 0.25, 0.35)
			e.ambient_light_energy = 0.6
			e.fog_enabled = true
			e.fog_light_color = Color(0.07, 0.07, 0.1)
			e.fog_density = 0.09
			e.ssao_enabled = false
			sun.rotation_degrees = Vector3(-25, 40, 0)
			sun.light_color = Color(0.95, 0.75, 0.55)
			sun.light_energy = 1.4
			sun.shadow_enabled = false
			ground_colour = Color(0.22, 0.2, 0.17)
		"dais":
			# a dark stage: warm key from the front left, a cyan rim from behind, men on a round mossy dais
			e.background_color = Color(0.03, 0.03, 0.04)
			e.ambient_light_color = Color(0.3, 0.32, 0.4)
			e.ambient_light_energy = 0.5
			sun.rotation_degrees = Vector3(-30, 35, 0)
			sun.light_color = Color(1.0, 0.86, 0.7)
			sun.light_energy = 1.5
			_light(Vector3(-12, 195, 0), Color(0.35, 0.85, 1.0), 1.8)
			ground_colour = Color(0.04, 0.04, 0.05)
			var dais := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 1.75
			cm.bottom_radius = 1.8
			cm.height = 0.08
			cm.radial_segments = 48
			dais.mesh = cm
			dais.position = Vector3(0, -0.035, 0)
			var dm := StandardMaterial3D.new()
			dm.albedo_color = Color(0.42, 0.46, 0.2)
			dm.roughness = 0.9
			dais.material_override = dm
			add_child(dais)
		"torch":
			# darkness, one warm torch in front and a cold rim from behind
			e.background_color = Color(0.015, 0.012, 0.012)
			e.ambient_light_color = Color(0.08, 0.07, 0.08)
			e.fog_enabled = true
			e.fog_light_color = Color(0.03, 0.025, 0.025)
			e.fog_density = 0.05
			e.glow_enabled = true
			sun.rotation_degrees = Vector3(-22, 200, 0)
			sun.light_color = Color(0.5, 0.62, 0.95)
			sun.light_energy = 0.8
			sun.shadow_enabled = false
			var torch := OmniLight3D.new()
			torch.position = Vector3(-0.9, 1.75, 1.4)
			torch.light_color = Color(1.0, 0.58, 0.28)
			torch.light_energy = 5.0
			torch.omni_range = 7.0
			torch.shadow_enabled = true
			add_child(torch)
			ground_colour = Color(0.12, 0.09, 0.07)
		"moon":
			e.background_color = Color(0.04, 0.06, 0.11)
			e.ambient_light_color = Color(0.18, 0.24, 0.38)
			e.ambient_light_energy = 0.8
			e.fog_enabled = true
			e.fog_light_color = Color(0.08, 0.1, 0.16)
			e.fog_density = 0.05
			e.glow_enabled = true
			sun.rotation_degrees = Vector3(-50, 60, 0)
			sun.light_color = Color(0.62, 0.72, 1.0)
			sun.light_energy = 0.95
			ground_colour = Color(0.12, 0.14, 0.18)
		"eclipse":
			# a red sky behind them: rim-lit, nearly silhouettes
			e.background_color = Color(0.5, 0.08, 0.04)
			e.ambient_light_color = Color(0.25, 0.08, 0.07)
			e.ambient_light_energy = 0.8
			e.fog_enabled = true
			e.fog_light_color = Color(0.45, 0.08, 0.05)
			e.fog_density = 0.05
			e.glow_enabled = true
			sun.rotation_degrees = Vector3(-8, 195, 0)
			sun.light_color = Color(1.0, 0.35, 0.15)
			sun.light_energy = 2.6
			_light(Vector3(-30, 20, 0), Color(0.45, 0.28, 0.28), 0.35)
			ground_colour = Color(0.16, 0.05, 0.04)
		"parchment":
			e.background_color = Color(0.76, 0.66, 0.5)
			e.ambient_light_color = Color(0.55, 0.47, 0.38)
			sun.rotation_degrees = Vector3(-38, 40, 0)
			sun.light_color = Color(1.0, 0.92, 0.78)
			sun.light_energy = 1.2
			ground_colour = Color(0.55, 0.46, 0.34)
		"fogsil":
			# pale fog with the light behind them: dark shapes, read by outline alone
			e.background_color = Color(0.74, 0.74, 0.72)
			e.ambient_light_color = Color(0.16, 0.16, 0.18)
			e.ambient_light_energy = 0.6
			e.fog_enabled = true
			e.fog_light_color = Color(0.76, 0.75, 0.73)
			e.fog_density = 0.028
			sun.rotation_degrees = Vector3(-15, 190, 0)
			sun.light_energy = 2.0
			ground_colour = Color(0.62, 0.62, 0.6)
		"firelit":
			# a room at night: warm firelight against cool teal shadow, glowing flames, haze in the air
			e.background_color = Color(0.03, 0.06, 0.07)
			e.ambient_light_color = Color(0.2, 0.36, 0.38)
			e.ambient_light_energy = 1.15
			e.glow_enabled = true
			e.glow_intensity = 1.1
			e.glow_bloom = 0.12
			e.glow_hdr_threshold = 0.9
			e.volumetric_fog_enabled = true
			e.volumetric_fog_density = 0.01
			e.volumetric_fog_albedo = Color(0.8, 0.8, 0.8)
			e.adjustment_enabled = true
			e.adjustment_saturation = 1.15
			e.adjustment_contrast = 1.08
			sun.rotation_degrees = Vector3(-35, -60, 0)
			sun.light_color = Color(0.4, 0.78, 0.85)
			sun.light_energy = 0.75
			ground_colour = Color(0.2, 0.14, 0.1)
			_firelit_room()
		"neutral":
			e.background_color = Color(0.72, 0.72, 0.73)
			e.ambient_light_color = Color(0.7, 0.7, 0.72)
			sun.rotation_degrees = Vector3(-35, 20, 0)
			sun.light_energy = 1.0
			ground_colour = Color(0.62, 0.62, 0.63)
		"paper":
			e.background_color = Color(0.94, 0.9, 0.8)
			e.ambient_light_color = Color(1, 1, 1)
			e.ssao_enabled = false
			sun.shadow_enabled = false
			ground_colour = Color(0.86, 0.8, 0.66)
	add_child(env)
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = ground_colour
	if mood == "paper" or mood == "dais":
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.roughness = 1.0
	ground.material_override = gm
	add_child(ground)


## A corner of a room for the firelit look: plank floor and wall, a beam, a fire pit with logs,
## flames and embers, a barrel, a crate and a candle; all plain low-poly shapes in flat colours.
func _firelit_room() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 26:
		var c := Color(0.36, 0.22, 0.13).lerp(Color(0.25, 0.15, 0.09), rng.randf())
		_shape(BoxMesh.new(), Vector3(9.0, 0.06, 0.24), Vector3(0, 0.0, 2.6 - i * 0.25), c)
	for i in 30:
		var c := Color(0.42, 0.13, 0.1).lerp(Color(0.3, 0.1, 0.08), rng.randf())
		_shape(BoxMesh.new(), Vector3(0.28, 3.2, 0.08), Vector3(-4.2 + i * 0.29, 1.6, -3.4), c)
	_shape(BoxMesh.new(), Vector3(9.0, 1.1, 0.1), Vector3(0, 2.6, -3.3), Color(0.32, 0.5, 0.48))   # plaster
	_shape(BoxMesh.new(), Vector3(9.0, 0.22, 0.24), Vector3(0, 3.1, -3.2), Color(0.3, 0.18, 0.1))   # beam
	var pit := Vector3(1.3, 0, 1.25)
	for k in 9:
		var a := TAU * k / 9.0
		_shape(BoxMesh.new(), Vector3(0.2, 0.16, 0.16), pit + Vector3(cos(a) * 0.42, 0.08, sin(a) * 0.42), Color(0.4, 0.38, 0.36), Basis(Vector3.UP, -a))
	for k in 4:
		_shape(BoxMesh.new(), Vector3(0.6, 0.08, 0.08), pit + Vector3(0, 0.08, 0), Color(0.28, 0.16, 0.09), Basis(Vector3.UP, k * 0.8) * Basis(Vector3.BACK, 0.15))
	for f in [[Vector3(0, 0.3, 0), 0.5, Color(1.0, 0.5, 0.12)], [Vector3(0.1, 0.25, 0.08), 0.38, Color(1.0, 0.75, 0.25)], [Vector3(-0.1, 0.22, -0.05), 0.32, Color(1.0, 0.85, 0.4)]]:
		var flame := CylinderMesh.new()
		flame.top_radius = 0.0
		flame.bottom_radius = 0.14
		flame.height = f[1]
		flame.radial_segments = 5
		var mi := _shape(flame, Vector3.ONE, pit + f[0], f[2])
		var fm := mi.material_override as StandardMaterial3D
		fm.emission_enabled = true
		fm.emission = f[2]
		fm.emission_energy_multiplier = 4.0
	for k in 18:
		var ember := _shape(BoxMesh.new(), Vector3.ONE * 0.018, pit + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0.5, 1.6), rng.randf_range(-0.3, 0.3)), Color(1.0, 0.6, 0.2))
		var em := ember.material_override as StandardMaterial3D
		em.emission_enabled = true
		em.emission = Color(1.0, 0.55, 0.15)
		em.emission_energy_multiplier = 6.0
	var fire := OmniLight3D.new()
	fire.position = pit + Vector3(0, 0.55, 0)
	fire.light_color = Color(1.0, 0.56, 0.22)
	fire.light_energy = 3.4
	fire.omni_range = 5.0
	fire.shadow_enabled = true
	fire.light_volumetric_fog_energy = 1.0
	add_child(fire)
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.26
	barrel.bottom_radius = 0.26
	barrel.height = 0.8
	barrel.radial_segments = 8
	_shape(barrel, Vector3.ONE, Vector3(-2.3, 0.4, -1.4), Color(0.4, 0.24, 0.13))
	_shape(BoxMesh.new(), Vector3(0.7, 0.6, 0.7), Vector3(2.6, 0.3, -1.6), Color(0.48, 0.3, 0.16), Basis(Vector3.UP, 0.4))
	var candle := _shape(BoxMesh.new(), Vector3(0.05, 0.16, 0.05), Vector3(-2.3, 0.88, -1.4), Color(1.0, 0.85, 0.55))
	var cm := candle.material_override as StandardMaterial3D
	cm.emission_enabled = true
	cm.emission = Color(1.0, 0.7, 0.3)
	cm.emission_energy_multiplier = 3.0
	var glow := OmniLight3D.new()
	glow.position = Vector3(-2.3, 1.05, -1.4)
	glow.light_color = Color(1.0, 0.68, 0.32)
	glow.light_energy = 1.6
	glow.omni_range = 3.0
	add_child(glow)


func _shape(mesh: PrimitiveMesh, size: Vector3, at: Vector3, colour: Color, turn := Basis.IDENTITY) -> MeshInstance3D:
	if mesh is BoxMesh:
		(mesh as BoxMesh).size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.85
	mi.material_override = m
	mi.transform = Transform3D(turn, at)
	add_child(mi)
	return mi


func _light(rotation_deg: Vector3, colour: Color, energy: float) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = rotation_deg
	l.light_color = colour
	l.light_energy = energy
	add_child(l)
