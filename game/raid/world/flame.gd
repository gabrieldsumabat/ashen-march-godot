class_name Flame
extends Node3D
## A fire's flame: two crossed cards of moving light and a flickering warm light.

static var in_the_dark := 1.0   # how much brighter every fire burns to the eye as the light fails (RaidSky)

const WRAPPED_STRENGTH := 0.5   # how bright each card of a flame of six cards is, against one of two

var dim := 1.0   # how far it is let burn, 0 to 1: a torch coming up or going down

var _light: OmniLight3D
var _near: OmniLight3D      # its light on what is spared the full of it (spare)
var _near_share := 0.0
var _base_energy := 1.0
var _phase := randf() * 9.0


## A fire of a size, at a place in the world.
func setup(at: Vector3, size: float) -> void:
	global_position = at
	build(size)


## The flame and its light, of a size, wherever this node is. held: it is on the torch in your
## own hand, and is drawn through the lens that is (ViewHold). wraps: metres out from its middle
## that four more cards stand, facing outward, so that a thing the flame rises from (the head of
## a torch) is wrapped in it from every side and does not hide it.
func build(size: float, held := false, wraps := 0.0) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = WorldTex.shader("flame_held" if held else "flame")
	mat.set_shader_parameter("noise", WorldTex.drawn("cloud"))
	if held:
		mat.set_shader_parameter("lens", ViewHold.VIEW_FOV)
		mat.set_shader_parameter("depth_kept", ViewHold.DEPTH_KEPT)
	for yaw in [0.0, PI / 2.0]:
		_card(size, mat, yaw, 0.0)
	if wraps > 0.0:
		mat.set_shader_parameter("strength", WRAPPED_STRENGTH)
		for quarter in 4:
			_card(size, mat, quarter * PI / 2.0, wraps)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.54, 0.23)
	_base_energy = 1.6 * size
	_light.omni_range = 9.0 + size * 8.0
	_light.omni_attenuation = 1.6
	_light.shadow_enabled = size > 0.7
	_light.position = Vector3(0, 0.35 * size + 0.2, 0)
	add_child(_light)


## One card of the flame, turned about its height and stood so far out the way it faces.
func _card(size: float, mat: Material, yaw: float, out: float) -> void:
	var card := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size * 0.95, size * 1.5)
	quad.center_offset = Vector3(0, size * 0.75, 0)
	card.mesh = quad
	card.material_override = mat
	card.rotation.y = yaw
	card.position = Vector3(sin(yaw), 0.0, cos(yaw)) * out
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(card)


## Gives it a light of its own strength and reach, whatever its size, casting shadows for an eye
## within so many metres of it (a torch: small, bright and carried about).
func burn(energy: float, reach: float, shadows_within: float) -> void:
	_base_energy = energy
	_light.omni_range = reach
	_light.light_volumetric_fog_energy = 0.15   # a torch does not hang a ball of lit mist over itself
	_light.shadow_enabled = true
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = shadows_within * 2.0
	_light.distance_fade_shadow = shadows_within
	_light.distance_fade_length = 10.0


## Keeps its light off the things on some render layers (what you hold: a torch a hand's breadth
## from your own blade would blind you with it), and lights those with a share of it instead.
func spare(layers: int, share: float) -> void:
	_light.light_cull_mask &= ~layers
	_near = OmniLight3D.new()
	_near.light_color = _light.light_color
	_near.omni_range = _light.omni_range
	_near.omni_attenuation = _light.omni_attenuation
	_near.light_cull_mask = layers
	_near.light_specular = 0.15
	_near.position = _light.position
	_near_share = share
	add_child(_near)


func _process(dt: float) -> void:
	_phase += dt
	_light.light_energy = _base_energy * in_the_dark * dim * (0.85 + 0.1 * sin(_phase * 9.0) + 0.05 * sin(_phase * 23.0))
	if _near:
		_near.light_energy = _light.light_energy * _near_share
	scale = Vector3.ONE * maxf(dim, 0.001)
