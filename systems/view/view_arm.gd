class_name ViewArm
extends RefCounted
## Works an arm back from a hand that holds something, for arms seen from their owner's eyes. The
## hand is where the weapon puts it (HandSeat). The forearm runs on from it, bent at the wrist by
## what the move says (ViewMoves settles a bend for each wrist at each key, to where the elbow
## would rest) and never further than a wrist bends; the forearm rolls with the hand, so a wrist is
## bent but never wrung. An elbow that would still show is tucked under the bottom of the view or
## past its side, whichever is nearer, as far as the wrist allows. The upper arm runs on from the
## elbow out of the view: a shoulder is never seen.
##
## The eye is at the origin of the space the hand is given in.

## Degrees a wrist bends each way: toward the palm, the back of the hand, the thumb, the little finger.
const WRIST_MOST := {"palm": 50.0, "back": 45.0, "thumb": 18.0, "little": 32.0}
const HIDDEN_BY := 0.05   # metres an elbow is kept beyond the edge of the view: an arm is thick there


## Where the elbow is for a hand. set: the bend the move gives this wrist, in degrees (x toward the
## back of the hand, y toward the thumb; negative toward the palm and the little finger). below,
## beside: the two ways out of the view for this arm, unit vectors square to the planes through
## the eye that bound the view underneath and on the arm's own side (ViewHold.ways_out).
## Returns "elbow" (its place), "bend" (the bend the wrist ends up with) and "seen" (whether the
## elbow shows all the same).
static func elbow(arm: ArmBones, hand: Transform3D, set: Vector2, below: Vector3, beside: Vector3) -> Dictionary:
	var bend := within_wrist(set)
	var way := way_for(arm, hand, bend)
	var hide := way_out(hand.origin + way * arm.forearm, below, beside)
	var need := (HIDDEN_BY - hide.dot(hand.origin)) / arm.forearm   # how far along the way out the forearm must lean
	var leans := hide.dot(way)
	if leans < need:
		var off := way.angle_to(hide) - acos(clampf(need, -1.0, 1.0))
		var toward := (hide - way * leans).normalized()
		bend = within_wrist(bend_toward(arm, hand, way * cos(off) + toward * sin(off)))
		way = way_for(arm, hand, bend)
	var at := hand.origin + way * arm.forearm
	return {"elbow": at, "bend": bend, "seen": not hidden(at, below, beside)}


## The way from a wrist to its elbow for a bend of the wrist: a unit vector.
static func way_for(arm: ArmBones, hand: Transform3D, bend: Vector2) -> Vector3:
	var straight := (hand.basis * -arm.along).normalized()
	if bend.length() < 1e-4:
		return straight
	var side := (hand.basis * (arm.back * bend.x + arm.to_thumb * bend.y)).normalized()
	return straight * cos(deg_to_rad(bend.length())) + side * sin(deg_to_rad(bend.length()))


## The bend of a wrist that would send its forearm off along `way` (from the wrist to the elbow).
static func bend_toward(arm: ArmBones, hand: Transform3D, way: Vector3) -> Vector2:
	var straight := (hand.basis * -arm.along).normalized()
	var off := straight.angle_to(way.normalized())
	if off < 1e-4:
		return Vector2.ZERO
	var side := (way - straight * way.dot(straight)).normalized()
	return Vector2(side.dot(hand.basis * arm.back), side.dot(hand.basis * arm.to_thumb)) * rad_to_deg(off)


## Whether a place is out of the view by an arm's thickness: under it, past its side, or behind the eye.
static func hidden(place: Vector3, below: Vector3, beside: Vector3) -> bool:
	return maxf(below.dot(place), beside.dot(place)) >= HIDDEN_BY - 0.002 or place.z > -0.02


## The way out of the view nearest a place: of all the planes through the eye that touch the view
## along its bottom corner on one side (from the one underneath round to the one beside), the one
## the place is furthest beyond, or least short of.
static func way_out(place: Vector3, below: Vector3, beside: Vector3) -> Vector3:
	var across := (beside - below * beside.dot(below)).normalized()
	var round := clampf(atan2(place.dot(across), place.dot(below)), 0.0, below.angle_to(beside))
	return below * cos(round) + across * sin(round)


## A wrist's bend held to what a wrist does (WRIST_MOST), keeping its direction.
static func within_wrist(bend: Vector2) -> Vector2:
	var strain := strain_of(bend)
	return bend / strain if strain > 1.0 else bend


## How near its limits a wrist is: 0 straight, 1 at a limit, more past it.
static func strain_of(bend: Vector2) -> float:
	var back: float = bend.x / (WRIST_MOST.back if bend.x > 0.0 else WRIST_MOST.palm)
	var thumb: float = bend.y / (WRIST_MOST.thumb if bend.y > 0.0 else WRIST_MOST.little)
	return sqrt(back * back + thumb * thumb)


## The whole arm for a hand: "upperarm", "lowerarm" and "hand" (each bone's place), and what
## elbow() gives.
static func solve(arm: ArmBones, hand: Transform3D, set: Vector2, below: Vector3, beside: Vector3) -> Dictionary:
	var found := elbow(arm, hand, set, below, beside)
	var joint: Vector3 = found.elbow
	var hand_rest: Transform3D = arm.rest.hand
	var fore_rest: Transform3D = arm.rest.lowerarm
	var upper_rest: Transform3D = arm.rest.upperarm
	# the forearm as the hand would carry it with the wrist straight, then swung to where it lies:
	# a swing has no roll in it, so the forearm keeps the hand's roll
	var carried := hand.basis * hand_rest.basis.inverse()
	var fore := _swung(carried * fore_rest.basis, carried * (hand_rest.origin - fore_rest.origin), hand.origin - joint)
	# the upper arm runs from the elbow straight out of the view, and a little back toward the body
	var top := joint + (below * 0.8 + beside * 0.45 + Vector3(0, 0, 0.3)).normalized() * arm.upper
	var carried_on := fore * fore_rest.basis.inverse()
	var upper := _swung(carried_on * upper_rest.basis, carried_on * (fore_rest.origin - upper_rest.origin), joint - top)
	found["upperarm"] = Transform3D(upper, top)
	found["lowerarm"] = Transform3D(fore, joint)
	found["hand"] = hand
	return found


## A bone's frame swung, by the shortest way, so that the way it runs comes to lie along `to`.
static func _swung(frame: Basis, runs: Vector3, to: Vector3) -> Basis:
	var a := runs.normalized()
	var b := to.normalized()
	if a.dot(b) < -0.9999:
		var any := a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized()
		return Basis(any, PI) * frame
	return Basis(Quaternion(a, b)) * frame
