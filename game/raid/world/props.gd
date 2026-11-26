class_name Props
extends RefCounted
## The things that stand about a map, as the browser version drew them: chests and crates, the
## well and the gallows, carts, stalls, tents, graves, hay, fires. Static ones go into a Batch;
## barrels, crates and tables are the Poly Haven models, placed as their own meshes.

const WOOD := 0x3c2c1c
const STONE := 0x6a6862
const IRON := 0x4b4f54

static var _wood := {}
static var _cloth := {}


static func wood(hex: int) -> StandardMaterial3D:
	if not _wood.has(hex):
		var m := StandardMaterial3D.new()
		m.albedo_texture = WorldTex.poly("weathered_planks_diff")
		m.albedo_color = _scaled(hex, 2.1)
		m.roughness = 0.92
		_wood[hex] = m
	return _wood[hex]


static func cloth(hex: int) -> StandardMaterial3D:
	if not _cloth.has(hex):
		var m := StandardMaterial3D.new()
		m.albedo_texture = WorldTex.poly("rough_linen_diff")
		m.albedo_color = _scaled(hex, 1.6)
		m.roughness = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cloth[hex] = m
	return _cloth[hex]


static func flat(hex: int) -> StandardMaterial3D:
	return Mats.flat(Color.hex(hex << 8 | 0xff))


static func iron() -> StandardMaterial3D:
	return WorldTex.surface("iron")


static func stone() -> ShaderMaterial:
	return WorldTex.wall("well")


## A photographed model set down at xf, darkened from clean and new to years in the wet.
static func model(parent: Node3D, name: String, scale: float, tone: Color, xf: Transform3D) -> void:
	var key := "%s_%s" % [name, tone.to_html()]
	var meshes := WorldTex.model_meshes(name)
	for mesh_name in meshes:
		var mesh: Mesh = meshes[mesh_name]
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.transform = xf * Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3.ZERO)
		mi.material_override = _model_material(key, mesh, tone)
		parent.add_child(mi)


static var _model_mats := {}


static func _model_material(key: String, mesh: Mesh, tone: Color) -> Material:
	if not _model_mats.has(key):
		var src := mesh.surface_get_material(0) as StandardMaterial3D
		var m: StandardMaterial3D = src.duplicate() if src else StandardMaterial3D.new()
		m.albedo_color = tone
		m.roughness = 0.9
		_model_mats[key] = m
	return _model_mats[key]


## Adds a prop of the given kind at xf. fires collects [position, size] for flames.
static func add(parent: Node3D, b: MeshKit.Batch, kind: String, xf: Transform3D, rng: RandomNumberGenerator, fires: Array) -> void:
	match kind:
		"chest":
			_box(b, xf, Vector3(0.85, 0.45, 0.5), wood(0x4a3320), Vector3(0, 0.225, 0))
			_cyl(b, xf, 0.25, 0.25, 0.86, wood(0x3c2a1c), Vector3(0, 0.45, 0), Vector3(0, 0, PI / 2))
			for x in [-0.28, 0.28]:
				_box(b, xf, Vector3(0.06, 0.62, 0.54), iron(), Vector3(x, 0.3, 0))
			_box(b, xf, Vector3(0.08, 0.1, 0.03), flat(0x8d9399), Vector3(0, 0.4, 0.27))
			_box(b, xf, Vector3(0.9, 0.04, 0.54), iron(), Vector3(0, 0.02, 0))
		"coffer":
			_box(b, xf, Vector3(0.7, 0.42, 0.46), wood(0x2a2018), Vector3(0, 0.21, 0))
			_box(b, xf, Vector3(0.74, 0.08, 0.5), iron(), Vector3(0, 0.44, 0))
			for x in [-0.25, 0.0, 0.25]:
				_box(b, xf, Vector3(0.05, 0.46, 0.5), iron(), Vector3(x, 0.23, 0))
			_box(b, xf, Vector3(0.1, 0.12, 0.04), flat(0x8d9399), Vector3(0, 0.3, 0.25))
		"crate":
			model(parent, "wooden_crate_01", 1.45, Color(0.56, 0.5, 0.44), xf)
		"armoury":
			_box(b, xf, Vector3(1.5, 0.42, 0.5), wood(0x4a3822), Vector3(0, 0.21, 0))
			_box(b, xf, Vector3(1.54, 0.07, 0.54), wood(0x2a2018), Vector3(0, 0.45, 0))
			for x in [-0.6, 0.0, 0.6]:
				_box(b, xf, Vector3(0.06, 0.46, 0.56), iron(), Vector3(x, 0.23, 0))
		"toolbox":
			_box(b, xf, Vector3(0.7, 0.3, 0.36), wood(0x4a3822), Vector3(0, 0.15, 0))
			_box(b, xf, Vector3(0.6, 0.04, 0.04), wood(WOOD), Vector3(0, 0.44, 0))
			_box(b, xf, Vector3(0.04, 0.16, 0.04), wood(WOOD), Vector3(-0.28, 0.37, 0))
			_box(b, xf, Vector3(0.04, 0.16, 0.04), wood(WOOD), Vector3(0.28, 0.37, 0))
			_box(b, xf, Vector3(0.3, 0.04, 0.06), flat(0x8d9399), Vector3(0.1, 0.32, 0.05))
		"sack":
			_ball(b, xf, 0.36, cloth(0x8f7e5c), Vector3(0, 0.27, 0), Vector3(1, 0.8, 1))
			_box(b, xf, Vector3(0.1, 0.14, 0.1), cloth(0x6f6146), Vector3(0, 0.58, 0))
			_ball(b, xf, 0.3, cloth(0x7f7052), Vector3(0.42, 0.16, 0.15), Vector3(1.2, 0.55, 1))
		"barrel":
			model(parent, "wine_barrel_01", 1.0, Color(0.5, 0.45, 0.41), xf)
		"rack":
			_box(b, xf, Vector3(0.08, 1.3, 0.08), wood(WOOD), Vector3(-0.6, 0.65, 0))
			_box(b, xf, Vector3(0.08, 1.3, 0.08), wood(WOOD), Vector3(0.6, 0.65, 0))
			_box(b, xf, Vector3(1.3, 0.07, 0.07), wood(WOOD), Vector3(0, 1.15, 0))
			_box(b, xf, Vector3(1.3, 0.07, 0.07), wood(WOOD), Vector3(0, 0.3, 0))
			for i in [-1, 0, 1]:
				_box(b, xf, Vector3(0.04, 1.25, 0.04), wood(0x6b4a2b) if i != 0 else iron(), Vector3(i * 0.3, 0.62, 0.1), Vector3(-0.2, 0, 0))
		"desk":
			_box(b, xf, Vector3(1, 0.06, 0.6), wood(0x4a3320), Vector3(0, 0.82, 0), Vector3(0.12, 0, 0))
			for p in [Vector2(-0.44, -0.25), Vector2(0.44, -0.25), Vector2(-0.44, 0.25), Vector2(0.44, 0.25)]:
				_box(b, xf, Vector3(0.06, 0.8, 0.06), wood(WOOD), Vector3(p.x, 0.4, p.y))
			_box(b, xf, Vector3(0.3, 0.02, 0.22), flat(0xd8cfae), Vector3(0.1, 0.87, 0), Vector3(0.12, 0, 0))
			_box(b, xf, Vector3(0.9, 0.5, 0.04), wood(0x3a2a1c), Vector3(0, 0.5, -0.28))
		"medchest":
			_box(b, xf, Vector3(0.7, 0.4, 0.42), wood(0x8a8068), Vector3(0, 0.2, 0))
			_box(b, xf, Vector3(0.72, 0.06, 0.44), wood(0x6a6250), Vector3(0, 0.43, 0))
			_box(b, xf, Vector3(0.2, 0.06, 0.01), flat(0x7a1c14), Vector3(0, 0.22, 0.215))
			_box(b, xf, Vector3(0.06, 0.2, 0.01), flat(0x7a1c14), Vector3(0, 0.22, 0.215))
		"altar":
			_box(b, xf, Vector3(1.5, 0.95, 0.7), stone(), Vector3(0, 0.475, 0))
			_box(b, xf, Vector3(1.6, 0.04, 0.8), cloth(0x8a2a2a), Vector3(0, 0.97, 0))
			for x in [-0.5, 0.5]:
				_cyl(b, xf, 0.03, 0.05, 0.3, flat(0xb89a3e), Vector3(x, 1.14, 0), Vector3.ZERO, 6)
			_box(b, xf, Vector3(0.06, 0.4, 0.04), flat(0xb89a3e), Vector3(0, 1.2, 0))
			_box(b, xf, Vector3(0.24, 0.05, 0.04), flat(0xb89a3e), Vector3(0, 1.28, 0))
		"cache":
			_ball(b, xf, 0.5, flat(0x4a3c28), Vector3(0, 0.02, 0), Vector3(1.2, 0.28, 1))
			_box(b, xf, Vector3(0.5, 0.03, 0.06), wood(WOOD), Vector3(0.3, 0.2, 0.1), Vector3(0, 0.6, 0))
		"courier":
			_box(b, xf, Vector3(0.42, 0.2, 1.5), cloth(0x4a3a2c), Vector3(0, 0.1, 0))
			_ball(b, xf, 0.1, flat(0xa08468), Vector3(0, 0.13, -0.86))
			_box(b, xf, Vector3(0.4, 0.26, 0.3), WorldTex.surface("leather"), Vector3(0.34, 0.13, 0.1))
			_box(b, xf, Vector3(0.5, 0.03, 0.9), flat(0x2a1512), Vector3(0, 0.02, 0.1))
		"remains":
			_box(b, xf, Vector3(0.5, 0.04, 0.9), flat(0x2a1512), Vector3(0, 0.02, 0))
			_ball(b, xf, 0.09, flat(0xb8b09a), Vector3(0, 0.09, -0.5))
			for i in 5:
				_box(b, xf, Vector3(0.4, 0.04, 0.05), flat(0xb8b09a), Vector3(rng.randf_range(-0.1, 0.1), 0.05, -0.25 + i * 0.14))
		"woodpile":
			for i in 6:
				_cyl(b, xf, 0.09, 0.09, 1.1, wood(0x5a4026 if i % 2 else 0x6b4a2b), Vector3(0, 0.09 + (0.17 if i > 2 else 0.0), (i % 3 - 1) * 0.19 + (0.09 if i > 2 else 0.0)), Vector3(0, 0, PI / 2), 7)
		"herbpatch":
			for i in 7:
				var a := i * 0.9
				var r := 0.1 + (i % 3) * 0.14
				_cyl(b, xf, 0.0, 0.05, 0.32, flat(0x4f6a34), Vector3(cos(a) * r, 0.16, sin(a) * r), Vector3.ZERO, 4)
				_ball(b, xf, 0.035, flat(0xd8d4c0), Vector3(cos(a) * r, 0.33, sin(a) * r))
		"cartwreck":
			_box(b, xf, Vector3(1.8, 0.1, 1.0), wood(0x5a4026), Vector3(0, 0.3, 0), Vector3(0, 0, 0.2))
			_box(b, xf, Vector3(1.8, 0.3, 0.06), wood(0x4a3822), Vector3(0, 0.45, 0.5), Vector3(0, 0, 0.2))
			_cyl(b, xf, 0.45, 0.45, 0.08, wood(0x33271c), Vector3(0.4, 0.05, 0.9), Vector3(PI / 2 - 0.1, 0, 0), 12)
		"well":
			_cyl(b, xf, 0.95, 1.0, 0.8, stone(), Vector3(0, 0.4, 0), Vector3.ZERO, 14)
			_cyl(b, xf, 0.75, 0.75, 0.82, flat(0x0c0c0c), Vector3(0, 0.41, 0), Vector3.ZERO, 14)
			_box(b, xf, Vector3(0.14, 2, 0.14), wood(WOOD), Vector3(-0.9, 1, 0))
			_box(b, xf, Vector3(0.14, 2, 0.14), wood(WOOD), Vector3(0.9, 1, 0))
			_box(b, xf, Vector3(2.1, 0.12, 0.12), wood(WOOD), Vector3(0, 1.95, 0))
			_box(b, xf, Vector3(0.02, 0.9, 0.02), flat(0xa08a58), Vector3(0, 1.45, 0))
			_cyl(b, xf, 0.14, 0.11, 0.22, wood(0x4a3822), Vector3(0, 0.95, 0), Vector3.ZERO, 8)
		"gallows":
			_box(b, xf, Vector3(2.2, 0.25, 1.6), wood(WOOD), Vector3(0, 0.125, 0))
			_box(b, xf, Vector3(0.16, 3.4, 0.16), wood(WOOD), Vector3(-0.9, 1.7, 0))
			_box(b, xf, Vector3(1.9, 0.14, 0.14), wood(WOOD), Vector3(-0.05, 3.3, 0))
			_box(b, xf, Vector3(0.1, 0.9, 0.1), wood(WOOD), Vector3(-0.6, 2.9, 0), Vector3(0, 0, 0.8))
			_box(b, xf, Vector3(0.03, 1.1, 0.03), flat(0xa08a58), Vector3(0.6, 2.7, 0))
			_ball(b, xf, 0.08, flat(0xa08a58), Vector3(0.6, 2.15, 0))
		"grave":
			if rng.randf() < 0.5:
				_box(b, xf, Vector3(0.1, 0.9, 0.08), stone(), Vector3(0, 0.45, 0))
				_box(b, xf, Vector3(0.5, 0.1, 0.08), stone(), Vector3(0, 0.65, 0))
			else:
				_box(b, xf, Vector3(0.5, 0.75, 0.12), stone(), Vector3(0, 0.37, 0))
			_box(b, xf, Vector3(0.7, 0.06, 1.7), flat(0x3a2e22), Vector3(0, 0.03, 0.95))
		"cross":
			_box(b, xf, Vector3(1.4, 0.3, 1.4), stone(), Vector3(0, 0.15, 0))
			_box(b, xf, Vector3(1, 0.3, 1), stone(), Vector3(0, 0.45, 0))
			_box(b, xf, Vector3(0.22, 2.4, 0.22), stone(), Vector3(0, 1.8, 0))
			_box(b, xf, Vector3(0.9, 0.2, 0.2), stone(), Vector3(0, 2.5, 0))
		"cart":
			_box(b, xf, Vector3(1.8, 0.1, 1), wood(0x5a4026), Vector3(0, 0.62, 0))
			_box(b, xf, Vector3(1.8, 0.3, 0.06), wood(0x4a3822), Vector3(0, 0.8, 0.5))
			_box(b, xf, Vector3(1.8, 0.3, 0.06), wood(0x4a3822), Vector3(0, 0.8, -0.5))
			for s in [-1, 1]:
				var wz: float = s * 0.6
				for i in 16:
					var a := TAU * i / 16.0
					_box(b, xf, Vector3(0.18, 0.1, 0.07), wood(0x33271c), Vector3(0.1 + sin(a) * 0.41, 0.46 + cos(a) * 0.41, wz), Vector3(0, 0, -a))
				for i in 8:
					var a := i * PI / 4
					_box(b, xf, Vector3(0.036, 0.37, 0.036), wood(WOOD), Vector3(0.1 - sin(a) * 0.2, 0.46 + cos(a) * 0.2, wz), Vector3(0, 0, a))
				_cyl(b, xf, 0.085, 0.085, 0.17, wood(0x33271c), Vector3(0.1, 0.46, wz), Vector3(PI / 2, 0, 0), 8)
			_cyl(b, xf, 0.03, 0.03, 1.3, wood(WOOD), Vector3(0.1, 0.46, 0), Vector3(PI / 2, 0, 0), 6)
			_box(b, xf, Vector3(1.4, 0.07, 0.07), wood(WOOD), Vector3(1.5, 0.5, 0.4), Vector3(0, 0, -0.25))
			_box(b, xf, Vector3(1.4, 0.07, 0.07), wood(WOOD), Vector3(1.5, 0.5, -0.4), Vector3(0, 0, -0.25))
		"hay":
			_ball(b, xf, 0.8, WorldTex.surface("hay"), Vector3(0, 0.55, 0), Vector3(1, 0.75, 1))
		"stall":
			for p in [Vector2(-0.9, -0.5), Vector2(0.9, -0.5), Vector2(-0.9, 0.5), Vector2(0.9, 0.5)]:
				_box(b, xf, Vector3(0.09, 2, 0.09), wood(WOOD), Vector3(p.x, 1, p.y))
			_box(b, xf, Vector3(2.1, 0.05, 1.3), cloth(0x6a3a2c), Vector3(0, 2.02, 0), Vector3(0.18, 0, 0))
			_box(b, xf, Vector3(1.9, 0.08, 0.7), wood(0x5a4026), Vector3(0, 0.85, 0.1))
		"tent":
			b.geo(cloth(0x8a7d62)).prism(xf, 2.5, 1.65, 2.5, Color.WHITE)
			_box(b, xf, Vector3(0.06, 0.06, 2.8), wood(WOOD), Vector3(0, 1.68, 0))
			for s in [-1, 1]:
				_box(b, xf, Vector3(0.07, 1.75, 0.07), wood(WOOD), Vector3(0, 0.875, s * 1.3))
		"table":
			model(parent, "WoodenTable_01", 1.35, Color(0.55, 0.5, 0.46), xf)
		"anvil":
			_box(b, xf, Vector3(0.5, 0.55, 0.5), wood(0x3c2c1c), Vector3(0, 0.275, 0))
			_box(b, xf, Vector3(0.6, 0.16, 0.22), iron(), Vector3(0, 0.63, 0))
			_box(b, xf, Vector3(0.2, 0.1, 0.2), iron(), Vector3(0.36, 0.64, 0))
		"pell":
			_box(b, xf, Vector3(0.2, 1.9, 0.2), wood(WOOD), Vector3(0, 0.95, 0))
			_box(b, xf, Vector3(0.9, 0.12, 0.12), wood(WOOD), Vector3(0, 1.45, 0))
		"brazier":
			_cyl(b, xf, 0.3, 0.16, 0.3, iron(), Vector3(0, 1, 0), Vector3.ZERO, 8)
			_box(b, xf, Vector3(0.06, 0.9, 0.06), iron(), Vector3(0, 0.45, 0))
			_cyl(b, xf, 0.25, 0.3, 0.06, iron(), Vector3(0, 0.03, 0), Vector3.ZERO, 8)
			for i in 5:
				_ball(b, xf, 0.07, flat(0x1a1512), Vector3(cos(i * 1.3) * 0.14, 1.14, sin(i * 1.3) * 0.14))
			fires.append([xf * Vector3(0, 1.12, 0), 0.62])
		"fire":
			_box(b, xf, Vector3(0.9, 0.12, 0.14), WorldTex.surface("charred"), Vector3(0, 0.08, 0), Vector3(0, 0.6, 0))
			_box(b, xf, Vector3(0.9, 0.12, 0.14), WorldTex.surface("charred"), Vector3(0, 0.1, 0), Vector3(0, -0.7, 0))
			_box(b, xf, Vector3(0.8, 0.1, 0.12), WorldTex.surface("charred"), Vector3(0, 0.14, 0), Vector3(0, 1.8, 0))
			for i in 7:
				_ball(b, xf, 0.1, WorldTex.surface("rock"), Vector3(cos(i * 0.9) * 0.55, 0.05, sin(i * 0.9) * 0.55))
			fires.append([xf * Vector3(0, 0.12, 0), 0.8])


## How far a prop of this kind keeps people off, in metres (none: walk through it).
const BLOCK_RADIUS := {"well": 1.1, "cart": 0.95, "gallows": 0.9, "stall": 0.95, "tent": 1.2, "table": 0.8,
	"hay": 0.75, "anvil": 0.45, "brazier": 0.3, "chest": 0.45, "crate": 0.45, "barrel": 0.4, "rack": 0.5,
	"armoury": 0.5, "desk": 0.5, "altar": 0.65, "coffer": 0.4, "woodpile": 0.45, "cross": 0.65}


static func _scaled(hex: int, k: float) -> Color:
	var c := Color.hex(hex << 8 | 0xff)
	return Color(c.r * k, c.g * k, c.b * k)


static func _box(b: MeshKit.Batch, xf: Transform3D, size: Vector3, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> void:
	b.add_box(size, xf * Transform3D(Basis.from_euler(rot), pos), mat, 1.0)


static func _cyl(b: MeshKit.Batch, xf: Transform3D, r_top: float, r_bottom: float, h: float, mat: Material, pos: Vector3, rot := Vector3.ZERO, segs := 10) -> void:
	b.add_cylinder(r_top, r_bottom, h, segs, xf * Transform3D(Basis.from_euler(rot), pos), mat)


static func _ball(b: MeshKit.Batch, xf: Transform3D, r: float, mat: Material, pos: Vector3, scale := Vector3.ONE) -> void:
	b.add_ball(r, xf * Transform3D(Basis.from_scale(scale), pos), mat)
