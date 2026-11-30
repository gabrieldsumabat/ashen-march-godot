class_name Sword
extends Node3D
## A low-poly hand weapon built in code: grip at the origin, striking end along local +Y.
## Kinds (ItemDb "model"): sword, axe, spear, halberd, greatsword, longsword, knife, seax, rondel,
## cudgel, mace, hammer, staff, fork, bill, poleaxe, estoc. Markers "Base" and "Tip" span the part
## that strikes.

const BLADE_LEN := 0.82
const KINDS := ["sword", "axe", "spear", "halberd", "greatsword", "longsword", "knife", "seax", "rondel", "cudgel", "mace",
	"hammer", "staff", "fork", "bill", "poleaxe", "estoc", "sabre"]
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
			Shapes.part(self, Shapes.cyl(0.018, 0.022, 0.78, 6), wood, Vector3(0, 0.24, 0))            # haft
			Shapes.part(self, Shapes.box(0.03, 0.16, 0.05), iron, Vector3(0.03, 0.56, 0))             # socket
			var head := Shapes.part(self, Shapes.box(0.17, 0.12, 0.012), steel, Vector3(0.12, 0.52, 0))  # bearded blade
			head.rotation_degrees.z = -8.0
			Shapes.part(self, Shapes.box(0.05, 0.2, 0.012), steel, Vector3(0.19, 0.48, 0))            # beard
			_markers(Vector3(0.12, 0.4, 0), Vector3(0.22, 0.62, 0))
		"spear":
			Shapes.part(self, Shapes.cyl(0.017, 0.02, 2.0, 6), wood, Vector3(0, 0.35, 0))              # shaft, grip a third up
			Shapes.part(self, Shapes.box(0.035, 0.08, 0.035), iron, Vector3(0, 1.38, 0))              # socket
			var tip := PrismMesh.new()
			tip.size = Vector3(0.06, 0.3, 0.012)
			Shapes.part(self, tip, steel, Vector3(0, 1.57, 0))
			Shapes.part(self, Shapes.box(0.08, 0.02, 0.02), iron, Vector3(0, 1.43, 0))                # lugs
			_markers(Vector3(0, 1.0, 0), Vector3(0, 1.72, 0))
		"halberd":
			Shapes.part(self, Shapes.cyl(0.019, 0.022, 2.1, 6), wood, Vector3(0, 0.2, 0))                # shaft, held low
			var blade := Shapes.part(self, Shapes.box(0.2, 0.22, 0.012), steel, Vector3(0.1, 1.18, 0))   # axe blade
			blade.rotation_degrees.z = 6.0
			Shapes.part(self, Shapes.box(0.05, 0.1, 0.012), steel, Vector3(-0.07, 1.2, 0))               # back hook
			var spike := PrismMesh.new()
			spike.size = Vector3(0.05, 0.32, 0.012)
			Shapes.part(self, spike, steel, Vector3(0, 1.42, 0))                                   # top spike
			Shapes.part(self, Shapes.cyl(0.026, 0.026, 0.16, 6), iron, Vector3(0, 1.1, 0))               # langets
			_markers(Vector3(0, 0.95, 0), Vector3(0.12, 1.58, 0))
		"knife":
			Shapes.part(self, Shapes.box(0.028, 0.16, 0.006), iron, Vector3(0, 0.13, 0))
			_point_on(0.028, 0.05, iron, 0.235)
			Shapes.part(self, Shapes.box(0.05, 0.014, 0.02), iron, Vector3(0, 0.045, 0))
			Shapes.part(self, Shapes.cyl(0.014, 0.015, 0.1, 6), wood, Vector3(0, -0.01, 0))
			_markers(Vector3(0, 0.06, 0), Vector3(0, 0.26, 0))
		"seax":
			Shapes.part(self, Shapes.box(0.04, 0.28, 0.007), steel, Vector3(0.004, 0.19, 0))
			_point_on(0.04, 0.07, steel, 0.365)
			Shapes.part(self, Shapes.cyl(0.016, 0.017, 0.12, 6), wood, Vector3(0, -0.01, 0))
			_markers(Vector3(0, 0.07, 0), Vector3(0, 0.4, 0))
		"rondel":
			Shapes.part(self, Shapes.cyl(0.003, 0.012, 0.27, 4), steel, Vector3(0, 0.185, 0))   # a square spike
			Shapes.part(self, Shapes.cyl(0.034, 0.034, 0.012, 8), iron, Vector3(0, 0.045, 0))  # the rondels either end of the grip
			Shapes.part(self, Shapes.cyl(0.03, 0.03, 0.012, 8), iron, Vector3(0, -0.075, 0))
			Shapes.part(self, Shapes.cyl(0.014, 0.015, 0.11, 6), wood, Vector3(0, -0.015, 0))
			_markers(Vector3(0, 0.06, 0), Vector3(0, 0.32, 0))
		"cudgel":
			Shapes.part(self, Shapes.cyl(0.036, 0.02, 0.62, 6), wood, Vector3(0, 0.25, 0))
			Shapes.part(self, Shapes.sphere(0.045), wood, Vector3(0, 0.54, 0))
			_markers(Vector3(0, 0.25, 0), Vector3(0, 0.58, 0))
		"mace":
			Shapes.part(self, Shapes.cyl(0.016, 0.018, 0.56, 6), iron, Vector3(0, 0.2, 0))
			for n in 4:
				var fl := Shapes.part(self, Shapes.box(0.1, 0.14, 0.012), iron, Vector3(0, 0.5, 0))   # flanges round the head
				fl.rotation.y = n * PI * 0.25
			Shapes.part(self, Shapes.sphere(0.025), iron, Vector3(0, 0.59, 0))
			Shapes.part(self, Shapes.cyl(0.018, 0.018, 0.1, 6), leather, Vector3(0, -0.02, 0))
			_markers(Vector3(0, 0.4, 0), Vector3(0, 0.6, 0))
		"hammer":
			Shapes.part(self, Shapes.cyl(0.017, 0.02, 0.72, 6), wood, Vector3(0, 0.23, 0))
			Shapes.part(self, Shapes.box(0.08, 0.055, 0.055), steel, Vector3(0.04, 0.56, 0))    # the hammer face
			var beak := PrismMesh.new()
			beak.size = Vector3(0.05, 0.13, 0.03)
			var bk := Shapes.part(self, beak, steel, Vector3(-0.08, 0.56, 0))           # the beak behind it
			bk.rotation.z = PI * 0.5
			var top := PrismMesh.new()
			top.size = Vector3(0.03, 0.1, 0.03)
			Shapes.part(self, top, steel, Vector3(0, 0.63, 0))
			_markers(Vector3(0.04, 0.42, 0), Vector3(0.08, 0.6, 0))
		"staff":
			Shapes.part(self, Shapes.cyl(0.02, 0.02, 1.9, 6), wood, Vector3(0, 0.45, 0))        # held a third of the way along
			Shapes.part(self, Shapes.cyl(0.022, 0.022, 0.06, 6), iron, Vector3(0, 1.37, 0))
			Shapes.part(self, Shapes.cyl(0.022, 0.022, 0.06, 6), iron, Vector3(0, -0.47, 0))
			_markers(Vector3(0, 0.9, 0), Vector3(0, 1.4, 0))
		"fork":
			Shapes.part(self, Shapes.cyl(0.017, 0.02, 1.9, 6), wood, Vector3(0, 0.4, 0))
			Shapes.part(self, Shapes.box(0.14, 0.022, 0.022), iron, Vector3(0, 1.36, 0))
			for x in [-0.06, 0.0, 0.06]:
				Shapes.part(self, Shapes.cyl(0.004, 0.007, 0.3, 4), iron, Vector3(x, 1.52, 0))   # the tines
			_markers(Vector3(0, 1.2, 0), Vector3(0, 1.67, 0))
		"bill":
			Shapes.part(self, Shapes.cyl(0.019, 0.022, 2.0, 6), wood, Vector3(0, 0.25, 0))
			Shapes.part(self, Shapes.box(0.07, 0.3, 0.012), steel, Vector3(0.035, 1.38, 0))       # the broad blade
			var hook := Shapes.part(self, Shapes.box(0.1, 0.04, 0.012), steel, Vector3(0.09, 1.52, 0))
			hook.rotation.z = -0.6
			var bspike := PrismMesh.new()
			bspike.size = Vector3(0.03, 0.12, 0.012)
			var bs := Shapes.part(self, bspike, steel, Vector3(-0.05, 1.36, 0))             # a spike out of its back
			bs.rotation.z = PI * 0.5
			_markers(Vector3(0, 1.15, 0), Vector3(0.06, 1.58, 0))
		"poleaxe":
			Shapes.part(self, Shapes.cyl(0.02, 0.022, 2.0, 6), wood, Vector3(0, 0.25, 0))
			Shapes.part(self, Shapes.box(0.09, 0.06, 0.06), steel, Vector3(-0.07, 1.3, 0))        # the hammer
			Shapes.part(self, Shapes.box(0.14, 0.17, 0.012), steel, Vector3(0.1, 1.3, 0))         # the axe
			var pspike := PrismMesh.new()
			pspike.size = Vector3(0.045, 0.26, 0.03)
			Shapes.part(self, pspike, steel, Vector3(0, 1.48, 0))
			Shapes.part(self, Shapes.cyl(0.026, 0.026, 0.2, 6), iron, Vector3(0, 1.17, 0))       # langets
			_markers(Vector3(0, 1.15, 0), Vector3(0, 1.6, 0))
		"estoc":
			Shapes.part(self, Shapes.box(0.024, 1.0, 0.018), steel, Vector3(0, 0.09 + 0.5, 0))   # a stiff square needle
			var et := PrismMesh.new()
			et.size = Vector3(0.024, 0.12, 0.018)
			Shapes.part(self, et, steel, Vector3(0, 1.15, 0))
			Shapes.part(self, Shapes.box(0.26, 0.025, 0.03), iron, Vector3(0, 0.075, 0))
			Shapes.part(self, Shapes.cyl(0.018, 0.02, 0.28, 6), leather, Vector3(0, -0.075, 0))
			Shapes.part(self, Shapes.sphere(0.032), iron, Vector3(0, -0.235, 0))
			_markers(Vector3(0, 0.14, 0), Vector3(0, 1.21, 0))
		"sabre":
			Shapes.part(self, Shapes.cyl(0.016, 0.018, 0.14, 6), leather, Vector3(0, 0.0, 0))
			Shapes.part(self, Shapes.box(0.13, 0.02, 0.03), iron, Vector3(0, 0.08, 0))
			Shapes.part(self, Shapes.sphere(0.024), iron, Vector3(0, -0.08, 0))
			var at := Vector2(0, 0.09)
			for n in 4:   # the blade curves back from the edge toward its point
				var a := 0.09 * n
				var d := Vector2(-sin(a), cos(a))
				var seg := Shapes.part(self, Shapes.box(0.038 - n * 0.004, 0.2, 0.007), steel, Vector3(at.x + d.x * 0.1, at.y + d.y * 0.1, 0))
				seg.rotation.z = a
				at += d * 0.2
			_markers(Vector3(0, 0.12, 0), Vector3(at.x, at.y, 0))
		"longsword":
			# the cross sits on the right fist and the left takes the rest of the grip, down to the pommel
			Shapes.part(self, Shapes.box(0.05, 0.92, 0.009), steel, Vector3(0, 0.09 + 0.46, 0))
			var lt := PrismMesh.new()
			lt.size = Vector3(0.05, 0.1, 0.009)
			Shapes.part(self, lt, steel, Vector3(0, 1.06, 0))
			Shapes.part(self, Shapes.box(0.24, 0.025, 0.032), iron, Vector3(0, 0.075, 0))
			Shapes.part(self, Shapes.cyl(0.018, 0.02, 0.26, 6), leather, Vector3(0, -0.065, 0))
			Shapes.part(self, Shapes.sphere(0.03), iron, Vector3(0, -0.215, 0))
			_markers(Vector3(0, 0.14, 0), Vector3(0, 1.11, 0))
		"greatsword":
			Shapes.part(self, Shapes.box(0.058, 1.05, 0.01), steel, Vector3(0, 0.095 + 0.525, 0))
			var gtip := PrismMesh.new()
			gtip.size = Vector3(0.058, 0.12, 0.01)
			Shapes.part(self, gtip, steel, Vector3(0, 1.205, 0))
			Shapes.part(self, Shapes.box(0.32, 0.03, 0.035), iron, Vector3(0, 0.078, 0))              # wide crossguard, on the right fist
			Shapes.part(self, Shapes.cyl(0.019, 0.021, 0.3, 6), leather, Vector3(0, -0.085, 0))       # a grip for two hands and no more
			Shapes.part(self, Shapes.sphere(0.034), iron, Vector3(0, -0.255, 0))
			_markers(Vector3(0, 0.145, 0), Vector3(0, 1.265, 0))
		_:
			Shapes.part(self, Shapes.box(0.048, BLADE_LEN - 0.1, 0.008), steel, Vector3(0, 0.1 + (BLADE_LEN - 0.1) * 0.5, 0))
			var stip := PrismMesh.new()
			stip.size = Vector3(0.048, 0.1, 0.008)
			Shapes.part(self, stip, steel, Vector3(0, BLADE_LEN + 0.05, 0))
			Shapes.part(self, Shapes.box(0.2, 0.025, 0.03), iron, Vector3(0, 0.09, 0))
			Shapes.part(self, Shapes.cyl(0.016, 0.018, 0.16, 6), leather, Vector3.ZERO)
			Shapes.part(self, Shapes.sphere(0.028), iron, Vector3(0, -0.095, 0))
			_markers(Vector3(0, 0.12, 0), Vector3(0, BLADE_LEN + 0.1, 0))


## A blade's point, its base at at_y - h/2.
func _point_on(w: float, h: float, mat: Material, at_y: float) -> void:
	var p := PrismMesh.new()
	p.size = Vector3(w, h, 0.006)
	Shapes.part(self, p, mat, Vector3(0, at_y, 0))


func _markers(b: Vector3, t: Vector3) -> void:
	var base := Marker3D.new()
	base.name = "Base"
	base.position = b
	add_child(base)
	var tip_m := Marker3D.new()
	tip_m.name = "Tip"
	tip_m.position = t
	add_child(tip_m)


func base_point() -> Vector3:
	return ($Base as Node3D).global_position


func tip_point(extend := 0.0) -> Vector3:
	var b := base_point()
	var t := ($Tip as Node3D).global_position
	return t + (t - b).normalized() * extend
