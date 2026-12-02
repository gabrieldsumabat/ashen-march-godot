class_name MeshKit
extends RefCounted
## Raw geometry built in code: points, facings, texture coordinates and colours, added piece by
## piece and committed as one mesh.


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
