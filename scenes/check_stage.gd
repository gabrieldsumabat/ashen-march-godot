class_name CheckStage
extends RefCounted
## What the check scenes look at things under: an overcast day (soft light from the whole sky,
## which steel reflects), a sun that throws a soft shadow, and a floor. A scene asks for what is
## its own (how wide shadow gathers where things meet, how big its ground) and is handed back what
## was built, to change further.

const SKY_TOP := Color(0.5, 0.54, 0.6)
const SKY_HORIZON := Color(0.72, 0.72, 0.7)
const GROUND_BOTTOM := Color(0.2, 0.18, 0.16)
const GROUND_HORIZON := Color(0.6, 0.58, 0.55)
const SKY_LIGHT := 0.9
const CONTACT_SHADE := 2.5
const SUN_TURN := Vector3(-40, 40, 0)
const SUN_LIGHT := 0.9
const SUN_COLOUR := Color(1.0, 0.96, 0.9)
const SUN_WIDTH := 0.6   # degrees: wider, and the shadow on a face under a brim breaks into dots
const GRASS := "res://assets/polyhaven/tex/leafy_grass_diff.jpg"
const GRASS_TINT := Color(0.75, 0.75, 0.7)


## The overcast sky and its light. contact_shade: metres round a meeting of two things that shadow
## gathers in (SSAO), or 0 for none.
static func overcast(into: Node, contact_shade := 0.0) -> Environment:
	var sky_look := ProceduralSkyMaterial.new()
	sky_look.sky_top_color = SKY_TOP
	sky_look.sky_horizon_color = SKY_HORIZON
	sky_look.ground_bottom_color = GROUND_BOTTOM
	sky_look.ground_horizon_color = GROUND_HORIZON
	var sky := Sky.new()
	sky.sky_material = sky_look
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = SKY_LIGHT
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if contact_shade > 0.0:
		env.ssao_enabled = true
		env.ssao_radius = contact_shade
		env.ssao_intensity = CONTACT_SHADE
	var world := WorldEnvironment.new()
	world.environment = env
	into.add_child(world)
	return env


static func sun(into: Node, turn := SUN_TURN, light := SUN_LIGHT, colour := SUN_COLOUR) -> DirectionalLight3D:
	var s := DirectionalLight3D.new()
	s.rotation_degrees = turn
	s.light_energy = light
	s.light_color = colour
	s.light_angular_distance = SUN_WIDTH
	s.shadow_enabled = true
	into.add_child(s)
	return s


## A flat floor of one colour, `across` metres square.
static func flat(into: Node, across: float, colour: Color) -> MeshInstance3D:
	var look := StandardMaterial3D.new()
	look.albedo_color = colour
	return _ground(into, across, look)


## A grass floor, the turf laid `tiles` times across it.
static func grass(into: Node, across: float, tiles: float) -> MeshInstance3D:
	var look := StandardMaterial3D.new()
	look.albedo_texture = load(GRASS)
	look.albedo_color = GRASS_TINT
	look.uv1_scale = Vector3.ONE * tiles
	return _ground(into, across, look)


static func _ground(into: Node, across: float, look: StandardMaterial3D) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * across
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = look
	into.add_child(ground)
	return ground
