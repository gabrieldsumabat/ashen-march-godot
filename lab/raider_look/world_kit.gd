extends RefCounted
## Faceted low-poly props for the D10 places, all generated: ground, houses, trees, fences, fire,
## carts, barrels, walls, tents, a church. Every surface is flat-shaded by one shader (a face's
## normal from the screen-space slope of its position), so plain primitives read as hard planes.

const FACET := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 colour : source_color = vec4(1.0);
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_energy = 0.0;
uniform float rough = 0.85;
void fragment() {
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	ALBEDO = colour.rgb * COLOR.rgb;
	ROUGHNESS = rough;
	SPECULAR = 0.12;
	EMISSION = glow * glow_energy;
}
"""

const DAUB := Color(0.6, 0.56, 0.46)
const TIMBER := Color(0.2, 0.13, 0.09)
const THATCH := Color(0.62, 0.47, 0.24)
const CHAR := Color(0.08, 0.07, 0.07)
const STONE := Color(0.42, 0.41, 0.4)
const WOOD := Color(0.36, 0.23, 0.14)
const FIR := Color(0.1, 0.24, 0.2)
const BARK := Color(0.2, 0.14, 0.1)

static var _shader: Shader
static var _mats := {}
static var rng := RandomNumberGenerator.new()


static func mat(colour: Color, glow := Color.BLACK, energy := 0.0) -> ShaderMaterial:
	var key := "%s|%s|%f" % [colour, glow, energy]
	if _mats.has(key):
		return _mats[key]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FACET
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("colour", colour)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("glow_energy", energy)
	_mats[key] = m
	return m


static func jitter(c: Color, amount := 0.06) -> Color:
	var k := 1.0 + rng.randf_range(-amount, amount)
	return Color(c.r * k, c.g * k, c.b * k)


static func box(parent: Node3D, size: Vector3, at: Vector3, colour: Color, turn := Basis.IDENTITY) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _put(parent, b, at, colour, turn)


static func cyl(parent: Node3D, r_top: float, r_bottom: float, h: float, sides: int, at: Vector3, colour: Color, turn := Basis.IDENTITY) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return _put(parent, c, at, colour, turn)


static func prism(parent: Node3D, size: Vector3, at: Vector3, colour: Color, turn := Basis.IDENTITY) -> MeshInstance3D:
	var p := PrismMesh.new()
	p.size = size
	return _put(parent, p, at, colour, turn)


static func _put(parent: Node3D, mesh: Mesh, at: Vector3, colour: Color, turn: Basis) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(colour)
	mi.transform = Transform3D(turn, at)
	parent.add_child(mi)
	return mi


## Rolling ground of flat triangles, coloured per triangle: 'paint' (point) -> colour decides
## grass, mud or road.
static func ground(parent: Node3D, size: float, cells: int, height: float, paint: Callable) -> void:
	var n := FastNoiseLite.new()
	n.seed = 9
	n.frequency = 0.05
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := size / cells
	var h := func(x: float, z: float) -> float:
		return n.get_noise_2d(x, z) * height
	for i in cells:
		for j in cells:
			var x0 := -size * 0.5 + i * step
			var z0 := -size * 0.5 + j * step
			var p := [Vector3(x0, 0, z0), Vector3(x0 + step, 0, z0), Vector3(x0, 0, z0 + step), Vector3(x0 + step, 0, z0 + step)]
			for k in 4:
				p[k].y = h.call(p[k].x, p[k].z)
			for tri in [[0, 2, 1], [1, 2, 3]]:
				var centre: Vector3 = (p[tri[0]] + p[tri[1]] + p[tri[2]]) / 3.0
				var c: Color = jitter(paint.call(centre), 0.08).srgb_to_linear()
				for v in tri:
					st.set_color(c)
					st.add_vertex(p[v])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat(Color.WHITE)
	parent.add_child(mi)


## A timber-framed house of daub under thatch, its long side along x. 'state': whole, burnt (roof
## half gone, black beams) or burning (fire inside, flames through the roof).
static func house(parent: Node3D, at: Vector3, yaw: float, w: float, d: float, state := "whole") -> void:
	var h := Node3D.new()
	h.position = at
	h.rotation.y = yaw
	parent.add_child(h)
	var wh := 2.2
	var daub := jitter(DAUB) if state in ["whole", "lit"] else jitter(DAUB).darkened(0.35)
	var timber := TIMBER if state in ["whole", "lit"] else CHAR
	box(h, Vector3(w, wh, d), Vector3(0, wh * 0.5, 0), daub)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(h, Vector3(0.16, wh + 0.04, 0.16), Vector3(sx * w * 0.5, wh * 0.5, sz * d * 0.5), timber)
	for sz in [-1.0, 1.0]:
		box(h, Vector3(w + 0.1, 0.16, 0.14), Vector3(0, wh - 0.05, sz * (d * 0.5 + 0.02)), timber)
		box(h, Vector3(w + 0.1, 0.16, 0.14), Vector3(0, 0.12, sz * (d * 0.5 + 0.02)), timber)
		box(h, Vector3(0.12, 0.12, 0.1), Vector3(0, 0, 0), timber)
		for k in [-1.0, 1.0]:
			var brace := Basis(Vector3.BACK, k * 0.75)
			box(h, Vector3(0.12, 1.9, 0.1), Vector3(k * w * 0.27, wh * 0.5, sz * (d * 0.5 + 0.04)), timber, brace)
	box(h, Vector3(0.8, 1.5, 0.1), Vector3(-w * 0.12, 0.75, d * 0.5 + 0.06), CHAR if state != "whole" else WOOD.darkened(0.2))
	var lit := state == "burning" or state == "lit"
	for x in [w * 0.22]:
		var window := box(h, Vector3(0.5, 0.45, 0.1), Vector3(x, 1.45, d * 0.5 + 0.06), Color(0.05, 0.04, 0.04))
		if lit:
			window.material_override = mat(Color(1, 0.6, 0.25), Color(1.0, 0.5, 0.15), 3.0)
	var rh := 1.6
	match state:
		"whole", "lit":
			prism(h, Vector3(d + 0.6, rh, w + 0.5), Vector3(0, wh + rh * 0.5, 0), jitter(THATCH), Basis(Vector3.UP, PI * 0.5))
		"burnt", "burning":
			for k in [-0.3, 0.32]:
				box(h, Vector3(0.12, 0.12, d + 0.4), Vector3(k * w, wh + rh * 0.55, 0), CHAR, Basis(Vector3.RIGHT, 0.0))
			box(h, Vector3(w * 0.55, 0.14, (d + 0.5) * 0.55), Vector3(-w * 0.2, wh + rh * 0.45, -d * 0.28), jitter(THATCH).darkened(0.55), Basis(Vector3.RIGHT, -0.75))
			box(h, Vector3(w + 0.3, 0.14, 0.14), Vector3(0, wh + rh, 0), CHAR)
	if state == "burning":
		fire(h, Vector3(w * 0.1, 0.4, 0.0), 2.2, true)
		fire(h, Vector3(-w * 0.25, wh + rh * 0.35, -d * 0.1), 1.8, false)
		fire(h, Vector3(w * 0.3, wh + rh * 0.2, d * 0.15), 1.2, false)
	elif state == "lit":
		var glow := OmniLight3D.new()
		glow.position = Vector3(w * 0.22, 1.4, d * 0.5 + 0.8)
		glow.light_color = Color(1.0, 0.62, 0.3)
		glow.light_energy = 1.6
		glow.omni_range = 5.0
		h.add_child(glow)


## Flames, embers and the light they throw. 'big' is a building fire.
static func fire(parent: Node3D, at: Vector3, size: float, shadows := true) -> void:
	var f := Node3D.new()
	f.position = at
	parent.add_child(f)
	for k in 5:
		var flame := CylinderMesh.new()
		flame.top_radius = 0.0
		flame.bottom_radius = rng.randf_range(0.08, 0.15) * size
		flame.height = rng.randf_range(0.3, 0.6) * size
		flame.radial_segments = 5
		flame.rings = 1
		var col := Color(1.0, 0.45, 0.1).lerp(Color(1.0, 0.85, 0.4), rng.randf())
		var mi := MeshInstance3D.new()
		mi.mesh = flame
		mi.material_override = mat(col, col, 4.0)
		mi.position = Vector3(rng.randf_range(-0.12, 0.12) * size, flame.height * 0.5, rng.randf_range(-0.12, 0.12) * size)
		mi.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0, TAU), rng.randf_range(-0.2, 0.2))
		f.add_child(mi)
	for k in int(10 * size):
		var e := box(f, Vector3.ONE * 0.022, Vector3(rng.randf_range(-0.5, 0.5) * size, rng.randf_range(0.4, 2.2) * size, rng.randf_range(-0.5, 0.5) * size), Color(1, 0.6, 0.2))
		e.material_override = mat(Color(1, 0.6, 0.2), Color(1.0, 0.55, 0.15), 6.0)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.5 * size, 0)
	light.light_color = Color(1.0, 0.55, 0.22)
	light.light_energy = 2.6 * size
	light.omni_range = 5.5 * size
	light.shadow_enabled = shadows
	light.light_volumetric_fog_energy = 1.0
	f.add_child(light)


static func campfire(parent: Node3D, at: Vector3, size := 1.0) -> void:
	for k in 9:
		var a := TAU * k / 9.0
		box(parent, Vector3(0.2, 0.15, 0.16) * size, at + Vector3(cos(a), 0.07, sin(a)) * Vector3(0.42 * size, 1, 0.42 * size), jitter(STONE), Basis(Vector3.UP, -a))
	for k in 4:
		box(parent, Vector3(0.6, 0.08, 0.08) * size, at + Vector3(0, 0.08, 0), WOOD.darkened(0.3), Basis(Vector3.UP, k * 0.8) * Basis(Vector3.BACK, 0.15))
	fire(parent, at + Vector3(0, 0.05, 0), size)


static func fir(parent: Node3D, at: Vector3, height: float) -> void:
	cyl(parent, 0.08, 0.12, height * 0.3, 5, at + Vector3(0, height * 0.15, 0), BARK)
	var layers := 3
	for k in layers:
		var t := float(k) / layers
		var r := lerpf(0.95, 0.4, t) * height * 0.26
		var hh := height * lerpf(0.42, 0.34, t)
		cyl(parent, 0.0, r, hh, 6, at + Vector3(0, height * (0.28 + t * 0.26) + hh * 0.5, 0), jitter(FIR, 0.12), Basis(Vector3.UP, rng.randf() * TAU))


static func dead_tree(parent: Node3D, at: Vector3, height: float) -> void:
	cyl(parent, 0.06, 0.16, height, 5, at + Vector3(0, height * 0.5, 0), BARK.darkened(0.2), Basis(Vector3.BACK, rng.randf_range(-0.08, 0.08)))
	for k in 4:
		var a := rng.randf() * TAU
		var y := height * rng.randf_range(0.45, 0.85)
		var len := height * rng.randf_range(0.25, 0.4)
		var turn := Basis(Vector3.UP, a) * Basis(Vector3.BACK, rng.randf_range(0.6, 1.0))
		cyl(parent, 0.02, 0.05, len, 4, at + Vector3(0, y, 0) + turn * Vector3(0, len * 0.5, 0), BARK.darkened(0.2), turn)


static func fence(parent: Node3D, from: Vector3, to: Vector3) -> void:
	var dir := to - from
	var n := int(dir.length() / 1.2) + 1
	for k in n + 1:
		var p := from + dir * (float(k) / n)
		box(parent, Vector3(0.1, 1.0, 0.1), p + Vector3(0, 0.5, 0), WOOD.darkened(0.2), Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)))
	var yaw := atan2(-dir.z, dir.x)
	for y in [0.4, 0.75]:
		box(parent, Vector3(dir.length(), 0.07, 0.05), from + dir * 0.5 + Vector3(0, y, 0), jitter(WOOD), Basis(Vector3.UP, yaw))


static func barrel(parent: Node3D, at: Vector3) -> void:
	cyl(parent, 0.26, 0.26, 0.8, 8, at + Vector3(0, 0.4, 0), jitter(WOOD))
	for y in [0.15, 0.65]:
		cyl(parent, 0.27, 0.27, 0.05, 8, at + Vector3(0, y, 0), Color(0.2, 0.2, 0.22))


static func crate(parent: Node3D, at: Vector3, s := 0.6) -> void:
	box(parent, Vector3.ONE * s, at + Vector3(0, s * 0.5, 0), jitter(WOOD.lightened(0.1)), Basis(Vector3.UP, rng.randf() * 0.6))


static func cart(parent: Node3D, at: Vector3, yaw: float) -> void:
	var c := Node3D.new()
	c.position = at
	c.rotation.y = yaw
	parent.add_child(c)
	box(c, Vector3(2.0, 0.12, 1.1), Vector3(0, 0.75, 0), jitter(WOOD))
	for sz in [-1.0, 1.0]:
		box(c, Vector3(2.0, 0.4, 0.08), Vector3(0, 0.98, sz * 0.52), jitter(WOOD))
		cyl(c, 0.42, 0.42, 0.08, 8, Vector3(0.3, 0.42, sz * 0.62), WOOD.darkened(0.3), Basis(Vector3.RIGHT, PI * 0.5))
	box(c, Vector3(1.6, 0.06, 0.06), Vector3(1.6, 0.6, 0.25), WOOD)
	box(c, Vector3(1.6, 0.06, 0.06), Vector3(1.6, 0.6, -0.25), WOOD)


static func well(parent: Node3D, at: Vector3) -> void:
	for k in 10:
		var a := TAU * k / 10.0
		box(parent, Vector3(0.36, 0.7, 0.3), at + Vector3(cos(a) * 0.62, 0.35, sin(a) * 0.62), jitter(STONE), Basis(Vector3.UP, -a))
	for sx in [-1.0, 1.0]:
		box(parent, Vector3(0.12, 1.9, 0.12), at + Vector3(sx * 0.7, 0.95, 0), WOOD)
	prism(parent, Vector3(1.8, 0.6, 1.2), at + Vector3(0, 2.1, 0), jitter(THATCH))


static func wall(parent: Node3D, from: Vector3, to: Vector3, height: float, broken := true, colour := STONE) -> void:
	var dir := to - from
	var n := int(dir.length() / 0.55)
	var yaw := atan2(-dir.z, dir.x)
	for k in n:
		var p := from + dir * ((k + 0.5) / n)
		var h := height * (rng.randf_range(0.35, 1.0) if broken else 1.0)
		box(parent, Vector3(0.55, h, 0.5), p + Vector3(0, h * 0.5, 0), jitter(colour, 0.1), Basis(Vector3.UP, yaw + rng.randf_range(-0.05, 0.05)))


static func rubble(parent: Node3D, at: Vector3, count := 6) -> void:
	for k in count:
		var s := rng.randf_range(0.12, 0.35)
		box(parent, Vector3(s, s * 0.7, s), at + Vector3(rng.randf_range(-0.8, 0.8), s * 0.3, rng.randf_range(-0.8, 0.8)), jitter(STONE, 0.12),
			Basis(Vector3(rng.randf(), rng.randf(), rng.randf()).normalized(), rng.randf() * TAU))


static func church(parent: Node3D, at: Vector3) -> void:
	box(parent, Vector3(5.0, 5.0, 9.0), at + Vector3(0, 2.5, 0), jitter(STONE))
	prism(parent, Vector3(5.6, 2.6, 9.4), at + Vector3(0, 6.3, 0), Color(0.22, 0.2, 0.2))
	box(parent, Vector3(2.6, 10.0, 2.6), at + Vector3(0, 5.0, 5.0), jitter(STONE))
	cyl(parent, 0.0, 2.1, 3.2, 4, at + Vector3(0, 11.6, 5.0), Color(0.22, 0.2, 0.2), Basis(Vector3.UP, PI * 0.25))
	var window := box(parent, Vector3(0.5, 1.4, 0.1), at + Vector3(0, 7.5, 6.31), Color(1, 0.7, 0.3))
	window.material_override = mat(Color(1, 0.7, 0.3), Color(1.0, 0.6, 0.25), 2.5)


static func tent(parent: Node3D, at: Vector3, yaw: float, colour: Color) -> void:
	prism(parent, Vector3(2.4, 1.8, 3.0), at + Vector3(0, 0.9, 0), jitter(colour), Basis(Vector3.UP, yaw))
	box(parent, Vector3(0.08, 2.0, 0.08), at + Basis(Vector3.UP, yaw) * Vector3(0, 1.0, 1.52), WOOD)


static func lantern(parent: Node3D, at: Vector3) -> void:
	box(parent, Vector3(0.08, 1.8, 0.08), at + Vector3(0, 0.9, 0), WOOD.darkened(0.3))
	var l := box(parent, Vector3(0.16, 0.22, 0.16), at + Vector3(0, 1.75, 0.12), Color(1, 0.75, 0.35))
	l.material_override = mat(Color(1, 0.75, 0.35), Color(1.0, 0.65, 0.3), 4.0)
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, 1.75, 0.12)
	light.light_color = Color(1.0, 0.66, 0.32)
	light.light_energy = 1.4
	light.omni_range = 4.0
	parent.add_child(light)


static func anvil(parent: Node3D, at: Vector3) -> void:
	box(parent, Vector3(0.4, 0.55, 0.4), at + Vector3(0, 0.27, 0), WOOD.darkened(0.25))
	box(parent, Vector3(0.6, 0.16, 0.24), at + Vector3(0, 0.62, 0), Color(0.18, 0.18, 0.2))
	prism(parent, Vector3(0.3, 0.16, 0.24), at + Vector3(0.43, 0.62, 0), Color(0.18, 0.18, 0.2), Basis(Vector3.BACK, -PI * 0.5))


static func garden(parent: Node3D, at: Vector3) -> void:
	for k in 3:
		var p := at + Vector3(0, 0, k * 0.9)
		box(parent, Vector3(2.0, 0.25, 0.6), p + Vector3(0, 0.12, 0), Color(0.25, 0.17, 0.11))
		for j in 6:
			cyl(parent, 0.0, 0.1, 0.3, 4, p + Vector3(-0.8 + j * 0.32, 0.38, rng.randf_range(-0.12, 0.12)), jitter(Color(0.2, 0.38, 0.18), 0.2))


static func cauldron(parent: Node3D, at: Vector3) -> void:
	for k in 3:
		var a := TAU * k / 3.0
		box(parent, Vector3(0.06, 1.3, 0.06), at + Vector3(cos(a) * 0.35, 0.6, sin(a) * 0.35), WOOD.darkened(0.3), Basis(Vector3(-sin(a), 0, cos(a)), 0.28))
	cyl(parent, 0.3, 0.22, 0.4, 8, at + Vector3(0, 0.55, 0), Color(0.12, 0.12, 0.13))
	campfire(parent, at, 0.55)
