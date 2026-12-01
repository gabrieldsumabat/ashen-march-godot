class_name Stroke
extends RefCounted
## The course of a blow once it is let go, as you see the weapon make it. A blow's keys say where
## it is drawn, meets its mark, is spent and settles (ViewMoves); this says where the weapon is
## between them: through the strike, through the follow-through as the wrist turns over, and on
## the way back to the ready.
##
## A blow that crosses the body comes home as it is spent: the hand ends near you and low, as an
## arm folds across the chest at the end of a cut, so the elbow behind it stays under the view.
## Spent out at arm's length the hand drops out of sight while the elbow, raised behind it,
## stands up alone in the bottom of the view (the user, 2026-12-01: "it throws off the immersion
## cause the elbow is at an odd angle"). No elbow comes into view anywhere in a blow (tests/view).
##
## heft: the weapon's weight as it is swung (1 an arming sword).

const CARRY := 0.07           # metres the follow-through carries past the end of a cut
const RECOVER_DIP := 0.025    # metres the hands drop on the way back to the ready
const HAULED_IN := 0.02       # metres the weapon comes toward you on the way back
const LEAN := 0.14            # of how far a thrust is driven, the eye goes with it


## The weapon placed so far through its strike (0 to 1 of its time): one arc through the blow's
## first three keys, the blade lagging the hand early on and whipping through, more for a heavier
## weapon.
static func struck(keys: Array, through: float, heft: float) -> Dictionary:
	var gone := swung(through)
	return ViewMoves.along(keys, gone, pow(gone, 1.0 + ViewMoves.WHIP * heft))


## How far along a strike the hand is for the share of its time that has passed, swung as a
## person swings: speed builds into the blow, peaks as it meets its mark and bleeds away.
static func swung(through: float) -> float:
	var y := pow(clampf(through, 0.0, 1.0), 0.85)
	return y * y * y * (y * (y * 6.0 - 15.0) + 10.0)


## The weapon placed so far through its follow-through (0 to 1): its weight carries the arm on
## past the end of the cut, and the wrist turns over as the blow dies, to where it settles.
static func followed(keys: Array, through: float, heft: float) -> Dictionary:
	var on := ((keys[2].at as Transform3D).origin - (keys[1].at as Transform3D).origin).normalized()
	var settling := ViewMoves.between(keys[2], keys[3], through * through * (3.0 - 2.0 * through))
	return _moved(settling, on * CARRY * heft * sin(through * PI))


## The weapon placed so far on its way back to the ready (0 to 1) from where it was: hauled up
## quickly at first, to be back in sight early, and settling slowly, its weight dropping a little
## on the way.
static func brought_back(from: Dictionary, ready: Dictionary, through: float, heft: float) -> Dictionary:
	var back := ViewMoves.between(from, ready, 1.0 - (1.0 - through) * (1.0 - through))
	return _moved(back, Vector3(0.0, -RECOVER_DIP * heft, HAULED_IN) * sin(through * PI))


## How far a weapon has been driven along the line of its blow since it was drawn back, in
## metres: the line being the way it points as it meets its mark. A thrust is all this; a cut
## has little of it.
static func driven(keys: Array, placed: Dictionary) -> float:
	var line := (keys[1].at as Transform3D).basis.y.normalized()
	return ((placed.at as Transform3D).origin - (keys[0].at as Transform3D).origin).dot(line)


## How far the eye goes forward with a thrust, in metres, for where the weapon is: a share of how
## far it has been driven. You lean into a thrust and come back with it. A weapon driven straight
## down the line of sight is otherwise only seen to slide along itself, which hardly shows.
static func leant_in(keys: Array, placed: Dictionary) -> float:
	return maxf(driven(keys, placed), 0.0) * LEAN


static func _moved(placed: Dictionary, by: Vector3) -> Dictionary:
	return ViewMoves.nudged(placed, Transform3D(Basis.IDENTITY, by))
