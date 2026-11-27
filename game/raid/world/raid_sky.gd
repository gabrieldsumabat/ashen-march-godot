class_name RaidSky
extends Node
## The raid's sky, sun and air, moved through the raid as the light fails (RaidState.sky): day
## until halfway, dusk by two-thirds, near-night at the end, dimmed and fogged by the day's weather.
## The sun stands in the south-west, as in the browser version, so the faces you see coming in from
## the south are lit.

const SUN_YAW := -59.0
const SKY := {
	"day": {"top": Color(0.3, 0.4, 0.52), "horizon": Color(0.6, 0.63, 0.62), "sun": Color(1.0, 0.9, 0.76), "energy": 1.05, "pitch": -30.0, "fog": 0.009, "ambient": 0.5},
	"dusk": {"top": Color(0.2, 0.25, 0.38), "horizon": Color(0.95, 0.6, 0.38), "sun": Color(1.0, 0.66, 0.4), "energy": 1.5, "pitch": -11.0, "fog": 0.022, "ambient": 0.45},
	"night": {"top": Color(0.03, 0.04, 0.07), "horizon": Color(0.12, 0.1, 0.14), "sun": Color(0.55, 0.65, 0.95), "energy": 0.2, "pitch": -30.0, "fog": 0.03, "ambient": 0.22},
}

var env: Environment
var sun: DirectionalLight3D
var sky_mat: ProceduralSkyMaterial
var weather := "clear"


## Adds the sky, its environment and the sun to the scene.
static func build(parent: Node3D, weather_kind: String) -> RaidSky:
	var s := RaidSky.new()
	s.weather = weather_kind
	parent.add_child(s)
	s.sky_mat = ProceduralSkyMaterial.new()
	s.sky_mat.sun_angle_max = 25.0
	var sky := Sky.new()
	sky.sky_material = s.sky_mat
	s.env = Environment.new()
	s.env.background_mode = Environment.BG_SKY
	s.env.sky = sky
	s.env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	s.env.tonemap_mode = Environment.TONE_MAPPER_ACES
	s.env.tonemap_exposure = 1.35
	s.env.glow_enabled = true
	s.env.glow_intensity = 0.7
	s.env.glow_bloom = 0.08
	s.env.ssao_enabled = true
	s.env.ssao_intensity = 1.2
	s.env.volumetric_fog_enabled = true
	s.env.volumetric_fog_albedo = Color(0.5, 0.54, 0.54)
	s.env.volumetric_fog_anisotropy = 0.7
	s.env.volumetric_fog_length = 140.0
	s.env.fog_enabled = true
	s.env.fog_density = 0.006
	s.env.fog_aerial_perspective = 0.6
	s.env.fog_sky_affect = 0.3
	s.env.adjustment_enabled = true
	s.env.adjustment_saturation = 0.85
	s.env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = s.env
	parent.add_child(we)
	s.sun = DirectionalLight3D.new()
	s.sun.shadow_enabled = true
	s.sun.directional_shadow_max_distance = 70.0
	s.sun.light_volumetric_fog_energy = 1.6
	s.sun.rotation_degrees = Vector3(-42, SUN_YAW, 0)
	parent.add_child(s.sun)
	return s


## Sets the sky for this moment of the raid (RaidState.sky). Returns the horizon's colour, which the
## world's distant ground fades into.
func apply(at: Dictionary) -> Color:
	var a: Dictionary = SKY[at.from]
	var b: Dictionary = SKY[at.to]
	var t := float(at.t)
	var wx: Dictionary = Weather.KINDS[weather]
	var cover := float(wx.cover)
	sky_mat.sky_horizon_color = (a.horizon as Color).lerp(b.horizon, t)
	sky_mat.sky_top_color = (a.top as Color).lerp(b.top, t).lerp(sky_mat.sky_horizon_color * 0.8, cover * 0.85)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color * 0.55
	sky_mat.ground_bottom_color = sky_mat.ground_horizon_color * 0.5
	sun.light_color = (a.sun as Color).lerp(b.sun, t)
	sun.light_energy = lerpf(a.energy, b.energy, t) * float(wx.sun)
	sun.rotation_degrees.x = lerpf(a.pitch, b.pitch, t)
	env.volumetric_fog_density = lerpf(a.fog, b.fog, t) * float(wx.fog)
	env.ambient_light_energy = lerpf(a.ambient, b.ambient, t) * float(wx.sky_light)
	env.fog_light_color = sky_mat.sky_horizon_color
	return sky_mat.sky_horizon_color
