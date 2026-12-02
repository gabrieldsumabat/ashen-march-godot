class_name WorldHorizon
extends RefCounted
## Two ridges of far hills beyond the trees, long-backed and low, coloured like the haze so they
## give a horizon.

const FIRST_RING := 140.0       # metres beyond the map's edge
const RING_GAP := 120.0
const RIDGE_DEPTH := 60.0
const SEGMENTS := 360
const FOOT := -3.0
const BASE_HEIGHT := 24.0
const RIDGE_HEIGHT := 34.0
const RING_STEEPEN := 0.8
const FAR_SHADE := 0.97
const NEAR_SHADE := 0.8
const FOOT_TINT := Vector3(0.93, 0.96, 0.9)
const FALLBACK_COLOUR := Color(0.5, 0.52, 0.52)
const HORIZON_DARKEN := 0.62

var hills: MeshInstance3D
var world: TileWorld


func _init(owner_world: TileWorld) -> void:
	world = owner_world


func raise() -> void:
	var g := MeshKit.Geo.new()
	var r0 := world.layout.half_size() + FIRST_RING
	for ring in 2:
		var k := FAR_SHADE if ring == 1 else NEAR_SHADE
		for i in SEGMENTS + 1:
			var a := TAU * i / SEGMENTS
			var r := r0 + ring * RING_GAP
			var kk := 1.0 + ring * RING_STEEPEN
			var top := BASE_HEIGHT + RIDGE_HEIGHT * kk * (0.5 + 0.5 * sin(a * 3.0 + kk * 9.0)) * (0.6 + 0.4 * sin(a * 7.0 + kk * 4.0)) + 5.0 * sin(a * 13.0 + kk) + 1.5 * sin(a * 29.0 + kk * 3.0)
			g.vertex(Vector3(cos(a) * r, FOOT, sin(a) * r), Vector3.UP, Vector2.ZERO, Color(k * FOOT_TINT.x, k * FOOT_TINT.y, k * FOOT_TINT.z))
			g.vertex(Vector3(cos(a) * (r + RIDGE_DEPTH), top, sin(a) * (r + RIDGE_DEPTH)), Vector3.UP, Vector2.ZERO, Color(k, k, k))
		var base := ring * (SEGMENTS + 1) * 2
		for i in SEGMENTS:
			var v0 := base + i * 2
			g.tri(v0, v0 + 1, v0 + 2)
			g.tri(v0 + 2, v0 + 1, v0 + 3)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.albedo_color = FALLBACK_COLOUR
	hills = MeshInstance3D.new()
	hills.mesh = g.commit(false)
	hills.material_override = m
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.scene.add_child(hills)


## The hills take the colour of the horizon, a shade darker.
func tint(col: Color) -> void:
	if hills:
		(hills.material_override as StandardMaterial3D).albedo_color = col * HORIZON_DARKEN
