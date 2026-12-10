class_name FarMen
extends RefCounted
## Which men are far enough from every player to be spared (RaiderFar), and the beat a spared man
## is posed and moved on. A man with a body costs the machine most of what a raid costs, and nearly
## all of that is moving and posing him every frame (2026-12-07: forty men standing drew fifty
## frames a second with the graphics card idle, a hundred and forty-four with the men stopped).

const NEAR := 35.0        # metres from the nearest player within which a man is posed and moved every frame and can be struck
const FAR := 42.0         # and beyond which he is spared: between the two he stays as he was
const STRIDE := 3         # physics frames to one pose and one move of a spared man: twenty a second
const LOOK_EVERY := 15    # physics frames between looks at how far off the players are


## Whether a man is to be spared. was: he is now; busy: he fights, or is dead (a body falls as it
## should); off: metres to the nearest player (INF with none: a test, the arena's bench).
static func spared(was: bool, busy: bool, off: float) -> bool:
	if busy or off == INF:
		return false
	return off > (NEAR if was else FAR)


## How far a place is from the nearest of the players, metres; INF with none.
static func nearest(place: Vector3, eyes: PackedVector3Array) -> float:
	var off := INF
	for eye in eyes:
		off = minf(off, eye.distance_to(place))
	return off


## A man's own beat: the frames he is set off by, so the spared are not all moved, nor all look
## about them, on one frame. Rolled from his dice (without taking a roll from them), so a raid
## from one seed runs the same each time; it was his object's id, which no two runs give alike.
static func beat(dice: Dice) -> int:
	return dice.fork("beat").range_i(0, STRIDE * LOOK_EVERY - 1)


## Whether a man is posed and moved on a frame: every frame if he is not spared, else on his own
## beat (frame: the count of physics frames, set off by a number of his own so the spared are not
## all moved at once).
static func due(is_spared: bool, frame: int) -> bool:
	return not is_spared or frame % STRIDE == 0


## Whether a man looks again, on a frame, at how far off the players are.
static func looks(frame: int) -> bool:
	return frame % LOOK_EVERY == 0
