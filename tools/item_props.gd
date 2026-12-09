extends RefCounted
## Small models of the things you use and the things a quest wants, made only to be photographed
## for their pictures (tools/bake_item_pictures.gd): medicine, the whetstone, keys and the key
## ring, and the quest's own things. Nothing in the world shows them, so they are put together
## here from turned and squared shapes in the forge's own materials, each as it would lie on a
## table, tipped toward whoever looks at it. Food and materials keep their plain icons, to tell
## them apart at a glance. Their colours are kept deep: the tool lights its subjects for dark steel. The user (2026-12-01): "create custom icons for all of the quest and
## usable items".
##   var thing: Node3D = load("res://tools/item_props.gd").make("bandage")   # null: no model

const GEAR := "res://assets/gear/tex/"
const TIPPED := Vector3(0.75, -0.5, 0.0)    # how a thing lying on a table is turned to be seen
const STOOD := Vector3(0.18, -0.45, 0.0)    # and a thing standing up

const LINEN := Color(0.56, 0.52, 0.42)
const PARCHMENT := Color(0.55, 0.46, 0.3)
const INK := Color(0.08, 0.05, 0.035)
const WAX := Color(0.26, 0.03, 0.03)
const CLAY := Color(0.36, 0.2, 0.13)
const CORD := Color(0.3, 0.22, 0.13)
const HERB := Color(0.16, 0.26, 0.1)
const BARK := Color(0.24, 0.16, 0.1)
const STONE := Color(0.27, 0.27, 0.26)
const ENAMEL := Color(0.05, 0.1, 0.3)
const GREY_CLOTH := Color(0.25, 0.265, 0.28)
const SAFFRON := Color(0.62, 0.42, 0.06)

static var _made := {}


## The model of an item, turned to be photographed, or null for an item that has none.
static func make(id: String) -> Node3D:
	var thing := Node3D.new()
	var stood := false
	match id:
		"bandage":
			_cyl(thing, 0.03, 0.03, 0.065, Vector3.ZERO, _cloth(LINEN), Vector3(0, 0, PI / 2))
			_cyl(thing, 0.012, 0.012, 0.067, Vector3.ZERO, _cloth(LINEN.darkened(0.25)), Vector3(0, 0, PI / 2))
			_box(thing, Vector3(0.062, 0.003, 0.07), Vector3(0, -0.029, 0.045), _cloth(LINEN))
		"ligature":
			_ring(thing, 0.022, 0.04, Vector3.ZERO, _leather())
			_box(thing, Vector3(0.016, 0.006, 0.09), Vector3(0.036, 0, 0.05), _leather(), Vector3(0, 0.3, 0))
			_cyl(thing, 0.006, 0.006, 0.07, Vector3(0, 0.012, 0), _wood(), Vector3(0, 0, PI / 2))
		"salve":
			stood = true
			_cyl(thing, 0.03, 0.036, 0.05, Vector3(0, 0.025, 0), _plain(CLAY, 0.7))
			_cyl(thing, 0.034, 0.03, 0.008, Vector3(0, 0.054, 0), _plain(CLAY.darkened(0.15), 0.7))
			_ball(thing, Vector3(0.036, 0.016, 0.036), Vector3(0, 0.062, 0), _cloth(LINEN))
			_ring(thing, 0.031, 0.037, Vector3(0, 0.056, 0), _plain(CORD, 0.9))
		"poultice":
			_box(thing, Vector3(0.09, 0.022, 0.07), Vector3.ZERO, _cloth(LINEN))
			_box(thing, Vector3(0.06, 0.012, 0.074), Vector3(0, 0.008, 0), _plain(HERB, 0.95))
			_box(thing, Vector3(0.094, 0.004, 0.008), Vector3(0, 0.012, 0), _plain(CORD, 0.9))
			_box(thing, Vector3(0.008, 0.004, 0.074), Vector3(0, 0.013, 0), _plain(CORD, 0.9))
		"splint":
			for side: float in [-1.0, 1.0]:
				_box(thing, Vector3(0.024, 0.006, 0.18), Vector3(side * 0.017, 0, 0), _wood())
			for along: float in [-0.055, 0.055]:
				_box(thing, Vector3(0.066, 0.01, 0.022), Vector3(0, 0.001, along), _cloth(LINEN))
		"surgeon_roll":
			_cyl(thing, 0.03, 0.03, 0.15, Vector3.ZERO, _leather(), Vector3(0, 0, PI / 2))
			for along: float in [-0.04, 0.04]:
				_ring(thing, 0.029, 0.034, Vector3(along, 0, 0), _leather(0.6), Vector3(0, 0, PI / 2))
				_box(thing, Vector3(0.012, 0.012, 0.006), Vector3(along, 0.014, 0.03), _brass())
			_box(thing, Vector3(0.15, 0.004, 0.07), Vector3(0, -0.028, 0.06), _leather(0.85))
			for k in 4:
				_cyl(thing, 0.003, 0.002, 0.055, Vector3(-0.05 + k * 0.033, -0.022, 0.062), _steel(), Vector3(PI / 2, 0, 0))
		"willow":
			for k in 4:
				_box(thing, Vector3(0.028, 0.006, 0.13), Vector3(-0.04 + k * 0.027, k * 0.002, 0), _plain(BARK.lightened(0.08 * (k % 2)), 0.95), Vector3(0, 0.12 * (k - 1.5), 0.2))
			_box(thing, Vector3(0.12, 0.012, 0.012), Vector3(0, 0.006, 0), _plain(CORD, 0.9))
		"tincture":
			stood = true
			_cyl(thing, 0.018, 0.02, 0.05, Vector3(0, 0.025, 0), _glass())
			_cyl(thing, 0.008, 0.016, 0.014, Vector3(0, 0.057, 0), _glass())
			_cyl(thing, 0.009, 0.008, 0.016, Vector3(0, 0.07, 0), _plain(Color(0.42, 0.32, 0.2), 0.9))
			_cyl(thing, 0.0155, 0.017, 0.03, Vector3(0, 0.02, 0), _plain(Color(0.25, 0.06, 0.1), 0.4))
		"whetstone":
			_box(thing, Vector3(0.13, 0.022, 0.04), Vector3.ZERO, _plain(STONE, 1.0))
			_box(thing, Vector3(0.1, 0.004, 0.03), Vector3(0, 0.011, 0), _plain(STONE.darkened(0.2), 1.0))
			_ring(thing, 0.01, 0.016, Vector3(0.075, 0, 0), _leather(), Vector3(PI / 2, 0, 0))
		"reeve_key":
			_key(thing, _iron(), 0.085, "ring", 2)
		"undercroft_key":
			_key(thing, _plain(Color(0.3, 0.2, 0.15), 0.95, 0.4), 0.11, "ring", 3)
		"sacristy_key":
			_key(thing, _brass(), 0.08, "trefoil", 2)
		"postern_key":
			_key(thing, _steel(), 0.095, "lozenge", 3)
		"keyring":
			_ring(thing, 0.034, 0.04, Vector3.ZERO, _iron())
			for k in 3:
				var hung := Node3D.new()
				hung.position = Vector3(-0.022 + k * 0.022, 0.0, 0.036)
				hung.rotation = Vector3(0, PI / 2 + (k - 1) * 0.35, 0)
				thing.add_child(hung)
				_key(hung, [_iron(), _brass(), _steel()][k], 0.06, "ring", 2, Vector3(0.03, 0, 0))
		"tithe_ledger":
			stood = true
			_box(thing, Vector3(0.15, 0.21, 0.04), Vector3.ZERO, _leather())
			_box(thing, Vector3(0.14, 0.198, 0.032), Vector3(0.006, 0, 0), _plain(PARCHMENT, 0.9))
			for up: float in [-0.06, 0.0, 0.06]:
				_box(thing, Vector3(0.012, 0.012, 0.044), Vector3(-0.07, up, 0), _leather(0.6))
			_box(thing, Vector3(0.03, 0.024, 0.008), Vector3(0.062, 0, 0.022), _brass())
			_box(thing, Vector3(0.07, 0.07, 0.004), Vector3(0, 0.02, 0.021), _leather(0.7), Vector3(0, 0, PI / 4))
		"company_colours":
			stood = true
			_cyl(thing, 0.008, 0.008, 0.36, Vector3(0, 0.1, 0), _wood(), Vector3(0, 0, PI / 2))
			for end: float in [-1.0, 1.0]:
				_ball(thing, Vector3.ONE * 0.013, Vector3(end * 0.18, 0.1, 0), _brass())
			_box(thing, Vector3(0.3, 0.17, 0.006), Vector3(0, 0.012, 0), _cloth(GREY_CLOTH))
			_box(thing, Vector3(0.3, 0.03, 0.008), Vector3(0, 0.03, 0), _cloth(GREY_CLOTH.lightened(0.5)))
			for k in 6:
				_box(thing, Vector3(0.036, 0.04, 0.006), Vector3(-0.125 + k * 0.05, -0.09, 0), _cloth(GREY_CLOTH.darkened(0.2)))
			_box(thing, Vector3(0.05, 0.05, 0.009), Vector3(0, -0.02, 0), _cloth(GREY_CLOTH.darkened(0.45)), Vector3(0, 0, PI / 4))
		"gilded_casket":
			stood = true
			_box(thing, Vector3(0.22, 0.09, 0.12), Vector3(0, 0.055, 0), _brass())
			_cyl(thing, 0.06, 0.06, 0.22, Vector3(0, 0.1, 0), _brass(), Vector3(0, 0, PI / 2))
			for along: float in [-0.08, 0.08]:
				_cyl(thing, 0.062, 0.062, 0.02, Vector3(along, 0.1, 0), _plain(ENAMEL, 0.35), Vector3(0, 0, PI / 2))
				_box(thing, Vector3(0.02, 0.092, 0.124), Vector3(along, 0.055, 0), _plain(ENAMEL, 0.35))
			_cyl(thing, 0.022, 0.022, 0.006, Vector3(0, 0.07, 0.062), _plain(Color(0.6, 0.59, 0.56), 0.6), Vector3(PI / 2, 0, 0))
			_box(thing, Vector3(0.016, 0.03, 0.01), Vector3(0, 0.1, 0.06), _iron())
			for x: float in [-0.095, 0.095]:
				for z: float in [-0.045, 0.045]:
					_ball(thing, Vector3.ONE * 0.012, Vector3(x, 0.008, z), _brass())
		"emir_standard":
			stood = true
			_cyl(thing, 0.008, 0.008, 0.44, Vector3(-0.1, 0.02, 0), _wood())
			_ball(thing, Vector3(0.014, 0.034, 0.014), Vector3(-0.1, 0.255, 0), _brass())
			_box(thing, Vector3(0.2, 0.26, 0.006), Vector3(0.006, 0.09, 0), _cloth(SAFFRON))
			for up: float in [0.17, 0.01]:
				_box(thing, Vector3(0.2, 0.014, 0.008), Vector3(0.006, up, 0), _cloth(INK))
			for k in 5:
				_box(thing, Vector3(0.022 + (k % 2) * 0.012, 0.036, 0.008), Vector3(-0.066 + k * 0.036, 0.09, 0), _cloth(INK), Vector3(0, 0, 0.5 - (k % 3) * 0.45))
			for k in 4:
				_box(thing, Vector3(0.036, 0.05, 0.006), Vector3(-0.07 + k * 0.05, -0.062, 0), _cloth(SAFFRON.darkened(0.25)))
		"abbey_keys":
			_ring(thing, 0.04, 0.046, Vector3.ZERO, _iron())
			for k in 5:
				var hung := Node3D.new()
				hung.position = Vector3(-0.034 + k * 0.017, 0.0, 0.04)
				hung.rotation = Vector3(0, PI / 2 + (k - 2) * 0.24, 0)
				thing.add_child(hung)
				_key(hung, _iron(), 0.05 + (k % 3) * 0.012, ["ring", "trefoil", "lozenge"][k % 3], 2 + k % 2, Vector3(0.03, 0, 0))
		"sacristans_book":
			stood = true
			_box(thing, Vector3(0.14, 0.2, 0.05), Vector3.ZERO, _plain(Color(0.2, 0.05, 0.05), 0.7))
			_box(thing, Vector3(0.13, 0.188, 0.042), Vector3(0.006, 0, 0), _plain(PARCHMENT, 0.9))
			for up: float in [-0.07, 0.07]:
				_box(thing, Vector3(0.146, 0.012, 0.054), Vector3(0, up, 0), _brass())
			_box(thing, Vector3(0.012, 0.1, 0.006), Vector3(0, 0, 0.027), _brass())
			_box(thing, Vector3(0.06, 0.012, 0.006), Vector3(0, 0.02, 0.027), _brass())
			_box(thing, Vector3(0.012, 0.03, 0.012), Vector3(0.064, 0, 0.02), _brass())
		"tom_seal":
			_cyl(thing, 0.036, 0.04, 0.01, Vector3.ZERO, _plain(WAX, 0.45))
			_ring(thing, 0.026, 0.032, Vector3(0, 0.006, 0), _plain(WAX.lightened(0.08), 0.45))
			_box(thing, Vector3(0.03, 0.004, 0.007), Vector3(0, 0.007, -0.01), _plain(WAX.darkened(0.3), 0.45))
			_box(thing, Vector3(0.007, 0.004, 0.03), Vector3(0, 0.007, 0.004), _plain(WAX.darkened(0.3), 0.45))
			for side: float in [-1.0, 1.0]:
				_box(thing, Vector3(0.022, 0.002, 0.09), Vector3(side * 0.016, -0.004, 0.07), _cloth(Color(0.08, 0.07, 0.07)), Vector3(0, side * 0.25, 0))
		"route_map":
			_cyl(thing, 0.018, 0.018, 0.15, Vector3(0, 0, -0.05), _plain(PARCHMENT, 0.9), Vector3(0, 0, PI / 2))
			_box(thing, Vector3(0.15, 0.003, 0.11), Vector3(0, -0.016, 0.012), _plain(PARCHMENT, 0.9))
			_ring(thing, 0.018, 0.022, Vector3(0.03, 0, -0.05), _plain(WAX, 0.6), Vector3(0, 0, PI / 2))
			for k in 3:
				_box(thing, Vector3(0.1 - k * 0.02, 0.001, 0.004), Vector3(-0.01 + k * 0.01, -0.014, -0.012 + k * 0.022), _plain(INK, 0.9), Vector3(0, 0.25 - k * 0.3, 0))
			_box(thing, Vector3(0.014, 0.001, 0.014), Vector3(0.045, -0.014, 0.04), _plain(WAX, 0.7), Vector3(0, PI / 4, 0))
		_:
			thing.free()
			return null
	thing.rotation = STOOD if stood else TIPPED
	return thing


## A key lying along x: its bow (a ring, a trefoil or a lozenge) at one end, its bit and teeth at
## the other.
static func _key(to: Node3D, metal: Material, long: float, bow: String, teeth: int, at := Vector3.ZERO) -> void:
	_cyl(to, 0.0045, 0.0045, long, at + Vector3(long * 0.5, 0, 0), metal, Vector3(0, 0, PI / 2), 10)
	match bow:
		"trefoil":
			for turn: float in [0.0, TAU / 3.0, TAU * 2.0 / 3.0]:
				_ring(to, 0.006, 0.012, at + Vector3(-0.012, 0, 0) + Vector3(-cos(turn), 0, sin(turn)) * 0.011, metal)
		"lozenge":
			for side: float in [-1.0, 1.0]:
				_box(to, Vector3(0.03, 0.006, 0.006), at + Vector3(-0.011, 0, side * 0.0105), metal, Vector3(0, side * PI / 4, 0))
				_box(to, Vector3(0.03, 0.006, 0.006), at + Vector3(-0.032, 0, side * 0.0105), metal, Vector3(0, -side * PI / 4, 0))
		_:
			_ring(to, 0.012, 0.02, at + Vector3(-0.018, 0, 0), metal)
	_cyl(to, 0.007, 0.007, 0.006, at + Vector3(0.004, 0, 0), metal, Vector3(0, 0, PI / 2), 10)
	for tooth in teeth:
		_box(to, Vector3(0.007, 0.005, 0.014 + 0.004 * (tooth % 2)), at + Vector3(long - 0.006 - tooth * 0.011, 0, 0.01 + 0.002 * (tooth % 2)), metal)


static func _box(to: Node3D, size: Vector3, at: Vector3, of: Material, turn := Vector3.ZERO) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	_add(to, shape, at, of, turn)


static func _cyl(to: Node3D, top: float, bottom: float, tall: float, at: Vector3, of: Material, turn := Vector3.ZERO, sides := 24) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = tall
	shape.radial_segments = sides
	_add(to, shape, at, of, turn)


static func _ball(to: Node3D, radii: Vector3, at: Vector3, of: Material) -> void:
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 20
	shape.rings = 10
	_add(to, shape, at, of, Vector3.ZERO).scale = radii


static func _ring(to: Node3D, inner: float, outer: float, at: Vector3, of: Material, turn := Vector3.ZERO) -> void:
	var shape := TorusMesh.new()
	shape.inner_radius = inner
	shape.outer_radius = outer
	shape.rings = 28
	shape.ring_segments = 10
	_add(to, shape, at, of, turn)


static func _add(to: Node3D, shape: Mesh, at: Vector3, of: Material, turn: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.position = at
	part.rotation = turn
	part.set_surface_override_material(0, of)
	to.add_child(part)
	return part


static func _plain(colour: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	return _material("plain %s %s %s" % [colour.to_html(), rough, metal], colour, "", "", rough, metal)


static func _cloth(colour: Color) -> StandardMaterial3D:
	return _material("cloth " + colour.to_html(), colour, "", GEAR + "grain_n.png", 0.95, 0.0)


static func _leather(shade := 1.0) -> StandardMaterial3D:
	return _material("leather %s" % shade, Color(shade, shade, shade), GEAR + "leather.png", GEAR + "leather_n.png", 0.75, 0.0)


static func _wood() -> StandardMaterial3D:
	return _material("wood", Color(0.6, 0.6, 0.6), GEAR + "wood.png", GEAR + "grain_n.png", 0.85, 0.0)


static func _iron() -> StandardMaterial3D:
	return _material("iron", Color.WHITE, GEAR + "iron.png", GEAR + "iron_n.png", 0.6, 0.7)


static func _steel() -> StandardMaterial3D:
	return _material("steel", Color.WHITE, GEAR + "steel.png", GEAR + "steel_n.png", 0.4, 0.85)


static func _brass() -> StandardMaterial3D:
	return _material("brass", Color(0.8, 0.74, 0.6), GEAR + "brass.png", GEAR + "brass_n.png", 0.38, 0.85)


static func _glass() -> StandardMaterial3D:
	var glass := _material("glass", Color(0.35, 0.5, 0.36, 0.55), "", "", 0.12, 0.0)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return glass


static func _material(key: String, colour: Color, texture: String, normal: String, rough: float, metal: float) -> StandardMaterial3D:
	if not _made.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = colour
		if texture != "" and ResourceLoader.exists(texture):
			made.albedo_texture = load(texture)
		if normal != "" and ResourceLoader.exists(normal):
			made.normal_enabled = true
			made.normal_texture = load(normal)
		made.roughness = rough
		made.metallic = metal
		made.uv1_scale = Vector3(2, 2, 2)
		_made[key] = made
	return _made[key]
