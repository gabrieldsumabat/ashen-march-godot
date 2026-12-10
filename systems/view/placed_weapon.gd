class_name PlacedWeapon
extends RefCounted
## A weapon where a move puts it in the eye's frame (ViewMoves): its frame, and for each hand that
## holds it the bend of its wrist and how far round the handle it sits.

var at := Transform3D.IDENTITY   # grip at the origin, blade +Y, edge +X
var bend := {}                   # side -> Vector2, the bend of that wrist (ViewArm)
var turn := {}                   # side -> degrees that hand sits round the handle from the edge


func _init(frame := Transform3D.IDENTITY, bends := {}, turns := {}) -> void:
	at = frame
	bend = bends
	turn = turns


## Partway from here to another place: the grip along the straight line, the turn by the shortest
## way, the bends of the wrists evenly.
func between(to: PlacedWeapon, share: float) -> PlacedWeapon:
	var turned := at.basis.get_rotation_quaternion().slerp(to.at.basis.get_rotation_quaternion(), share)
	return PlacedWeapon.new(Transform3D(Basis(turned), at.origin.lerp(to.at.origin, share)), _bends_to(to, share), _turns_to(to, share))


## Moved and turned a little as a whole (a step's bob, a jolt): its wrists as they were.
func nudged(by: Transform3D) -> PlacedWeapon:
	return PlacedWeapon.new(by * at, bend, turn)


func _bends_to(to: PlacedWeapon, share: float) -> Dictionary:
	var out := {}
	for side: String in bend:
		out[side] = (bend[side] as Vector2).lerp(to.bend.get(side, Vector2.ZERO), share)
	return out


func _turns_to(to: PlacedWeapon, share: float) -> Dictionary:
	var out := {}
	for side: String in turn:
		out[side] = rad_to_deg(lerp_angle(deg_to_rad(float(turn[side])), deg_to_rad(float(to.turn.get(side, turn[side]))), share))
	return out
