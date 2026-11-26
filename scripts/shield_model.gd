class_name ShieldModel
extends Node3D
## A shield built in blocks, as the weapons are (Sword): its face toward local +Z, its top up +Y,
## the grip at the origin. Shapes (ItemDb "shape"): buckler, round, kite, heater. paint: the face's
## colour (a gang's, a faction's; the item's own "col" without one). mark: "cross" (the Order's red
## cross), "fess" (a pale band across, the Duke's Host) or "".

const THICK := 0.03
## half the height above the grip (how far its top stands over the fist), for holding it up to the eyes
const ABOVE := {"buckler": 0.16, "round": 0.37, "kite": 0.5, "heater": 0.3}

var shape := "round"
var face := Vector3.ZERO   # the middle of its face, local: where blows meet it


static func for_item(item: Item, paint := Color(0, 0, 0, 0), mark := "") -> ShieldModel:
	var d := item.def()
	var col: Color = paint if paint.a > 0.0 else Color(str(d.get("col", "6b4a2b")))
	return ShieldModel.new(str(d.get("shape", "round")), col, mark)


func _init(s := "round", paint := Color("6b4a2b"), mark := "") -> void:
	shape = s
	var steel := Sword.crunchy(Color(0.6, 0.61, 0.62), 16, 0.75, 1.0)
	steel.metallic = 0.6
	steel.roughness = 0.45
	var iron := Sword.crunchy(Color(0.3, 0.29, 0.28))
	iron.metallic = 0.5
	var leather := Sword.crunchy(Color(0.24, 0.16, 0.1))
	var wood := Sword.crunchy(paint, 16, 0.72, 1.0)
	var top := float(ABOVE.get(shape, 0.37))
	match shape:
		"buckler":
			_disc(0.16, 0.02, steel, Vector3.ZERO)
			_disc(0.165, 0.012, iron, Vector3(0, 0, -0.004))
			_boss(0.055, steel, 0.012)
		"round":
			_disc(0.37, THICK, wood, Vector3.ZERO)
			_disc(0.38, 0.016, iron, Vector3(0, 0, -0.006))                  # the rim
			for x in [-0.13, 0.13]:
				_part(_box(0.012, 0.66, 0.004), Sword.crunchy(paint.darkened(0.35)), Vector3(x, 0, THICK * 0.5))   # planks
			_boss(0.075, steel, THICK * 0.5)
		"kite":
			_part(_box(0.5, 0.3, THICK), wood, Vector3(0, 0.1, 0))
			_disc(0.25, THICK, wood, Vector3(0, 0.25, 0))                    # the rounded top
			_point(0.5, 0.56, wood, -0.05)
		"heater":
			_part(_box(0.56, 0.28, THICK), wood, Vector3(0, 0.16, 0))
			_point(0.56, 0.42, wood, 0.02)
	_mark(mark, top, paint)
	# the back: a grip bar and straps, what you see of it in your own hand
	_part(_box(0.14, 0.035, 0.03), leather, Vector3(0, 0, -THICK * 0.5 - 0.015))
	if shape in ["kite", "heater"]:
		_part(_box(0.05, 0.22, 0.012), leather, Vector3(0, 0.12, -THICK * 0.5 - 0.006))
	face = Vector3(0, 0.0 if shape in ["buckler", "round"] else 0.08, THICK * 0.5)


func _mark(mark: String, top: float, paint: Color) -> void:
	var z := THICK * 0.5 + 0.004
	match mark:
		"cross":
			var red := Sword.crunchy(Color("a3221c"))
			_part(_box(0.07, top * 1.7, 0.006), red, Vector3(0, top * 0.05 - 0.05, z))
			_part(_box(top * 0.9, 0.07, 0.006), red, Vector3(0, top * 0.35, z))
		"fess":
			_part(_box(top * 1.25, 0.09, 0.006), Sword.crunchy(paint.lightened(0.55)), Vector3(0, top * 0.25, z))


func _point(w: float, h: float, mat: Material, at_y: float) -> void:
	## the tapering lower half of a kite or a heater, point down
	var p := PrismMesh.new()
	p.size = Vector3(w, h, THICK)
	var mi := _part(p, mat, Vector3(0, at_y - h * 0.5, 0))
	mi.rotation.z = PI


func _disc(r: float, h: float, mat: Material, at: Vector3) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 1
	var mi := _part(c, mat, at)
	mi.rotation.x = PI * 0.5   # its axis along Z: the face looks out
	return mi


func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


func _boss(r: float, mat: Material, z: float) -> void:
	## the iron dome in the middle of the face
	var s := SphereMesh.new()
	s.radius = r
	s.height = r
	s.radial_segments = 8
	s.rings = 3
	s.is_hemisphere = true
	var mi := _part(s, mat, Vector3(0, 0, z))
	mi.rotation.x = PI * 0.5


func _part(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


## Strapped to a man's left forearm (Raider): the face out from the back of the arm, the top
## toward the hand, as the sword-and-shield guard holds it up across the body.
static func strap(skel: Skeleton3D, shield: ShieldModel) -> void:
	var la := skel.find_bone("lowerarm_l")
	var ha := skel.find_bone("hand_l")
	if la < 0 or ha < 0:
		return
	var rest := skel.get_bone_global_rest(la)
	var inv := rest.basis.orthonormalized().inverse()
	var along: Vector3 = inv * (skel.get_bone_global_rest(ha).origin - rest.origin)
	var front := Blocky._front(skel)
	var side := Vector3.UP.cross(front).normalized()   # the body's left, where the arm points at rest
	var out := (inv * Vector3.UP).normalized()          # its face: the back of the arm, palm down at rest
	var up := (inv * side).cross(out).normalized()     # its top: across the forearm, which lies level in the guard
	var x := up.cross(out).normalized()
	shield.transform = Transform3D(Basis(x, up, out), along * 0.55 + out.normalized() * 0.06)
	Blocky._attach(skel, "lowerarm_l").add_child(shield)
