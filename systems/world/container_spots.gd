class_name ContainerSpots
extends RefCounted
## Where a thing to search may stand when the place the map gave it is taken (a table forged into
## the hall, a rock, another chest): the place itself first, then the places round it, nearest first.

const STEP := 0.4              # each ring is this much further out, m
const REACH := 2.8             # no further than this from where the map put it
const ROUND := 8               # places tried round each ring
const APART := 0.9             # two things to search stand at least this far apart
const WAY_ROOM := 0.75         # a way in is kept clear by a body's width and a little, beyond what the thing itself keeps off


## The places to try, in order: where it was put, then ring on ring round it.
static func tries(at: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = [at]
	var rings := int(REACH / STEP)
	for ring in range(1, rings + 1):
		for n in ROUND:
			var turn := TAU * (float(n) + 0.5 * float(ring % 2)) / float(ROUND)
			out.append(at + Vector2(cos(turn), sin(turn)) * STEP * float(ring))
	return out


## Whether a place is far enough from every other thing already stood.
static func clear_of(at: Vector2, others: Array) -> bool:
	for other: Vector2 in others:
		if at.distance_to(other) < APART:
			return false
	return true


## Whether a thing that keeps a walker off by so much (blocks, m) would stand in a way in: ways are
## the lines walked through each doorway (PlanBuilding.ways_through), each [from, to].
static func in_a_way(at: Vector2, blocks: float, ways: Array) -> bool:
	for way: Array in ways:
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, way[0], way[1])) < blocks + WAY_ROOM:
			return true
	return false


## Where it stands: the first place to try that is free (free: a place -> whether nothing is in the
## way there) and clear of the others; where it was put if none is.
static func settle(at: Vector2, others: Array, free: Callable) -> Vector2:
	for place in tries(at):
		if clear_of(place, others) and free.call(place):
			return place
	return at
