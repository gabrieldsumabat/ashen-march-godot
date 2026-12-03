class_name Detour
extends RefCounted
## The way round a party (or you) that stands between a party and where it is going: a point off to
## the side away from it, far enough that they need not meet.

const WIDE := 24.0          # metres to the side of the threat it passes
const TIME := 20.0          # seconds it keeps to the way round before taking up its errand again


## The point to go by from `at`, round `threat`, on the way to `way`. Going away from it already, a
## point straight on away from it.
static func round(at: Vector2, threat: Vector2, way: Vector2) -> Vector2:
	var to_threat := threat - at
	var dir := way - at
	if dir.length() < 0.1:
		dir = -to_threat
	if dir.length() < 0.1:
		dir = Vector2.DOWN
	dir = dir.normalized()
	if dir.dot(to_threat) <= 0.0:
		return at + dir * WIDE
	var side := Vector2(-dir.y, dir.x)
	if side.dot(to_threat) > 0.0:
		side = -side
	return at + dir * (to_threat.length() * 0.5) + side * WIDE
