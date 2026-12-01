class_name ViewMoves
extends RefCounted
## Where a held weapon is, in the eye's frame, in every stance and through every blow of each hold
## (ViewHold). A hold has one set: every weapon held that way stands and swings alike.
##
## A move is written the way an arm makes it. A key says where the blade or point leads ("blade")
## and one of three things about the right arm:
##   "elbow" and "wrist"  (a stance, a blow drawn back): the forearm runs from the one to the
##            other and the edge faces on from it, as a hand holds a blade;
##   "lag", with "elbow" or "wrist" (a blow meeting its mark, and spent): the forearm leads the
##            way the blade is travelling and the blade trails it by so many degrees, a fist's
##            angle (HandSeat) less what the wrist has snapped it through, so the edge leads the
##            cut; the weapon is put where that brings the elbow, or the wrist, to the place given;
##   "wrist" and "carried" (where a blow settles): the weapon is turned as it is at the ready, swung
##            round to where it now points, and rolled about its own length by no more than
##            "roll" degrees, its wrist bent by "bend" (ViewArm) as a wrist turns over at the
##            end of a blow: enough to let the forearm come from below. So it comes back to the
##            ready without turning over in the hand: what turning over a cut needs is done in
##            the cut, as an arm rolls through a blow, and little is left for the way back.
## The weapon and the hand on it follow from that (settled). So a wrist is only ever bent thumb
## to little finger, as a wrist chops, never wrung; and nothing is left to decide a grip from one
## frame to the next. An elbow is out of view in every key: below it, beside it or behind the eye.
## An off hand (the left, on a long sword or a haft) is on the weapon where its hold seats it,
## turned round the handle to where its wrist is easiest and its wrist bent to where its elbow
## would rest.
##
## A key may also say "turn": degrees the weapon is turned about its own length in the right
## hand, which stays as the arm has it. A sword's grip is flat and never turns in the fist; a
## round haft does, and a pole is carried with its head turned to where its blows need it, so
## that drawing it back for one does not turn the head over (STANCES.pole).
##
## A placed weapon is {"at": its frame (grip at the origin, blade +Y, edge +X), "bend": the bend
## of each wrist that holds it, by side (ViewArm), "turn": degrees each hand sits round the
## handle, by side}. A cut is four of them: drawn back, meeting its mark, spent, and settled. From
## the first to the third is the blow itself, edge first all the way. From the third to the
## fourth the wrist turns over as the blow dies, and from the fourth the weapon goes back to the
## ready. Places: x right, y up, -z ahead, metres.

const STANCES := {
	"one_hand": {
		"ready": {"elbow": Vector3(0.215, -0.11, -0.07), "wrist": Vector3(0.186, -0.143, -0.3), "blade": Vector3(-0.2, 0.74, -0.64)},
		"guard": {"elbow": Vector3(0.215, -0.186, -0.08), "wrist": Vector3(0.143, -0.115, -0.28), "blade": Vector3(-0.75, 0.62, -0.2)},
		"guard_behind_shield": {"elbow": Vector3(0.243, -0.193, -0.04), "wrist": Vector3(0.215, -0.122, -0.26), "blade": Vector3(0.0, 0.95, 0.1)},
		"push": {"elbow": Vector3(0.172, -0.186, -0.2), "wrist": Vector3(0.086, -0.115, -0.4), "blade": Vector3(-0.8, 0.55, -0.2)},
	},
	"two_hand": {
		"ready": {"elbow": Vector3(0.158, -0.143, -0.12), "wrist": Vector3(0.086, -0.086, -0.32), "blade": Vector3(-0.4, 0.82, -0.4)},
		"guard": {"elbow": Vector3(0.186, -0.143, -0.1), "wrist": Vector3(0.143, -0.072, -0.31), "blade": Vector3(-0.8, 0.58, -0.15)},
		"push": {"elbow": Vector3(0.172, -0.158, -0.2), "wrist": Vector3(0.129, -0.086, -0.41), "blade": Vector3(-0.84, 0.52, -0.15)},
	},
	"pole": {
		"ready": {"elbow": Vector3(0.272, -0.243, 0.04), "wrist": Vector3(0.236, -0.158, -0.16), "blade": Vector3(-0.78, 0.42, -0.46), "turn": -76.0},
		"guard": {"elbow": Vector3(0.286, -0.268, 0.0), "wrist": Vector3(0.258, -0.154, -0.17), "blade": Vector3(-0.93, 0.33, -0.15), "turn": -76.0},
		"push": {"elbow": Vector3(0.286, -0.31, -0.02), "wrist": Vector3(0.258, -0.203, -0.18), "blade": Vector3(-0.94, 0.3, -0.14), "turn": -76.0},
	},
}

const CUTS := {
	"one_hand": {
		"diag_r": [
			{"elbow": Vector3(0.215, -0.186, -0.1), "wrist": Vector3(0.243, -0.057, -0.26), "blade": Vector3(0.4, 0.75, 0.5)},
			{"elbow": Vector3(0.215, -0.122, -0.12), "blade": Vector3(-0.1, 0.4, -0.91), "lag": 50.0},
			{"wrist": Vector3(-0.1, -0.34, -0.2), "blade": Vector3(-0.9, -0.2, -0.4), "lag": 32.0},
			{"wrist": Vector3(-0.086, -0.31, -0.3), "blade": Vector3(-0.9, -0.2, -0.4), "carried": true}],
		"diag_l": [
			{"elbow": Vector3(0.05, -0.21, -0.24), "wrist": Vector3(-0.13, -0.05, -0.33), "blade": Vector3(-0.74, 0.14, 0.66)},
			{"wrist": Vector3(0.24, -0.209, -0.46), "blade": Vector3(0.1, 0.4, -0.91), "lag": 50.0},
			{"wrist": Vector3(0.243, -0.34, -0.2), "blade": Vector3(0.85, -0.2, -0.48), "lag": 32.0},
			{"wrist": Vector3(0.229, -0.31, -0.3), "blade": Vector3(0.85, -0.2, -0.48), "carried": true}],
		"right": [
			{"elbow": Vector3(0.215, -0.186, -0.1), "wrist": Vector3(0.258, -0.1, -0.27), "blade": Vector3(0.75, 0.5, 0.3)},
			{"elbow": Vector3(0.215, -0.136, -0.12), "blade": Vector3(-0.1, 0.3, -0.95), "lag": 50.0},
			{"wrist": Vector3(-0.1, -0.34, -0.2), "blade": Vector3(-0.92, 0.0, -0.4), "lag": 32.0},
			{"wrist": Vector3(-0.086, -0.31, -0.3), "blade": Vector3(-0.92, -0.05, -0.4), "carried": true}],
		"left": [
			{"elbow": Vector3(0.06, -0.23, -0.24), "wrist": Vector3(-0.13, -0.11, -0.33), "blade": Vector3(-0.7, 0.06, 0.72)},
			{"wrist": Vector3(0.24, -0.224, -0.46), "blade": Vector3(0.1, 0.3, -0.95), "lag": 50.0},
			{"wrist": Vector3(0.243, -0.34, -0.2), "blade": Vector3(0.9, 0.0, -0.44), "lag": 32.0},
			{"wrist": Vector3(0.229, -0.31, -0.3), "blade": Vector3(0.9, -0.05, -0.44), "carried": true}],
		"over": [
			{"elbow": Vector3(0.215, -0.122, -0.08), "wrist": Vector3(0.215, 0.014, -0.22), "blade": Vector3(0.1, 0.8, 0.59)},
			{"elbow": Vector3(0.143, -0.129, -0.1), "blade": Vector3(0.0, 0.6, -0.8), "lag": 48.0},
			{"elbow": Vector3(0.129, -0.172, -0.12), "blade": Vector3(-0.02, -0.25, -0.97), "lag": 32.0},
			{"wrist": Vector3(0.122, -0.29, -0.28), "blade": Vector3(-0.02, -0.25, -0.97), "carried": true}],
		"thrust": [
			{"wrist": Vector3(0.215, -0.235, -0.2), "blade": Vector3(-0.12, 0.12, -0.99), "carried": true, "lag": 36.0},
			{"wrist": Vector3(0.143, -0.235, -0.42), "blade": Vector3(-0.14, 0.16, -0.98), "carried": true, "lag": 32.0},
			{"wrist": Vector3(0.15, -0.235, -0.4), "blade": Vector3(-0.14, 0.15, -0.98), "carried": true, "lag": 32.0},
			{"wrist": Vector3(0.15, -0.235, -0.4), "blade": Vector3(-0.14, 0.15, -0.98), "carried": true, "lag": 32.0}],
		"right_heavy": [
			{"elbow": Vector3(0.215, -0.172, -0.08), "wrist": Vector3(0.265, -0.072, -0.25), "blade": Vector3(0.7, 0.6, 0.38)},
			{"elbow": Vector3(0.215, -0.136, -0.14), "blade": Vector3(-0.1, 0.3, -0.95), "lag": 48.0},
			{"wrist": Vector3(-0.129, -0.34, -0.2), "blade": Vector3(-0.95, -0.05, -0.32), "lag": 32.0},
			{"wrist": Vector3(-0.115, -0.31, -0.3), "blade": Vector3(-0.95, -0.1, -0.32), "carried": true}],
		"left_heavy": [
			{"elbow": Vector3(0.04, -0.23, -0.23), "wrist": Vector3(-0.16, -0.11, -0.31), "blade": Vector3(-0.64, 0.01, 0.77)},
			{"wrist": Vector3(0.25, -0.229, -0.46), "blade": Vector3(0.1, 0.3, -0.95), "lag": 48.0},
			{"wrist": Vector3(0.265, -0.34, -0.2), "blade": Vector3(0.94, -0.05, -0.34), "lag": 32.0},
			{"wrist": Vector3(0.251, -0.31, -0.3), "blade": Vector3(0.94, -0.1, -0.34), "carried": true}],
	},
	"two_hand": {
		"right": [
			{"elbow": Vector3(0.172, -0.172, -0.1), "wrist": Vector3(0.215, -0.072, -0.27), "blade": Vector3(0.75, 0.5, 0.3)},
			{"elbow": Vector3(0.172, -0.122, -0.12), "blade": Vector3(-0.1, 0.3, -0.95), "lag": 50.0},
			{"wrist": Vector3(-0.129, -0.34, -0.2), "blade": Vector3(-0.92, 0.0, -0.4), "lag": 32.0},
			{"wrist": Vector3(-0.115, -0.31, -0.3), "blade": Vector3(-0.92, -0.05, -0.4), "carried": true}],
		"left": [
			{"elbow": Vector3(0.1, -0.22, -0.22), "wrist": Vector3(-0.104, -0.148, -0.323), "blade": Vector3(-0.93, 0.05, 0.37)},
			{"wrist": Vector3(0.21, -0.172, -0.45), "blade": Vector3(0.1, 0.3, -0.95), "lag": 50.0},
			{"wrist": Vector3(0.215, -0.34, -0.2), "blade": Vector3(0.9, 0.0, -0.44), "lag": 32.0},
			{"wrist": Vector3(0.201, -0.31, -0.3), "blade": Vector3(0.9, -0.05, -0.44), "carried": true}],
		"diag_r": [
			{"elbow": Vector3(0.172, -0.172, -0.1), "wrist": Vector3(0.201, -0.036, -0.26), "blade": Vector3(0.4, 0.75, 0.5)},
			{"elbow": Vector3(0.172, -0.107, -0.12), "blade": Vector3(-0.1, 0.4, -0.91), "lag": 50.0},
			{"wrist": Vector3(-0.129, -0.34, -0.2), "blade": Vector3(-0.9, -0.2, -0.4), "lag": 32.0},
			{"wrist": Vector3(-0.115, -0.31, -0.3), "blade": Vector3(-0.9, -0.2, -0.4), "carried": true}],
		"over": [
			{"elbow": Vector3(0.158, -0.107, -0.08), "wrist": Vector3(0.143, 0.029, -0.22), "blade": Vector3(0.05, 0.8, 0.6)},
			{"elbow": Vector3(0.1, -0.115, -0.1), "blade": Vector3(0.0, 0.6, -0.8), "lag": 48.0},
			{"elbow": Vector3(0.086, -0.158, -0.12), "blade": Vector3(-0.02, -0.25, -0.97), "lag": 34.0},
			{"wrist": Vector3(0.079, -0.28, -0.28), "blade": Vector3(-0.02, -0.25, -0.97), "carried": true}],
		"thrust": [
			{"wrist": Vector3(0.186, -0.235, -0.2), "blade": Vector3(-0.12, 0.12, -0.99), "carried": true, "lag": 36.0},
			{"wrist": Vector3(0.115, -0.235, -0.42), "blade": Vector3(-0.14, 0.16, -0.98), "carried": true, "lag": 32.0},
			{"wrist": Vector3(0.122, -0.235, -0.4), "blade": Vector3(-0.14, 0.15, -0.98), "carried": true, "lag": 32.0},
			{"wrist": Vector3(0.122, -0.235, -0.4), "blade": Vector3(-0.14, 0.15, -0.98), "carried": true, "lag": 32.0}],
		"right_heavy": [
			{"elbow": Vector3(0.172, -0.158, -0.08), "wrist": Vector3(0.222, -0.05, -0.25), "blade": Vector3(0.7, 0.6, 0.38)},
			{"elbow": Vector3(0.172, -0.122, -0.14), "blade": Vector3(-0.1, 0.3, -0.95), "lag": 48.0},
			{"wrist": Vector3(-0.158, -0.34, -0.2), "blade": Vector3(-0.95, -0.05, -0.32), "lag": 32.0},
			{"wrist": Vector3(-0.143, -0.31, -0.3), "blade": Vector3(-0.95, -0.1, -0.32), "carried": true}],
		"left_heavy": [
			{"elbow": Vector3(0.08, -0.22, -0.21), "wrist": Vector3(-0.129, -0.153, -0.306), "blade": Vector3(-0.89, -0.01, 0.46)},
			{"wrist": Vector3(0.22, -0.171, -0.45), "blade": Vector3(0.1, 0.3, -0.95), "lag": 48.0},
			{"wrist": Vector3(0.236, -0.34, -0.2), "blade": Vector3(0.94, -0.05, -0.34), "lag": 32.0},
			{"wrist": Vector3(0.222, -0.31, -0.3), "blade": Vector3(0.94, -0.1, -0.34), "carried": true}],
	},
	"pole": {
		"thrust": [
			{"wrist": Vector3(0.3, -0.2, 0.26), "blade": Vector3(-0.28, 0.16, -0.946), "carried": true},
			{"wrist": Vector3(0.14, -0.18, -0.15), "blade": Vector3(-0.15, 0.15, -0.977), "carried": true},
			{"wrist": Vector3(0.15, -0.185, -0.12), "blade": Vector3(-0.15, 0.14, -0.979), "carried": true},
			{"wrist": Vector3(0.2, -0.19, 0.04), "blade": Vector3(-0.22, 0.16, -0.962), "carried": true}],
		"right": [
			{"wrist": Vector3(0.12, -0.42, 0.02), "blade": Vector3(0.3, 0.75, -0.59), "lag": 84.0},
			{"elbow": Vector3(0.272, -0.215, 0.14), "blade": Vector3(-0.15, 0.3, -0.94), "lag": 62.0},
			{"wrist": Vector3(0.072, -0.229, 0.06), "blade": Vector3(-0.65, 0.05, -0.76), "lag": 42.0},
			{"wrist": Vector3(0.072, -0.243, 0.06), "blade": Vector3(-0.65, 0.0, -0.76), "carried": true}],
		"left": [
			{"wrist": Vector3(0.072, -0.186, 0.04), "blade": Vector3(-0.8, 0.4, -0.45), "carried": true},
			{"elbow": Vector3(0.158, -0.215, 0.12), "blade": Vector3(-0.1, 0.3, -0.95), "lag": 62.0},
			{"wrist": Vector3(0.243, -0.229, 0.08), "blade": Vector3(0.35, 0.1, -0.93), "lag": 42.0},
			{"wrist": Vector3(0.243, -0.243, 0.08), "blade": Vector3(0.35, 0.05, -0.93), "carried": true}],
		"over": [
			{"wrist": Vector3(0.2, -0.47, -0.16), "blade": Vector3(0.0, 0.95, -0.31), "lag": 84.0},
			{"elbow": Vector3(0.258, -0.201, 0.14), "blade": Vector3(-0.1, 0.6, -0.79), "lag": 60.0},
			{"wrist": Vector3(0.229, -0.286, 0.0), "blade": Vector3(-0.15, -0.1, -0.98), "lag": 42.0},
			{"wrist": Vector3(0.229, -0.315, -0.02), "blade": Vector3(-0.15, -0.12, -0.98), "carried": true}],
		"right_heavy": [
			{"wrist": Vector3(0.04, -0.45, 0.06), "blade": Vector3(0.4, 0.75, -0.53), "lag": 86.0},
			{"elbow": Vector3(0.272, -0.215, 0.12), "blade": Vector3(-0.15, 0.3, -0.94), "lag": 60.0},
			{"wrist": Vector3(0.057, -0.229, 0.04), "blade": Vector3(-0.72, 0.0, -0.69), "lag": 40.0},
			{"wrist": Vector3(0.057, -0.243, 0.04), "blade": Vector3(-0.72, -0.05, -0.69), "carried": true}],
	},
}

## A shield on the left arm, lowered and raised: where it is, where its face looks and where its
## top leans. Lowered, it hangs at your side by the middle of its top rim, so a tall one hangs
## lower and none hides more of the view than another. Raised, it is placed by its grip: the hand
## on its bar comes up into view behind the board, as Vermintide shows a guard, with the board
## leant away at its top and over to the right, so that the forearm lies up along its back from
## the lower left. A raised shield stands over its hand by its own height, so a taller one hides
## more of the view, as it covers more of you; one that stands more than RIM_OVER above its grip
## (a kite) is let down by the rest, so that it can still be seen over.
const SHIELD := {
	"low": {"rim": Vector3(-0.215, -0.143, -0.46), "face": Vector3(-0.8, 0.25, -0.55), "up": Vector3(0.1, 1.0, 0.15)},
	"raised": {"grip": Vector3(-0.29, -0.235, -0.48), "face": Vector3(-0.15, -0.6, -0.8), "up": Vector3(0.45, 1.0, 0.0)},
}
const RIM_OVER := 0.45   # metres a raised shield's top may stand above where its grip is held
## A torch in the left hand. Only the torch is drawn: the fist that holds it is under the view,
## and the torch stands up from the bottom of the screen on the left to end at the middle of its
## height, so that it lights what is ahead without standing in front of it (the user, 2026-12-01:
## "just draw the torch and no hand? The torch can extend upwards into the middle of the screen").
## low: where it comes up from and goes down to. shaft: the way it stands.
const TORCH := {"low": Vector3(-0.3, -1.0, -0.36), "raised": Vector3(-0.3, -0.42, -0.5), "shaft": Vector3(0.0, 0.95, -0.31)}
const WHIP := 0.45       # how far the blade lags the hand early in a cut, then whips through (Stroke)

static var _arms := {}
static var _settled := {}


static func has_cut(hold: String, cut: String) -> bool:
	return CUTS.has(hold) and (CUTS[hold] as Dictionary).has(cut)


## A stance of a hold, settled: the weapon placed.
static func stance(hold: String, called: String) -> Dictionary:
	var key := hold + "/" + called
	if not _settled.has(key):
		_settled[key] = settled(hold, STANCES[hold][called], Vector3.ZERO)
	return _settled[key]


## A cut of a hold, settled: the weapon placed drawn back, meeting its mark, spent, and where it
## settles after.
static func cut(hold: String, called: String) -> Array:
	var key := hold + "/cut/" + called
	if not _settled.has(key):
		var keys: Array = CUTS[hold][called]
		var out := []
		for which in keys.size():
			out.append(settled(hold, keys[which], travels(keys, which)))
		_settled[key] = out
	return _settled[key]


## Where a shield is (its grip, its face +z, its top +y), lowered (0) to raised (1). above: how
## far its top rim stands over its grip.
static func shield(raised: float, above: float) -> Transform3D:
	var low := _shield_at(SHIELD.low, above)
	var high := _shield_at(SHIELD.raised, above)
	return Transform3D(Basis(low.basis.get_rotation_quaternion().slerp(high.basis.get_rotation_quaternion(), raised)), low.origin.lerp(high.origin, raised))


## Where a torch is: under the view (raised 0) to held up (1), its grip at the frame's origin and
## its shaft up the frame's +y.
static func torch(raised: float) -> Transform3D:
	var up := (TORCH.shaft as Vector3).normalized()
	var across := up.cross(Vector3.BACK).normalized()
	var eased := raised * raised * (3.0 - 2.0 * raised)
	return Transform3D(Basis(across, up, across.cross(up)), (TORCH.low as Vector3).lerp(TORCH.raised, eased))


## The way the blade is travelling at one key of a cut: from where it pointed before to where it
## points after, square to where it points now.
static func travels(keys: Array, which: int) -> Vector3:
	which = mini(which, 2)   # the blow is its first three keys: after them nothing is cut
	var here := (keys[which].blade as Vector3).normalized()
	var before := (keys[maxi(which - 1, 0)].blade as Vector3).normalized()
	var after := (keys[mini(which + 1, 2)].blade as Vector3).normalized()
	var way := after - before
	return (way - here * way.dot(here)).normalized()


## A key's weapon placed (see the top of this file). travelling: the way the blade is going at a
## cut's key (travels); a stance, which has a wrist instead, gives none.
static func settled(hold: String, key: Dictionary, travelling: Vector3) -> Dictionary:
	var arm := arms().r as ArmBones
	var seat: Dictionary = ViewHold.hands(hold).r
	var fist := 90.0 - float(seat.tilt)   # degrees a blade stands off the forearm with the wrist straight
	var blade := (key.blade as Vector3).normalized()
	var elbow: Vector3 = key.get("elbow", Vector3.ZERO)
	var edge := travelling
	var lag := float(key.get("lag", fist))
	var turn := float(key.get("turn", seat.turn))   # degrees the right hand sits round the handle from the edge
	var turned: Basis
	if key.has("carried"):
		var at_ready := stance(hold, "ready")
		var ready: Basis = (at_ready.at as Transform3D).basis
		turn = float(at_ready.turn.r)   # in the hand as it is at the ready
		turned = _swung(ready, ready.y.normalized(), blade) * Basis(Vector3.UP, deg_to_rad(float(key.get("roll", 0.0))))
	else:
		if not key.has("lag"):
			var forearm := ((key.wrist as Vector3) - elbow).normalized()
			edge = (forearm - blade * forearm.dot(blade)).normalized()   # the edge faces on from the forearm
			lag = rad_to_deg(forearm.angle_to(blade))
		turned = Basis(edge, blade, edge.cross(blade)) * Basis(Vector3.UP, -deg_to_rad(turn))
	var bends := {"r": ViewArm.within_wrist(key.get("bend", Vector2(0.0, lag - fist)))}
	# the weapon turned so, with its grip at the eye: it is then moved to bring the wrist, or the
	# elbow that goes with it, to where the key has it
	var hand := ViewHold.hand(hold, "r", Transform3D(turned, Vector3.ZERO), float(ViewHold.USUAL.r), arms(), turn)
	var placed := Transform3D(turned, elbow - (hand.origin + ViewArm.way_for(arm, hand, bends.r) * arm.forearm))
	if not key.has("elbow"):
		placed.origin = (key.wrist as Vector3) - hand.origin
	var turns := {"r": turn}
	for side: String in ViewHold.hands(hold):
		if side == "r":
			continue
		# an off hand: round the handle to where its wrist bends least to reach where its elbow rests
		var off := arms()[side] as ArmBones
		var usual := float(ViewHold.hands(hold)[side].turn)
		var least := INF
		for step in 72:
			var round := usual + step * 5.0
			var held := ViewHold.hand(hold, side, placed, float(ViewHold.USUAL[side]), arms(), round)
			var bend := ViewArm.bend_toward(off, held, ViewHold.rest_elbow(side, held.origin, off) - held.origin)
			var cost := ViewArm.strain_of(bend) + 0.05 * absf(wrapf(step * 5.0, -180.0, 180.0)) / 180.0
			if cost < least:
				least = cost
				bends[side] = ViewArm.within_wrist(bend)
				turns[side] = round
	return {"at": placed, "bend": bends, "turn": turns}


## Partway from one placed weapon to another: its grip along the straight line, its turn by the
## shortest way, the bends of its wrists evenly.
static func between(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	var from: Transform3D = a.at
	var to: Transform3D = b.at
	var turn := from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), share)
	return {"at": Transform3D(Basis(turn), from.origin.lerp(to.origin, share)), "bend": _bends(a, b, share), "turn": _turns(a, b, share)}


## Along a blow. travelled: how far the grip is along its curve through its first three keys (0 to 1).
## turned: how far the blade has come round, which lags the grip early in a cut and whips through.
static func along(keys: Array, travelled: float, turned: float) -> Dictionary:
	var from: Vector3 = (keys[0].at as Transform3D).origin
	var to: Vector3 = (keys[2].at as Transform3D).origin
	var pull: Vector3 = (keys[1].at as Transform3D).origin * 2.0 - (from + to) * 0.5
	var at := from.lerp(pull, travelled).lerp(pull.lerp(to, travelled), travelled)
	var first := turned < 0.5
	var a: Dictionary = keys[0] if first else keys[1]
	var b: Dictionary = keys[1] if first else keys[2]
	var share := turned * 2.0 if first else turned * 2.0 - 1.0
	var turn := (a.at as Transform3D).basis.get_rotation_quaternion().slerp((b.at as Transform3D).basis.get_rotation_quaternion(), share)
	return {"at": Transform3D(Basis(turn), at), "bend": _bends(a, b, share), "turn": _turns(a, b, share)}


## How far off its edge a blade is travelling through a blow, in degrees, at its worst: 0 edge
## first, 90 flat first. A blade has two edges, and either may lead. heft: how much the blade
## lags the hand early in the blow (the weapon's weight, as the player swings it).
static func flat_most(keys: Array, heft := 1.0) -> float:
	var worst := 0.0
	for step in range(3, 20):
		var share := step / 20.0
		var before: Transform3D = along(keys, share - 0.02, pow(share - 0.02, 1.0 + WHIP * heft)).at
		var after: Transform3D = along(keys, share + 0.02, pow(share + 0.02, 1.0 + WHIP * heft)).at
		var here: Transform3D = along(keys, share, pow(share, 1.0 + WHIP * heft)).at
		var blade := here.basis.y.normalized()
		var goes := after * Vector3(0, 0.5, 0) - before * Vector3(0, 0.5, 0)
		var whole := goes.length()
		goes -= blade * goes.dot(blade)
		if goes.length() < 0.004 or goes.length() < whole * 0.4:
			continue   # the blade goes mostly along itself (a thrust, a draw): it has no edge to lead
		worst = maxf(worst, rad_to_deg(acos(clampf(absf(goes.normalized().dot(here.basis.x.normalized())), 0.0, 1.0))))
	return worst


## How a weapon turns in going from one place to another, in degrees: "swing", how far its blade
## comes round, and "roll", how far it turns over about its own length besides (its edge coming
## round the blade). A weapon that rolls far on its way back to the ready is seen to spin in the hand.
static func turning(from: Transform3D, to: Transform3D) -> Dictionary:
	var blade_from := from.basis.y.normalized()
	var blade_to := to.basis.y.normalized()
	var carried := from.basis.x.normalized()
	if blade_from.dot(blade_to) < 0.9999:
		carried = Basis(Quaternion(blade_from, blade_to)) * carried if blade_from.dot(blade_to) > -0.9999 else -carried
	return {"swing": rad_to_deg(blade_from.angle_to(blade_to)), "roll": rad_to_deg(carried.signed_angle_to(to.basis.x.normalized(), blade_to))}


## A frame swung, by the shortest way, so that the way `from` comes to lie along `to`.
static func _swung(frame: Basis, from: Vector3, to: Vector3) -> Basis:
	if from.dot(to) < -0.9999:
		return Basis(frame.x.normalized(), PI) * frame
	return (Basis(Quaternion(from, to)) * frame).orthonormalized()


## A placed weapon moved and turned a little as a whole (a step's bob, a jolt): its wrists as they were.
static func nudged(placed: Dictionary, by: Transform3D) -> Dictionary:
	return {"at": by * (placed.at as Transform3D), "bend": placed.bend, "turn": placed.turn}


## The arms the keys are settled round: the game's own rig, both sides.
static func arms() -> Dictionary:
	if _arms.is_empty():
		_arms = {"r": ArmBones.of_file("r"), "l": ArmBones.of_file("l")}
	return _arms


static func _bends(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	var out := {}
	for side: String in a.bend:
		out[side] = (a.bend[side] as Vector2).lerp((b.bend as Dictionary).get(side, Vector2.ZERO), share)
	return out


static func _turns(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	var out := {}
	for side: String in a.turn:
		out[side] = rad_to_deg(lerp_angle(deg_to_rad(float(a.turn[side])), deg_to_rad(float((b.turn as Dictionary).get(side, a.turn[side]))), share))
	return out


static func _shield_at(key: Dictionary, above: float) -> Transform3D:
	var face := (key.face as Vector3).normalized()
	var up := key.up as Vector3
	up = (up - face * up.dot(face)).normalized()
	var turned := Basis(up.cross(face), up, face)
	if key.has("grip"):
		return Transform3D(turned, (key.grip as Vector3) - up * maxf(0.0, above - RIM_OVER))
	return Transform3D(turned, (key.rim as Vector3) - up * above)
