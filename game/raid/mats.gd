class_name Mats
extends RefCounted
## Shared materials for the raid's props, one per colour.

static var _flat := {}
static var _glow := {}


static func flat(col: Color) -> StandardMaterial3D:
	var key := col.to_html()
	if not _flat.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.92
		_flat[key] = m
	return _flat[key]


## Unshaded and bright: markers that must read through fog and dark.
static func glow(col: Color, alpha := 1.0) -> StandardMaterial3D:
	var key := col.to_html() + str(alpha)
	if not _glow.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(col, alpha)
		if alpha < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.6
		_glow[key] = m
	return _glow[key]


static func box(size: Vector3, col: Color, at: Vector3, parent: Node3D, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = flat(col)
	mi.position = at
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


## A small floating diamond over something you can use, in the colour of what it offers.
static func pip(parent: Node3D, height: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.14, 0.14)
	mi.mesh = bm
	mi.material_override = glow(col)
	mi.position = Vector3(0, height, 0)
	mi.rotation_degrees = Vector3(45, 0, 45)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
