class_name MeshKit
extends RefCounted
## Shapes built in code with their textures laid on in metres, so a plank or a roof shows the
## same grain whatever its size; and a Batch that gathers everything that never moves into one
## mesh per material.


## A box whose every face is mapped in metres (one texture repeat per uv_metres).
static func box(size: Vector3, uv_metres := 1.0) -> ArrayMesh:
	var g := Geo.new()
	g.box(Transform3D.IDENTITY, size, uv_metres, Color.WHITE)
	return g.commit()


## Static pieces gathered per material, drawn as one MeshInstance3D per material.
class Batch:
	var _geos := {}       # Material -> Geo
	var shadows := true

	func geo(material: Material) -> Geo:
		if not _geos.has(material):
			_geos[material] = Geo.new()
		return _geos[material]

	func add_box(size: Vector3, xf: Transform3D, material: Material, uv_metres := 1.0, c := Color.WHITE) -> void:
		geo(material).box(xf, size, uv_metres, c)

	## Centred on xf's origin, like a cylinder you would set down by its middle.
	func add_cylinder(r_top: float, r_bottom: float, h: float, segs: int, xf: Transform3D, material: Material, c := Color.WHITE) -> void:
		geo(material).cylinder(xf, r_top, r_bottom, h, segs, c)

	func add_ball(r: float, xf: Transform3D, material: Material, c := Color.WHITE) -> void:
		geo(material).ball(xf, r, c)

	func finish(parent: Node3D) -> void:
		for material in _geos:
			var g: Geo = _geos[material]
			if g.verts.is_empty():
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = g.commit()
			mi.material_override = material
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)
		_geos.clear()


## Raw geometry: points, facings, texture coordinates and colours, added piece by piece.
class Geo:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()

	func vertex(p: Vector3, n: Vector3, uv: Vector2, c: Color) -> int:
		verts.append(p)
		normals.append(n)
		uvs.append(uv)
		colours.append(c)
		return verts.size() - 1

	func tri(a: int, b: int, c: int) -> void:
		indices.append_array([a, b, c])

	## Corners clockwise as seen from the front (Godot's front face).
	func quad(a: int, b: int, c: int, d: int) -> void:
		indices.append_array([a, b, c, a, c, d])

	## Six faces, each mapped in metres along its own sides.
	func box(xf: Transform3D, size: Vector3, uv_metres: float, c: Color) -> void:
		var h := size * 0.5
		var faces := [
			[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0), size.z, size.y, h.x],
			[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0), size.z, size.y, h.x],
			[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1), size.x, size.z, h.y],
			[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), size.x, size.z, h.y],
			[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0), size.x, size.y, h.z],
			[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0), size.x, size.y, h.z],
		]
		for f in faces:
			var n: Vector3 = f[0]
			var u: Vector3 = f[1]
			var v: Vector3 = f[2]
			var w: float = f[3]
			var hh: float = f[4]
			var centre: Vector3 = n * float(f[5])
			var ids := []
			for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var p: Vector3 = centre + u * (w * 0.5 * k[0]) + v * (hh * 0.5 * k[1])
				var uv := Vector2((k[0] * 0.5 + 0.5) * w, (0.5 - k[1] * 0.5) * hh) / uv_metres
				ids.append(vertex(xf * p, (xf.basis * n).normalized(), uv, c))
			quad(ids[0], ids[3], ids[2], ids[1])

	## A tapering tube from y=0 to y=h. uv_u repeats round it, uv_v up it. jitter and lift
	## (one value per segment) push the bottom ring out and up: a fir skirt's ragged rim.
	func tube(xf: Transform3D, r_bottom: float, r_top: float, h: float, segs: int, uv_u: float, uv_v: float, c_bottom: Color, c_top: Color, jitter := PackedFloat32Array(), lift := PackedFloat32Array()) -> void:
		var base := verts.size()
		var slope := (r_bottom - r_top) / maxf(h, 0.001)
		for ring in 2:
			var r := r_bottom if ring == 0 else r_top
			for s in segs + 1:
				var a := TAU * s / segs
				var j := 1.0 if jitter.is_empty() or ring == 1 else jitter[s % segs]
				var dy := 0.0 if lift.is_empty() or ring == 1 else lift[s % segs]
				var p := Vector3(cos(a) * r * j, (0.0 if ring == 0 else h) + dy, sin(a) * r * j)
				var n := Vector3(cos(a), slope, sin(a)).normalized()
				vertex(xf * p, (xf.basis * n).normalized(), Vector2(float(s) / segs * uv_u, (1.0 - ring) * uv_v), c_bottom if ring == 0 else c_top)
		for s in segs:
			quad(base + s, base + s + 1, base + segs + 2 + s, base + segs + 1 + s)

	func disc(xf: Transform3D, r: float, y: float, segs: int, up: bool, c: Color) -> void:
		var n := Vector3.UP if up else Vector3.DOWN
		var centre := vertex(xf * Vector3(0, y, 0), (xf.basis * n).normalized(), Vector2(0.5, 0.5), c)
		var ring := []
		for s in segs:
			var a := TAU * s / segs
			ring.append(vertex(xf * Vector3(cos(a) * r, y, sin(a) * r), (xf.basis * n).normalized(), Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5), c))
		for s in segs:
			if up:
				tri(centre, ring[s], ring[(s + 1) % segs])
			else:
				tri(centre, ring[(s + 1) % segs], ring[s])

	func cylinder(xf: Transform3D, r_top: float, r_bottom: float, h: float, segs: int, c: Color) -> void:
		var base := xf * Transform3D(Basis(), Vector3(0, -h * 0.5, 0))
		tube(base, r_bottom, r_top, h, segs, TAU * maxf(r_top, r_bottom), h, c, c)
		if r_top > 0.0:
			disc(base, r_top, h, segs, true, c)
		if r_bottom > 0.0:
			disc(base, r_bottom, 0.0, segs, false, c)

	## A rough faceted ball, centred.
	func ball(xf: Transform3D, r: float, c: Color) -> void:
		var rings := 4
		var segs := 7
		var base := verts.size()
		for i in rings + 1:
			var lat := PI * float(i) / rings
			for s in segs + 1:
				var a := TAU * s / segs
				var n := Vector3(sin(lat) * cos(a), cos(lat), sin(lat) * sin(a))
				vertex(xf * (n * r), (xf.basis * n).normalized(), Vector2(float(s) / segs, float(i) / rings), c)
		for i in rings:
			for s in segs:
				var a := base + i * (segs + 1) + s
				var b := a + segs + 1
				quad(a, b, b + 1, a + 1)

	## A triangular prism: the triangle (-w/2,0) (w/2,0) (0,h) in local x-y, depth along z.
	func prism(xf: Transform3D, w: float, h: float, depth: float, c: Color) -> void:
		var z0 := -depth * 0.5
		var z1 := depth * 0.5
		var pts := [Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, 0, 0), Vector3(0, h, 0)]
		for side in [[z1, Vector3(0, 0, 1)], [z0, Vector3(0, 0, -1)]]:
			var z: float = side[0]
			var n: Vector3 = side[1]
			var ids := []
			for p in pts:
				ids.append(vertex(xf * (p + Vector3(0, 0, z)), (xf.basis * n).normalized(), Vector2(p.x + w * 0.5, h - p.y), c))
			if n.z > 0.0:
				tri(ids[0], ids[2], ids[1])
			else:
				tri(ids[0], ids[1], ids[2])
		for e in [[0, 1], [1, 2], [2, 0]]:
			var a: Vector3 = pts[e[0]]
			var b: Vector3 = pts[e[1]]
			var out := Vector3(b.y - a.y, -(b.x - a.x), 0).normalized()
			var length := a.distance_to(b)
			var ids := [
				vertex(xf * (a + Vector3(0, 0, z1)), (xf.basis * out).normalized(), Vector2(0, 0), c),
				vertex(xf * (b + Vector3(0, 0, z1)), (xf.basis * out).normalized(), Vector2(length, 0), c),
				vertex(xf * (b + Vector3(0, 0, z0)), (xf.basis * out).normalized(), Vector2(length, depth), c),
				vertex(xf * (a + Vector3(0, 0, z0)), (xf.basis * out).normalized(), Vector2(0, depth), c),
			]
			quad(ids[0], ids[1], ids[2], ids[3])

	## Leaf cards scattered through an ellipsoid, most near its surface and turned outward; their
	## facings point out from the middle so the crown shades as one soft mass.
	func crown(rng: RandomNumberGenerator, n: int, centre: Vector3, radii: Vector3, size: float, dark: float) -> void:
		for i in n:
			var p := Vector3.ZERO
			var l := 0.0
			while true:
				p = Vector3(rng.randf() * 2 - 1, rng.randf() * 2 - 1, rng.randf() * 2 - 1)
				l = p.length_squared()
				if l <= 1.0 and l >= 0.1:
					break
			l = sqrt(l)
			p *= pow(l, 0.45) / l
			var f := Vector3(p.x + (rng.randf() - 0.5) * 0.9, p.y * 0.6 + (rng.randf() - 0.5) * 0.9, p.z + (rng.randf() - 0.5) * 0.9).normalized()
			var ax := Vector3.UP.cross(f)
			if ax.length_squared() < 0.01:
				ax = Vector3.RIGHT
			ax = ax.normalized()
			var bx := f.cross(ax)
			var rot := rng.randf() * TAU
			var sz := size * (0.75 + rng.randf() * 0.6) * 0.5
			var a := (ax * cos(rot) + bx * sin(rot)) * sz
			var b := (bx * cos(rot) - ax * sin(rot)) * sz
			var at := centre + p * radii
			var sh := lerpf(0.42, 1.08, (p.y + 1.0) * 0.5) * dark * (0.85 + rng.randf() * 0.3)
			var nrm := Vector3(p.x, p.y + 0.55, p.z).normalized()
			var col := Color(sh, sh, sh)
			var ids := [vertex(at - a - b, nrm, Vector2(0, 1), col), vertex(at + a - b, nrm, Vector2(1, 1), col),
				vertex(at + a + b, nrm, Vector2(1, 0), col), vertex(at - a + b, nrm, Vector2(0, 0), col)]
			quad(ids[0], ids[1], ids[2], ids[3])

	func commit(with_tangents := true) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = colours
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		if not with_tangents or verts.is_empty():
			return mesh
		var st := SurfaceTool.new()
		st.create_from(mesh, 0)
		st.generate_tangents()
		return st.commit()
