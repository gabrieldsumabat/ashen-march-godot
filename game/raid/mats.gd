class_name Mats
extends RefCounted
## Shared materials for the raid's props, one per colour.

static var _flat := {}
static var _glow := {}
static var _mote_shape: GradientTexture2D   # the soft round a mote is drawn with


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


## A small soft glow hanging over a thing: a mote of light, seen the same from every side and
## through nothing (it is hidden by what stands before it).
static func mote(parent: Node3D, height: float, col: Color, across := 0.16) -> MeshInstance3D:
	if _mote_shape == null:
		var fades := Gradient.new()
		fades.set_color(0, Color(1, 1, 1, 1))
		fades.set_color(1, Color(1, 1, 1, 0))
		fades.add_point(0.35, Color(1, 1, 1, 0.55))
		_mote_shape = GradientTexture2D.new()
		_mote_shape.gradient = fades
		_mote_shape.fill = GradientTexture2D.FILL_RADIAL
		_mote_shape.fill_from = Vector2(0.5, 0.5)
		_mote_shape.fill_to = Vector2(1.0, 0.5)
		_mote_shape.width = 64
		_mote_shape.height = 64
	var glows := StandardMaterial3D.new()
	glows.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glows.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glows.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glows.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glows.albedo_texture = _mote_shape
	glows.albedo_color = col
	var mi := MeshInstance3D.new()
	var flat_shape := QuadMesh.new()
	flat_shape.size = Vector2.ONE * across
	mi.mesh = flat_shape
	mi.material_override = glows
	mi.position = Vector3(0, height, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A name that floats over someone, turned always to whoever looks.
static func name_tag(parent: Node3D, text: String, height: float, col: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, height, 0)
	label.font_size = 40
	label.pixel_size = 0.005
	label.outline_size = 8
	label.modulate = col
	parent.add_child(label)
	return label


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
