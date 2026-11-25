class_name Sword
extends Node3D
## A low-poly hand weapon built in code: grip at the origin, striking end along local +Y.
## Kinds: sword, axe, spear, greatsword. Markers "Base" and "Tip" span the part that cuts.

const BLADE_LEN := 0.82
var kind := "sword"


static func crunchy(col: Color, size := 16, lo := 0.7, hi := 1.0) -> StandardMaterial3D:
	var n := FastNoiseLite.new()
	n.frequency = 0.4
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var v: float = lerp(lo, hi, n.get_noise_2d(x, y) * 0.5 + 0.5)
			img.set_pixel(x, y, Color(v, v, v))
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 6.0
	return m


func _init(k := "sword") -> void:
	kind = k
	var steel := crunchy(Color(0.62, 0.63, 0.64), 16, 0.75, 1.0)
	steel.metallic = 0.6
	steel.roughness = 0.45
	var iron := crunchy(Color(0.33, 0.32, 0.31))
	iron.metallic = 0.5
	var leather := crunchy(Color(0.26, 0.17, 0.11))
	var wood := crunchy(Color(0.36, 0.25, 0.16))
	match kind:
		"axe":
			_part(_cyl(0.018, 0.022, 0.78, 6), wood, Vector3(0, 0.24, 0))            # haft
			_part(_box(0.03, 0.16, 0.05), iron, Vector3(0.03, 0.56, 0))             # socket
			var head := _part(_box(0.17, 0.12, 0.012), steel, Vector3(0.12, 0.52, 0))  # bearded blade
			head.rotation_degrees.z = -8.0
			_part(_box(0.05, 0.2, 0.012), steel, Vector3(0.19, 0.48, 0))            # beard
			_markers(Vector3(0.12, 0.4, 0), Vector3(0.22, 0.62, 0))
		"spear":
			_part(_cyl(0.017, 0.02, 2.0, 6), wood, Vector3(0, 0.35, 0))              # shaft, grip a third up
			_part(_box(0.035, 0.08, 0.035), iron, Vector3(0, 1.38, 0))              # socket
			var tip := PrismMesh.new()
			tip.size = Vector3(0.06, 0.3, 0.012)
			_part(tip, steel, Vector3(0, 1.57, 0))
			_part(_box(0.08, 0.02, 0.02), iron, Vector3(0, 1.43, 0))                # lugs
			_markers(Vector3(0, 1.0, 0), Vector3(0, 1.72, 0))
		"halberd":
			_part(_cyl(0.019, 0.022, 2.1, 6), wood, Vector3(0, 0.2, 0))                # shaft, held low
			var blade := _part(_box(0.2, 0.22, 0.012), steel, Vector3(0.1, 1.18, 0))   # axe blade
			blade.rotation_degrees.z = 6.0
			_part(_box(0.05, 0.1, 0.012), steel, Vector3(-0.07, 1.2, 0))               # back hook
			var spike := PrismMesh.new()
			spike.size = Vector3(0.05, 0.32, 0.012)
			_part(spike, steel, Vector3(0, 1.42, 0))                                   # top spike
			_part(_cyl(0.026, 0.026, 0.16, 6), iron, Vector3(0, 1.1, 0))               # langets
			_markers(Vector3(0, 0.95, 0), Vector3(0.12, 1.58, 0))
		"greatsword":
			_part(_box(0.058, 1.05, 0.01), steel, Vector3(0, 0.27 + 0.525, 0))
			var gtip := PrismMesh.new()
			gtip.size = Vector3(0.058, 0.12, 0.01)
			_part(gtip, steel, Vector3(0, 1.38, 0))
			_part(_box(0.32, 0.03, 0.035), iron, Vector3(0, 0.25, 0))               # wide crossguard
			_part(_cyl(0.019, 0.021, 0.42, 6), leather, Vector3(0, 0.03, 0))        # two-hand grip
			_part(_sphere(0.034), iron, Vector3(0, -0.2, 0))
			_markers(Vector3(0, 0.32, 0), Vector3(0, 1.44, 0))
		_:
			_part(_box(0.048, BLADE_LEN - 0.1, 0.008), steel, Vector3(0, 0.1 + (BLADE_LEN - 0.1) * 0.5, 0))
			var stip := PrismMesh.new()
			stip.size = Vector3(0.048, 0.1, 0.008)
			_part(stip, steel, Vector3(0, BLADE_LEN + 0.05, 0))
			_part(_box(0.2, 0.025, 0.03), iron, Vector3(0, 0.09, 0))
			_part(_cyl(0.016, 0.018, 0.16, 6), leather, Vector3.ZERO)
			_part(_sphere(0.028), iron, Vector3(0, -0.095, 0))
			_markers(Vector3(0, 0.12, 0), Vector3(0, BLADE_LEN + 0.1, 0))


func _markers(b: Vector3, t: Vector3) -> void:
	var base := Marker3D.new()
	base.name = "Base"
	base.position = b
	add_child(base)
	var tip_m := Marker3D.new()
	tip_m.name = "Tip"
	tip_m.position = t
	add_child(tip_m)


func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


func _cyl(top: float, bottom: float, h: float, seg: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 6
	s.rings = 3
	return s


func _part(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func base_point() -> Vector3:
	return ($Base as Node3D).global_position


func tip_point(extend := 0.0) -> Vector3:
	var b := base_point()
	var t := ($Tip as Node3D).global_position
	return t + (t - b).normalized() * extend
