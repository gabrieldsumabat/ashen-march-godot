class_name RaidSky
extends Node
## The raid's sky and air, moved through the raid as the light fails (RaidState.sky). You go up at
## dusk to scavenge, so a raid begins in the blue hour, the sun already down: cold blue shadow
## everywhere, a last glow along the horizon, and fires and lit doorways the things you steer by.
## From there it falls to night, the weather dimming and fogging it. It was darkened again the same
## day, to outlines by night (the shapes of things against a paler sky, with no colour and no
## detail to read: "I still want to see the outline of stuff but not be able to read details
## without a torch"): "The raids should be darker with more reliance on
## the torches for light. I want a sense of the player creeping around at night." What you see by
## is fire: a torch, yours or theirs (Torch), a hearth, a lit doorway. The user chose this of four
## looks shown (2026-12-01): "more shadowy and dark to represent the theme of the player going up
## at dusk to scavenge".
##
## The one light in the sky is what is left of it after sunset and then the moon, high in the
## south-west so the faces you see coming in from the south are lit. The shadows are filled with
## shade (a colour of their own), not with the sky's own light: a sky this dark lights nothing.
## flames: how much brighter a fire burns to the eye as the dark comes down.

const SUN_YAW := -59.0
const SKY := {
	"dusk": {"top": Color(0.07, 0.1, 0.19), "horizon": Color(0.42, 0.34, 0.37), "haze": Color(0.13, 0.15, 0.21), "sun": Color(0.55, 0.62, 0.85), "energy": 0.85, "pitch": -30.0,
		"fog": 0.012, "shade": Color(0.22, 0.28, 0.45), "ambient": 1.15, "exposure": 1.32, "saturation": 0.8, "contrast": 1.1, "flames": 1.6},
	"night": {"top": Color(0.07, 0.095, 0.17), "horizon": Color(0.24, 0.27, 0.38), "haze": Color(0.06, 0.07, 0.11), "sun": Color(0.5, 0.6, 0.9), "energy": 0.16, "pitch": -42.0,
		"fog": 0.016, "shade": Color(0.15, 0.2, 0.36), "ambient": 0.42, "exposure": 1.2, "saturation": 0.6, "contrast": 1.05, "flames": 2.4},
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
	s.env.glow_intensity = 0.5   # enough to warm the air round a fire, not enough to make a lamp of it
	s.env.glow_bloom = 0.03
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
	s.env.volumetric_fog_sky_affect = 0.25   # the sky stays paler than what stands against it: by night that is all you see things by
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
