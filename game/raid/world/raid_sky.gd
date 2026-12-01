class_name RaidSky
extends Node
## The raid's sky and air, moved through the raid as the light fails (RaidState.sky). You go up at
## dusk to scavenge, so a raid begins in the blue hour, the sun already down: cold blue shadow
## everywhere, a last glow along the horizon, and fires and lit doorways the things you steer by.
## From there it falls to night, the weather dimming and fogging it. The user chose this of four
## looks shown (2026-12-01): "more shadowy and dark to represent the theme of the player going up
## at dusk to scavenge".
##
## The one light in the sky is what is left of it after sunset and then the moon, high in the
## south-west so the faces you see coming in from the south are lit. The shadows are filled with
## shade (a colour of their own), not with the sky's own light: a sky this dark lights nothing.
## flames: how much brighter a fire burns to the eye as the dark comes down.

const SUN_YAW := -59.0
const SKY := {
	"dusk": {"top": Color(0.06, 0.09, 0.18), "horizon": Color(0.4, 0.32, 0.36), "haze": Color(0.14, 0.16, 0.22), "sun": Color(0.55, 0.62, 0.85), "energy": 0.8, "pitch": -30.0,
		"fog": 0.012, "shade": Color(0.22, 0.28, 0.45), "ambient": 0.9, "exposure": 1.25, "saturation": 0.8, "contrast": 1.1, "flames": 1.6},
	"night": {"top": Color(0.012, 0.018, 0.045), "horizon": Color(0.07, 0.075, 0.12), "haze": Color(0.045, 0.055, 0.085), "sun": Color(0.5, 0.6, 0.9), "energy": 0.3, "pitch": -42.0,
		"fog": 0.016, "shade": Color(0.15, 0.2, 0.37), "ambient": 0.4, "exposure": 1.2, "saturation": 0.7, "contrast": 1.12, "flames": 2.0},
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
	s.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	s.env.tonemap_mode = Environment.TONE_MAPPER_ACES
	s.env.glow_enabled = true
	s.env.glow_intensity = 0.7
	s.env.glow_bloom = 0.08
	s.env.ssao_enabled = true
	s.env.ssao_intensity = 2.2
	s.env.volumetric_fog_enabled = true
	s.env.volumetric_fog_albedo = Color(0.5, 0.54, 0.54)
	s.env.volumetric_fog_anisotropy = 0.7
	s.env.volumetric_fog_length = 140.0
	s.env.fog_enabled = true
	s.env.fog_density = 0.006
	s.env.fog_aerial_perspective = 0.6
	s.env.fog_sky_affect = 0.3
	s.env.adjustment_enabled = true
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


## Sets the sky for this moment of the raid (RaidState.sky). Returns the colour of the haze, which
## the world's distant ground fades into.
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
	env.ambient_light_color = (a.shade as Color).lerp(b.shade, t)
	env.ambient_light_energy = lerpf(a.ambient, b.ambient, t)
	env.tonemap_exposure = lerpf(a.exposure, b.exposure, t)
	env.adjustment_saturation = lerpf(a.saturation, b.saturation, t)
	env.adjustment_contrast = lerpf(a.contrast, b.contrast, t)
	env.fog_light_color = (a.haze as Color).lerp(b.haze, t)
	Flame.in_the_dark = lerpf(a.flames, b.flames, t)
	return env.fog_light_color
