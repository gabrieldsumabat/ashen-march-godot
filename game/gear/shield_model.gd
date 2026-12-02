class_name ShieldModel
extends Node3D
## A shield as it is held: its face toward local +Z, its top up +Y, the grip at the origin. Its
## shape is forged (forge/arms.py, assets/gear/shield_<shape>.gltf): boards under a painted face,
## a rim, a boss, the grip and straps behind. Shapes (ItemDb "shape"): buckler, round, kite,
## heater. paint: the face's colour (a gang's, a faction's; the item's own "col" without one).
## mark: "cross" (the Order's red cross), "fess" (a pale band across, the Duke's Host) or "".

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
	shape = s if ABOVE.has(s) else "round"
	var forged: Node3D = ForgedPiece.scene("res://assets/gear/shield_%s.gltf" % shape).instantiate()
	for part: Node in forged.find_children("*", "MeshInstance3D", true, false):
		var piece := part as MeshInstance3D
		var at := piece.transform
		piece.get_parent().remove_child(piece)
		piece.owner = null
		add_child(piece)
		piece.transform = at
		var what := str(piece.name).get_slice("_", str(piece.name).get_slice_count("_") - 1)
		if what == "face":
			_painted(piece, paint)
		elif what == "cross" or what == "fess":   # each side's mark is forged on every shield: only its own is shown
			piece.visible = what == mark
			_painted(piece, Color("a3221c") if what == "cross" else paint.lightened(0.55))
	forged.free()
	face = Vector3(0, 0.0 if shape in ["buckler", "round"] else 0.08, THICK * 0.5)


## A forged part is pale so that it takes a colour: its picture stays, tinted.
func _painted(piece: MeshInstance3D, colour: Color) -> void:
	var look := piece.mesh.surface_get_material(0).duplicate() as BaseMaterial3D
	look.albedo_color = colour.lightened(0.25)
	piece.set_surface_override_material(0, look)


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
	var front := CharacterModel.front(skel)
	var side := Vector3.UP.cross(front).normalized()   # the body's left, where the arm points at rest
	var out := (inv * Vector3.UP).normalized()          # its face: the back of the arm, palm down at rest
	var up := (inv * side).cross(out).normalized()     # its top: across the forearm, which lies level in the guard
	var x := up.cross(out).normalized()
	shield.transform = Transform3D(Basis(x, up, out), along * 0.55 + out.normalized() * 0.06)
	var forearm := BoneAttachment3D.new()
	forearm.name = "ShieldArm"
	forearm.bone_name = "lowerarm_l"
	skel.add_child(forearm)
	forearm.add_child(shield)
