class_name ViewHold
extends RefCounted
## The ways a thing is held in the first-person view. There are four, and every weapon and shield
## is held in one of them, so a hand always closes the same way on the same kind of handle:
##   one_hand   a sword, an axe, a mace, a knife: the right hand on its grip
##   two_hand   a long sword: both hands on its grip, the left below the right
##   pole       a spear, a staff, a halberd: the right hand at the butt end, the left up the haft
##   shield     any shield: the left hand on the bar behind it, the forearm lying along its back
## A hold says where along the handle each hand is and how the handle slants across its palm
## (HandSeat); the thumb is always toward the blade, the point, or the shield's top. The right
## hand's knuckles face the way the edge does. An off hand (the left, on a long sword or a haft)
## sits round the handle wherever its wrist is easiest: a move settles that for each of its keys
## (ViewMoves), as a haft turns in the forward hand while the rear one steers it.
##
## Places are in the eye's frame: x to the right, y up, -z ahead, metres.

const ONE_HAND := "one_hand"
const TWO_HAND := "two_hand"
const POLE := "pole"
const SHIELD := "shield"

const HANDS := {
	"one_hand": {"r": {"up": -0.01, "tilt": 30.0, "turn": 0.0}},
	"two_hand": {"r": {"up": -0.024, "tilt": 30.0, "turn": 0.0}, "l": {"up": -0.155, "tilt": 20.0, "turn": -60.0}},
	"pole": {"r": {"up": 0.0, "tilt": 20.0, "turn": 0.0}, "l": {"up": 0.46, "tilt": 30.0, "turn": -10.0}},
	"shield": {"l": {"up": 0.0, "tilt": 20.0, "turn": 0.0}},
}

## Where the right arm hangs from, in the eye's frame, and its mirror the left: a shoulder is below
## and beside the eye and a little behind it. An elbow rests where an arm hanging from there would
## put it (the upper arm and forearm folding between shoulder and wrist, the elbow hanging down
## and out), so a forearm comes into view from below on its own side and points away from the
## eye, as a man sees his own. A hand further off than the arm reaches draws the shoulder after it.
const SHOULDER := Vector3(0.2, -0.14, -0.02)
const ELBOW_HANGS := Vector3(0.5, -1.0, 0.2)   # the way an elbow leans off the line from shoulder to wrist
const REACH := 0.94                            # of the arm's length: as straight as an arm is held
## The weapon, the shield and the arms are drawn through a lens of their own: this many degrees
## top to bottom, whatever the game's field of view is set to (ViewModel). It is narrower than the
## game's usual view, so hands and hilts are seen large and near, as first-person melee games show
## them, and they look the same at every setting. Every hold and move is worked out against this view.
const VIEW_FOV := 62.0
const VIEW_ASPECT := 16.0 / 9.0
## How much of its depth before the eye the weapon, the shield and the arms keep where what hides
## what is decided (ViewModel): they are drawn where they are, but counted nearer, so that a wall
## you stand against, which a blade reaches into, does not cut the blade off. With the eye seeing
## from EYE_NEAR on, nothing held counts as deeper than COUNTED_WITHIN: less than a body's own
## breadth, which is as near as anything gets to the eye.
const DEPTH_KEPT := 0.85
const EYE_NEAR := 0.03
const COUNTED_WITHIN := EYE_NEAR / (1.0 - DEPTH_KEPT)

## Where a shield's bar is behind its board, in the shield's own frame (face +z, top +y), and the
## bar's thickness. The hand holds it upright, the back of the hand to the board.
const SHIELD_BAR := Vector3(0.0, 0.0, -0.105)
const SHIELD_BAR_RADIUS := 0.014
const USUAL := {"r": 0.019, "l": 0.019}   # a handle's thickness, for working a hold out before any weapon is known


static func has(hold: String) -> bool:
	return HANDS.has(hold)


static func hands(hold: String) -> Dictionary:
	return HANDS[hold]


## Where an elbow rests for a wrist at a place: where an arm hanging from its shoulder puts it,
## and if it would show there, leant the least way that takes it out of the view.
static func rest_elbow(side: String, wrist: Vector3, arm: ArmBones, fov := VIEW_FOV, aspect := VIEW_ASPECT) -> Vector3:
	var mirror := Vector3(-1, 1, 1) if side == "l" else Vector3.ONE
	var top := SHOULDER * mirror
	var to := wrist - top
	var reach := (arm.upper + arm.forearm) * REACH
	if to.length() > reach:
		top += to.normalized() * (to.length() - reach)
		to = wrist - top
	var along := to.normalized()
	var span := maxf(to.length(), absf(arm.upper - arm.forearm) + 0.01)
	var leans := ELBOW_HANGS * mirror
	leans = (leans - along * leans.dot(along)).normalized()
	var fold := clampf((arm.upper * arm.upper + span * span - arm.forearm * arm.forearm) / (2.0 * arm.upper * span), -1.0, 1.0)
	var hangs := top + along * arm.upper * fold + leans * arm.upper * sqrt(1.0 - fold * fold)
	var out_by := ways_out(side, fov, aspect)
	var way := (hangs - wrist).normalized()
	var hide := ViewArm.way_out(hangs, out_by[0], out_by[1])
	var need := (ViewArm.HIDDEN_BY - hide.dot(wrist)) / arm.forearm
	if hide.dot(way) < need:
		var off := way.angle_to(hide) - acos(clampf(need, -1.0, 1.0))
		way = way * cos(off) + (hide - way * hide.dot(way)).normalized() * sin(off)
	return wrist + way * arm.forearm


## The two ways out of the view for an arm (ViewArm.elbow): unit vectors square to the planes
## through the eye that bound the view underneath, and on that arm's own side.
static func ways_out(side: String, fov := VIEW_FOV, aspect := VIEW_ASPECT) -> Array[Vector3]:
	var half := deg_to_rad(fov * 0.5)
	var half_across := atan(tan(half) * aspect)
	return [Vector3(0.0, -cos(half), sin(half)), Vector3(cos(half_across) * (-1.0 if side == "l" else 1.0), 0.0, sin(half_across))]


## Where a place on the weapon or the arms (in the eye's frame) is seen to be through a camera of
## another field of view than their lens: as far off, and where it shows on the screen. A blow
## lands where the weapon is seen to pass, and sparks fly from where it is seen to be.
static func seen_at(place: Vector3, camera_fov: float) -> Vector3:
	var wider := tan(deg_to_rad(camera_fov * 0.5)) / tan(deg_to_rad(VIEW_FOV * 0.5))
	return Vector3(place.x * wider, place.y * wider, place.z)


## Whether a place is inside the view.
static func in_view(place: Vector3, fov := VIEW_FOV, aspect := VIEW_ASPECT) -> bool:
	if place.z > -0.03:
		return false
	var half := -place.z * tan(deg_to_rad(fov * 0.5))
	return absf(place.y) < half and absf(place.x) < half * aspect


## How deep before the eye a thing held is counted to be, where what hides what is decided, for
## how deep it is drawn (metres): what DEPTH_KEPT leaves of it, and never more than COUNTED_WITHIN.
static func counted_depth(depth: float) -> float:
	return EYE_NEAR / (1.0 - (1.0 - EYE_NEAR / depth) * DEPTH_KEPT)


## How far out of the view a place is, in metres, square to the edge it is nearest (negative: so
## far inside it). A place behind the eye is out of it altogether.
static func out_of_view(place: Vector3, fov := VIEW_FOV, aspect := VIEW_ASPECT) -> float:
	if place.z > -0.02:
		return INF
	var half := deg_to_rad(fov * 0.5)
	var half_across := atan(tan(half) * aspect)
	var over_or_under := absf(place.y) * cos(half) + place.z * sin(half)
	var beside := absf(place.x) * cos(half_across) + place.z * sin(half_across)
	return maxf(over_or_under, beside)


## Where a hand bone is on a weapon held this way. arms: an ArmBones for each side. turn: degrees
## the hand sits round the handle from the edge (its seat's own, if none is given).
static func hand(hold: String, side: String, weapon: Transform3D, radius: float, arms: Dictionary, turn := INF) -> Transform3D:
	var seat: Dictionary = HANDS[hold][side]
	return HandSeat.hand(arms[side] as ArmBones, weapon, float(seat.up), radius, float(seat.tilt), float(seat.turn) if is_inf(turn) else turn)


## Each arm that holds a weapon placed so (ViewMoves: its frame "at", and for each side the bend
## of its wrist "bend" and how far round the handle an off hand sits "turn"), by side
## (ViewArm.solve). radii: how thick the handle is where each hand holds it, by side (USUAL for a
## weapon not yet measured).
static func arms_on(hold: String, placed: Dictionary, radii: Dictionary, arms: Dictionary, fov := VIEW_FOV, aspect := VIEW_ASPECT) -> Dictionary:
	var out := {}
	var bends: Dictionary = placed.get("bend", {})
	var turns: Dictionary = placed.get("turn", {})
	for side: String in HANDS[hold]:
		var out_by := ways_out(side, fov, aspect)
		var at := hand(hold, side, placed.at, float(radii[side]), arms, float(turns.get(side, INF)))
		out[side] = ViewArm.solve(arms[side] as ArmBones, at, bends.get(side, Vector2.ZERO), out_by[0], out_by[1])
	return out


## The frame the left hand holds on a shield placed so (its face +z, its top +y).
static func shield_bar(shield: Transform3D) -> Transform3D:
	return shield * Transform3D(Basis(Vector3.UP, PI), SHIELD_BAR)


## The arm that holds a shield: its hand on the bar and its forearm along the board's back,
## wherever the shield is.
static func arm_on_shield(shield: Transform3D, arms: Dictionary, fov := VIEW_FOV, aspect := VIEW_ASPECT) -> Dictionary:
	var out_by := ways_out("l", fov, aspect)
	return ViewArm.solve(arms.l as ArmBones, hand(SHIELD, "l", shield_bar(shield), SHIELD_BAR_RADIUS, arms), Vector2.ZERO, out_by[0], out_by[1])


## How thick a weapon's handle is where each hand of a hold holds it, by side. points: the
## weapon's own vertices.
static func handle_radii(hold: String, points: PackedVector3Array) -> Dictionary:
	var out := {}
	for side: String in HANDS[hold]:
		out[side] = HandSeat.radius_of(points, float(HANDS[hold][side].up))
	return out
