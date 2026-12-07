class_name StandingRoom
extends RefCounted
## Where a man is set down so that he stands on nobody: two bodies put on one spot (a party
## setting out through a gate another party keeps, slots in a wall that all come to the one open
## place beside it) are prised apart by the physics, and one of them may be thrown off the map.

const APART := 0.75   # metres at least between the middles of two men set down
const RINGS := 4      # how far out room is looked for, in steps of APART
const ROUND := 8      # places tried round each ring


## The place to set a man down, at or near where he was to stand: the open ground nearest it if
## nobody stands within APART of that, else the first open place round it, ring by ring, that is
## free. taken: where men already stand. open_near: (Vector2) -> Vector2, the open ground nearest a
## place. With no room found within RINGS, the open ground nearest where he was to stand.
static func near(at: Vector2, taken: Array[Vector2], open_near: Callable) -> Vector2:
	var first: Vector2 = open_near.call(at)
	if is_free(first, taken):
		return first
	for ring in range(1, RINGS + 1):
		for k in ROUND:
			var tried: Vector2 = open_near.call(at + Vector2.from_angle(TAU * k / ROUND) * APART * ring)
			if is_free(tried, taken):
				return tried
	return first


## Whether nobody stands within APART of a place.
static func is_free(place: Vector2, taken: Array[Vector2]) -> bool:
	for other in taken:
		if other.distance_to(place) < APART:
			return false
	return true
