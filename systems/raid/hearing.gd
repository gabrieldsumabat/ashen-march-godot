class_name Hearing
extends RefCounted
## Where you hear a sound from, so you can tell where a man is coming from:
##   open    nothing between you: it comes from where it is
##   round   a wall between you: it comes round by the way a man would walk, and you hear it from
##           the gap it comes through (a doorway, the end of a wall), as loud as that way is long
##   wall    the way round is much longer than the straight line, or there is none (a ward walled
##           off, the far side of a ditch): it comes through the wall, muffled, from where it is
##   over    it is too far off to follow round the walls (ROUND_WITHIN): it comes over the roofs
##           from where it is, dulled as a sound come round a corner is. Finding the way a horn
##           takes across the whole map stopped the game for an eighth of a second each time a
##           party set out (2026-12-07), and from that far the gap it came by told you nothing
## And how far behind you it is, which a sound's dullness tells you (front from back is what two
## ears alone cannot).

const ROUND_LONGER := 2.2      # a way round longer than this many times the straight line: through the wall instead
const NEAR := 3.0              # this close it is simply heard
const ROUND_WITHIN := 45.0     # metres: a sound from further off is not followed round the walls


## {"at": Vector2 where it seems to come from, "distance": metres it has come, "through", and for
## "round" the "gap" it comes through}
static func heard_from(layout: TileLayout, ear: Vector2, source: Vector2) -> Dictionary:
	var straight := ear.distance_to(source)
	if straight < NEAR or not layout.hushed(ear, source):
		return {"at": source, "distance": straight, "through": "open"}
	if straight > ROUND_WITHIN:
		return {"at": source, "distance": straight, "through": "over"}
	var route := layout.path(ear, source)
	var length := 0.0
	var p := ear
	for w in route:
		length += p.distance_to(w)
		p = w
	var arrives := not route.is_empty() and (route[-1] as Vector2).distance_to(layout.nearest_walkable(source)) <= layout.tile
	if route.size() < 2 or not arrives or length > straight * ROUND_LONGER:
		return {"at": source, "distance": straight, "through": "wall"}
	var gap: Vector2 = route[0]
	return {"at": ear + (gap - ear).normalized() * length, "distance": length, "through": "round", "gap": gap}


## How far behind you a sound is: 0 in front or to the side, 1 straight behind.
static func behind(facing: Vector2, to_source: Vector2) -> float:
	if to_source.length() < 0.01 or facing.length() < 0.01:
		return 0.0
	return clampf(-facing.normalized().dot(to_source.normalized()), 0.0, 1.0)
