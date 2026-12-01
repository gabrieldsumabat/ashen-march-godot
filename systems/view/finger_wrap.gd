class_name FingerWrap
extends RefCounted
## Closes a hand round a handle by its shape rather than by a guessed curl: each finger bone is
## turned on its joint, from an open hand, until its flesh meets the handle, and the next bone
## starts from there. The thumb goes round the other way, beside the first finger. So a
## hand closes snugly on a knife's thin grip and on a poleaxe's thick haft alike, and on a handle
## that lies at any slant across the palm.
##
## Everything is in the hand bone's own frame (ArmBones); the handle is a line (HandSeat.frame: its
## origin and its +Y) and a radius.

## Metres from a finger bone to its skin on the palm's side, pressed against what it holds: the
## bone by the knuckle, the middle one, the tip.
const FLESH: Array[float] = [0.011, 0.009, 0.0065]
const OPEN := -12.0                                  # degrees: a finger laid back, before it closes
const MOST: Array[float] = [95.0, 112.0, 88.0]       # degrees: as far as each joint of a finger bends
## Degrees each finger leans toward the little finger's side at its knuckle as the fist closes:
## closed fingers lie against each other, with no daylight between them.
const GATHER := {"index": 4.0, "middle": 0.0, "ring": -4.0, "pinky": -8.0}
## The thumb: metres from the skin of the handle to the far end of each of its bones (the first
## lies in the ball of the thumb, the others on the handle itself), and degrees each bone slants
## along the handle toward the thumb's end as it goes round: a thumb closes on a handle beside the
## first finger, not across it.
const THUMB_OFF: Array[float] = [0.019, 0.013, 0.01]
const THUMB_SLANT: Array[float] = [22.0, 38.0, 38.0]


## Every finger bone's turn against the bone it hangs from, as a skeleton takes a pose (by the
## bone's name without its side). seat: what is held, in the hand's frame (HandSeat.frame).
static func closed(arm: ArmBones, seat: Transform3D, radius: float) -> Dictionary:
	var out := {}
	for finger in ArmBones.FINGERS:
		_close_finger(arm, finger, seat.origin, seat.basis.y.normalized(), radius, out)
	_close_thumb(arm, seat.origin, seat.basis.y.normalized(), radius, out)
	return out


## Where each bone of a closed hand ends up, in the hand's frame: for checking a grip, and for
## drawing one. turns: what closed() gave.
static func placed(arm: ArmBones, turns: Dictionary) -> Dictionary:
	var out := {"hand": Transform3D.IDENTITY}
	for stem in ArmBones.stems():
		if stem in ["clavicle", "upperarm", "lowerarm", "hand"]:
			continue
		var parent: Transform3D = out[ArmBones.parent_of(stem)]
		var here := arm.against_parent(stem)
		if turns.has(stem):
			here.basis = Basis(turns[stem] as Quaternion)
		out[stem] = parent * here
	return out


## The least distance from the stretch a-b to the line through `on` along `way` (a unit vector).
static func gap(a: Vector3, b: Vector3, on: Vector3, way: Vector3) -> float:
	var run := b - a
	var from := a - on
	var across := run.dot(run) - run.dot(way) * run.dot(way)
	var share := 0.0
	if across > 1e-12:
		share = clampf((run.dot(way) * from.dot(way) - run.dot(from)) / across, 0.0, 1.0)
	var nearest := a + run * share - on
	return (nearest - way * nearest.dot(way)).length()


static func _close_finger(arm: ArmBones, finger: String, on: Vector3, way: Vector3, radius: float, out: Dictionary) -> void:
	var joint := arm.in_hand(finger + "_01")
	var closes := _closing_way(arm, finger)
	# the bone's own x runs across the hand: toward the thumb on one hand, away from it on the other
	var leans := Basis(Vector3.BACK, deg_to_rad(float(GATHER[finger])) * signf(joint.basis.x.dot(arm.to_thumb)))
	for bone in 3:
		var stem := "%s_0%d" % [finger, bone + 1]
		var next := "%s_0%d" % [finger, bone + 2] if bone < 2 else finger + "_04_leaf"
		var step := arm.against_parent(next)
		if bone == 0:
			joint = joint * Transform3D(leans, Vector3.ZERO)
		var bent := _first_touch(joint, step.origin, closes, on, way, radius + FLESH[bone], MOST[bone])
		var turn := Basis(Vector3.RIGHT, deg_to_rad(bent) * closes)
		out[stem] = (arm.against_parent(stem).basis * (leans * turn if bone == 0 else turn)).get_rotation_quaternion()
		joint = joint * Transform3D(turn, Vector3.ZERO) * step


## Which way round its joint (about the bone's own x) a finger closes: the way that brings its tip
## to the palm's side.
static func _closing_way(arm: ArmBones, finger: String) -> float:
	var root := arm.in_hand(finger + "_01")
	var tip := root.affine_inverse() * arm.in_hand(finger + "_04_leaf").origin
	var turned := root * (Basis(Vector3.RIGHT, 0.5) * tip)
	return 1.0 if turned.dot(arm.back) < arm.in_hand(finger + "_04_leaf").origin.dot(arm.back) else -1.0


## Degrees a bone turns on its joint, from open, before the stretch to its far end comes within
## reach of the handle's middle line; its most if it never does.
static func _first_touch(joint: Transform3D, far_end: Vector3, closes: float, on: Vector3, way: Vector3, reach: float, most: float) -> float:
	var before := OPEN
	var degrees := OPEN
	while degrees <= most:
		if _gap_at(joint, far_end, closes, degrees, on, way) <= reach:
			if degrees == OPEN:
				return OPEN
			var clear := before
			var touching := degrees
			for halving in 10:
				var middle := (clear + touching) * 0.5
				if _gap_at(joint, far_end, closes, middle, on, way) <= reach:
					touching = middle
				else:
					clear = middle
			return touching
		before = degrees
		degrees += 2.0
	return most


static func _gap_at(joint: Transform3D, far_end: Vector3, closes: float, degrees: float, on: Vector3, way: Vector3) -> float:
	return gap(joint.origin, joint * (Basis(Vector3.RIGHT, deg_to_rad(degrees) * closes) * far_end), on, way)


## The thumb, laid round the handle the other way from the fingers: each bone's far end is put on a
## round about the handle's middle line, a step further round and a little further along it, and
## the bone is swung to point there with its pad turned to the handle.
static func _close_thumb(arm: ArmBones, on: Vector3, way: Vector3, radius: float, out: Dictionary) -> void:
	var out_of_handle := (arm.back - way * arm.back.dot(way)).normalized()   # from the handle's middle toward the hand
	var round_it := way.cross(out_of_handle)
	var knuckle := arm.in_hand("middle_01").origin - on
	var knuckle_angle := atan2(knuckle.dot(round_it), knuckle.dot(out_of_handle))
	var fingers_go := signf(arm.along.dot(round_it * cos(knuckle_angle) - out_of_handle * sin(knuckle_angle)))
	var parent := Basis.IDENTITY        # the bone before, as it is now turned, in the hand's frame
	var parent_rest := Basis.IDENTITY   # and as it rests
	var at := arm.in_hand("thumb_01").origin
	for bone in 3:
		var stem := "thumb_0%d" % (bone + 1)
		var next := "thumb_0%d" % (bone + 2) if bone < 2 else "thumb_04_leaf"
		var rests := arm.in_hand(stem)
		var runs := arm.in_hand(next).origin - rests.origin
		var length := runs.length()
		var from := at - on
		var up := from.dot(way)
		var spoke := from - way * up
		var rise := length * sin(deg_to_rad(THUMB_SLANT[bone]))
		var chord := sqrt(length * length - rise * rise)
		var want := radius + THUMB_OFF[bone]
		var far_end: Vector3
		var closing := (spoke.length_squared() + want * want - chord * chord) / (2.0 * spoke.length() * want)
		if closing >= 1.0:   # the handle is further off than this bone is long: straight at it
			far_end = at - spoke.normalized() * chord + way * rise
		else:
			var angle := atan2(spoke.dot(round_it), spoke.dot(out_of_handle)) - fingers_go * acos(maxf(closing, -1.0))
			far_end = on + way * (up + rise) + (out_of_handle * cos(angle) + round_it * sin(angle)) * want
		var carried := parent * parent_rest.inverse()
		var points := (far_end - at).normalized()
		var swung := Basis(Quaternion((carried * runs).normalized(), points)) * (carried * rests.basis)
		swung = _pad_to_handle(arm, swung, rests, points, (at + far_end) * 0.5 - on, way)
		out[stem] = (parent.inverse() * swung).get_rotation_quaternion()
		parent = swung
		parent_rest = rests.basis
		at = far_end


## A thumb bone rolled about its own length so that its pad faces the handle's middle line.
static func _pad_to_handle(arm: ArmBones, turned: Basis, rests: Transform3D, points: Vector3, from_line: Vector3, way: Vector3) -> Basis:
	var palm_middle := arm.along * HandSeat.UNDER_KNUCKLES - arm.back * HandSeat.PALM
	var pad_rest := palm_middle - rests.origin   # at rest the pad looks across the palm
	var pad := turned * (rests.basis.inverse() * pad_rest)
	pad = pad - points * pad.dot(points)
	var wanted := -(from_line - way * from_line.dot(way))
	wanted = wanted - points * wanted.dot(points)
	if pad.length() < 1e-5 or wanted.length() < 1e-5:
		return turned
	return Basis(points, pad.normalized().signed_angle_to(wanted.normalized(), points)) * turned
