class_name Flame
extends Node3D
## A fire's flame: two crossed cards of moving light and a flickering warm light.

static var in_the_dark := 1.0   # how much brighter every fire burns to the eye as the light fails (RaidSky)

var dim := 1.0   # how far it is let burn, 0 to 1: a torch coming up or going down

var _light: OmniLight3D
var _base_energy := 1.0
var _phase := randf() * 9.0


## A fire of a size, at a place in the world.
func setup(at: Vector3, size: float) -> void:
	global_position = at
	build(size)


## The flame and its light, of a size, wherever this node is.
func build(size: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = WorldTex.shader("flame")
	mat.set_shader_parameter("noise", WorldTex.drawn("cloud"))
	for yaw in [0.0, PI / 2.0]:
		var card := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(size * 0.95, size * 1.5)
		quad.center_offset = Vector3(0, size * 0.75, 0)
		card.mesh = quad
		card.material_override = mat
		card.rotation.y = yaw
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(card)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.54, 0.23)
	_base_energy = 1.6 * size
	_light.omni_range = 9.0 + size * 8.0
	_light.omni_attenuation = 1.6
	_light.shadow_enabled = size > 0.7
	_light.position = Vector3(0, 0.35 * size + 0.2, 0)
	add_child(_light)


## Gives it a light of its own strength and reach, whatever its size, casting shadows for an eye
## within so many metres of it (a torch: small, bright and carried about).
func burn(energy: float, reach: float, shadows_within: float) -> void:
	_base_energy = energy
	_light.omni_range = reach
	_light.shadow_enabled = true
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = shadows_within * 2.0
	_light.distance_fade_shadow = shadows_within
	_light.distance_fade_length = 10.0


func _process(dt: float) -> void:
	_phase += dt
	_light.light_energy = _base_energy * in_the_dark * dim * (0.85 + 0.1 * sin(_phase * 9.0) + 0.05 * sin(_phase * 23.0))
	scale = Vector3.ONE * maxf(dim, 0.001)
