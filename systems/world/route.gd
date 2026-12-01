class_name Route
extends RefCounted
## One man's way to where he is going, kept from frame to frame: straight there while nothing is
## in the way (NavGrid.clear, looked at a few times a second, not every frame), else corner to
## corner along a way found over the walk grid, found afresh now and then, when where he is going
## has moved, and when he asks (forget: he is stuck). A way that cannot come all the way (the
## place is walled off) is walked as far as it goes, and not looked for again so soon.

const LOOK_EVERY := 0.25       # seconds between looks at whether the straight line is clear
const FIND_EVERY := 1.5        # seconds a found way is kept
const FIND_UNREACHED := 3.0    # ...when it did not come all the way
const CORNER := 0.3            # this near a corner he has turned it, m
const MOVED := 1.5             # the place has moved, if by this much...
const MOVED_SHARE := 0.15      # ...and by this share of how far off it is

var corners: Array[Vector2] = []
var goal := Vector2.INF
var straight := true           # nothing between him and where he is going
var reached := true            # the way he has comes all the way there
var stagger := 0.0             # seconds added to his own beat, so a party does not all look at once
var _found := false
var _look_at := 0.0
var _find_at := 0.0


## Where to walk to now, on the way from here to a place: the place itself, the next corner, or
## here (nowhere to go). now: the clock, seconds. may_find: asked before a way is found (finding
## one costs, and a caller may ration it); none given, it always may.
func next(nav: NavGrid, here: Vector2, to: Vector2, now: float, may_find := Callable()) -> Vector2:
	var moved := goal == Vector2.INF or goal.distance_to(to) > maxf(MOVED, MOVED_SHARE * here.distance_to(to))
	if now >= _look_at or moved:
		_look_at = now + LOOK_EVERY + stagger * 0.2
		straight = nav.clear(here, to)
		while not straight and corners.size() > 1 and nav.clear(here, corners[1]):
			corners.pop_front()
	if straight:
		corners.clear()
		goal = to
		reached = true
		_found = false
		return to
	if (not _found or moved or now >= _find_at) and (not may_find.is_valid() or may_find.call()):
		corners = nav.path(here, to)
		reached = nav.reached
		goal = to
		_found = true
		_find_at = now + (FIND_EVERY if reached else FIND_UNREACHED) + stagger
	while corners.size() > 1 and here.distance_to(corners[0]) < CORNER:
		corners.pop_front()
	if not corners.is_empty():
		return corners[0]
	return here if _found else to


## Drops the way he has: the next step finds one afresh from where he really stands.
func forget() -> void:
	corners.clear()
	goal = Vector2.INF
	_found = false
	_look_at = 0.0
	_find_at = 0.0
