class_name Sword
extends Node3D
## A hand weapon as it is held: grip at the origin, striking end along local +Y, its edge toward
## +X. Its shape is forged (forge/arms.py, assets/gear/<kind>.gltf); the markers "Base" and "Tip"
## span the part that strikes, and are where they were when the weapons were built in blocks, so
## reach is what it was.
## Kinds (ItemDb "model"): sword, axe, spear, halberd, greatsword, longsword, knife, seax, rondel,
## cudgel, mace, hammer, staff, fork, bill, poleaxe, estoc, sabre.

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


## The part of each kind that strikes: [base, tip].
const STRIKES := {
	"sword": [Vector3(0, 0.12, 0), Vector3(0, BLADE_LEN + 0.1, 0)],
	"axe": [Vector3(0.12, 0.4, 0), Vector3(0.22, 0.62, 0)],
	"spear": [Vector3(0, 1.0, 0), Vector3(0, 1.72, 0)],
	"halberd": [Vector3(0, 0.95, 0), Vector3(0.12, 1.58, 0)],
	"knife": [Vector3(0, 0.06, 0), Vector3(0, 0.26, 0)],
	"seax": [Vector3(0, 0.07, 0), Vector3(0, 0.4, 0)],
	"rondel": [Vector3(0, 0.06, 0), Vector3(0, 0.32, 0)],
	"cudgel": [Vector3(0, 0.25, 0), Vector3(0, 0.58, 0)],
	"mace": [Vector3(0, 0.4, 0), Vector3(0, 0.6, 0)],
	"hammer": [Vector3(0.04, 0.42, 0), Vector3(0.08, 0.6, 0)],
	"staff": [Vector3(0, 0.9, 0), Vector3(0, 1.4, 0)],
	"fork": [Vector3(0, 1.2, 0), Vector3(0, 1.67, 0)],
	"bill": [Vector3(0, 1.15, 0), Vector3(0.06, 1.58, 0)],
	"poleaxe": [Vector3(0, 1.15, 0), Vector3(0, 1.6, 0)],
	"estoc": [Vector3(0, 0.14, 0), Vector3(0, 1.21, 0)],
	"sabre": [Vector3(0, 0.12, 0), Vector3(-0.107, 0.879, 0)],
	"longsword": [Vector3(0, 0.14, 0), Vector3(0, 1.11, 0)],
	"greatsword": [Vector3(0, 0.145, 0), Vector3(0, 1.265, 0)],
}


func _init(k := "sword") -> void:
	kind = k if STRIKES.has(k) else "sword"
	var forged: Node3D = (load("res://assets/gear/%s.gltf" % kind) as PackedScene).instantiate()
	for part: Node in forged.find_children("*", "MeshInstance3D", true, false):   # its meshes are this node's own, as the block ones were
		var at := (part as Node3D).transform
		part.get_parent().remove_child(part)
		part.owner = null
		add_child(part)
		(part as Node3D).transform = at
	forged.free()
	_markers(STRIKES[kind][0], STRIKES[kind][1])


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


## Every vertex of the weapon, in its own frame: for measuring it (ViewHold.handle_radii).
func points() -> PackedVector3Array:
	var out := PackedVector3Array()
	for child in get_children():
		var part := child as MeshInstance3D
		if part == null or part.mesh == null:
			continue
		for surface in part.mesh.get_surface_count():
			for vertex: Vector3 in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				out.append(part.transform * vertex)
	return out
