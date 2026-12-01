class_name HandSeat
extends RefCounted
## Where a handle lies in a hand that holds it. There is one way a fist closes on a handle: the
## handle crosses the palm under the knuckles, slanted so that its end by the thumb leans toward
## the fingers, and rests on the palm's skin, so a thicker handle lies further from the bone. What
## is held is a frame with its origin on the handle's middle line, +Y along the handle toward the
## thumb's end (a blade, a point, a shield's top) and +X the way its edge faces: the knuckles' way.
##
## A hold (ViewHold) says only where along the handle each hand is, how steeply the handle slants
## across its palm, and how far round the handle from the edge its knuckles sit. Every weapon of a
## kind is then held alike, whatever its shape.

const UNDER_KNUCKLES := 0.085   # metres from the wrist along the hand: where the handle crosses the palm's middle
const PALM := 0.030             # metres from the hand bone to the palm's skin, pressed on a handle
const ABOVE := 0.054            # metres a fist covers along a handle from its seat toward the thumb,
const BELOW := 0.043            # and toward the little finger


## What is held, in the hand's own frame. tilt: degrees the handle slants across the palm. turn:
## degrees the knuckles sit round the handle from the edge.
static func frame(arm: ArmBones, radius: float, tilt := 30.0, turn := 0.0) -> Transform3D:
	var slant := deg_to_rad(tilt)
	var blade := arm.to_thumb * cos(slant) + arm.along * sin(slant)
	var knuckles := arm.along * cos(slant) - arm.to_thumb * sin(slant)
	var held := Basis(knuckles, blade, knuckles.cross(blade)) * Basis(Vector3.UP, -deg_to_rad(turn))
	return Transform3D(held, arm.along * UNDER_KNUCKLES - arm.back * (PALM + radius))


## Where the hand bone is for a thing held up metres along its handle from its own origin, in
## whatever space the thing is given in.
static func hand(arm: ArmBones, held: Transform3D, up: float, radius: float, tilt := 30.0, turn := 0.0) -> Transform3D:
	return held * Transform3D(Basis.IDENTITY, Vector3(0.0, up, 0.0)) * frame(arm, radius, tilt, turn).affine_inverse()


## How thick a handle is where a fist holds it: the mean distance of its surface from its middle
## line (local +Y), over the fist's width about `up`. points: the weapon's own vertices. A long
## plain haft has none there: then it is as thick as it is at the nearest places above and below
## that it has any. A weapon with nothing to go by is given the usual.
static func radius_of(points: PackedVector3Array, up: float, usual := 0.019) -> float:
	var sum := 0.0
	var count := 0
	var below := Vector2(-INF, usual)   # the nearest of the handle under the fist: how high, how thick
	var above := Vector2(INF, usual)
	for point in points:
		var out := Vector2(point.x, point.z).length()
		if out > 0.045:   # a cross, a lug, a head: not the handle
			continue
		if point.y < up - BELOW:
			if point.y > below.x:
				below = Vector2(point.y, out)
		elif point.y > up + ABOVE:
			if point.y < above.x:
				above = Vector2(point.y, out)
		else:
			sum += out
			count += 1
	if count >= 6:
		return sum / count
	if is_inf(below.x) and is_inf(above.x):
		return usual
	if is_inf(below.x) or is_inf(above.x):
		return above.y if is_inf(below.x) else below.y
	return lerpf(below.y, above.y, (up - below.x) / (above.x - below.x))
