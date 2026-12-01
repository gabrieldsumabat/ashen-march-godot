extends Node3D
## The ground the combat test and the clip checks stand on: a clearing of trodden earth in a
## wood, a fire burning in its middle, in the forged look of the raid maps and built by the same
## hands (ClearingGrid lays it out, TileWorld stands it up). Flat, as a raid's ground is.
##   -- --time=dusk|day|night

const SIDE := 60           # tiles along each edge
const TILE := 2.0
const CLEARING := Vector3(0, 0, -6)
const BARE := 9.0          # metres of bare earth round the fire
const TREES_FROM := 21.0   # no tree stands nearer the fire than this

var time_of_day := "dusk"
var rng := RandomNumberGenerator.new()
var world: TileWorld
var _horizon := Color(0.6, 0.63, 0.62)


func _ready() -> void:
	time_of_day = Args.text("--time", time_of_day)
	rng.seed = 7
	_environment()
	_world()
	_camera()


## Where the ground is under a place: the ground is flat, so the place itself, on it.
func ground(x: float, z: float) -> Vector3:
	return Vector3(x, 0.0, z)


## The clearing, its fire and the wood round it; or with wooded false, open grass to the edge.
func _world(wooded := true) -> void:
	var layout := ClearingGrid.build(SIDE, TILE, Vector2(CLEARING.x, CLEARING.z), BARE, TREES_FROM, wooded, rng)
	world = TileWorld.build(self, layout, {"buildings": [], "containers": []}, rng)
	world.set_horizon(_horizon)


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
			sun.rotation_degrees = Vector3(-17, 95, 0)  # low and from the side: long shadows, lit faces
			sun.light_color = Color(1.0, 0.66, 0.4)
			sun.light_energy = 1.8
			env.volumetric_fog_density = 0.022
			env.volumetric_fog_albedo = Color(0.95, 0.78, 0.62)
	sm.ground_bottom_color = sm.ground_horizon_color * 0.5
	_horizon = sm.sky_horizon_color
	sm.sun_angle_max = 25.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = {"day": 0.6, "night": 0.25}.get(time_of_day, 1.0)   # at dusk the wood shades the whole clearing: the sky lights it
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



func _camera() -> void:
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.position = ground(CLEARING.x - 1.0, CLEARING.z + 4.2) + Vector3(0, 1.65, 0)
	add_child(cam)
	cam.look_at(ground(CLEARING.x, CLEARING.z - 6.0) + Vector3(0, 1.3, 0))
	cam.make_current()
