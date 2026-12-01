class_name Spacing
extends RefCounted
## Where a man stands to fight and when he commits to a blow, by how far the blow he means to
## strike really reaches (BlowReach), not by a figure for his kind: he does his footwork just
## outside that reach, commits only from where the blow will land when it falls (counting how far
## he comes on while he winds up and how far his man will have gone), comes on faster after a man
## who backs away, and checks a blow that has no hope of arriving.
## Distances are metres, middle to middle; "away" is how fast his man is going from him, m/s.

const EDGE := 0.35             # his footwork is this far outside his reach...
const BAND := 0.7              # ...in a band this deep
const WAITING_OUT := 1.5       # waiting his turn to swing, he stands this far outside his reach...
const WAITING_BAND := 0.8      # ...in a band this deep
const TOO_NEAR := 0.6          # this far inside the band's near edge he steps back
const CREEP := 1.6             # m/s he comes on while he winds up
const GAIN := 1.0              # m/s he gains on a man who backs away, chasing him or winding up
const BACKING := 0.8           # m/s: a man going from him faster than this is backing away
const COMING_ON := 0.7         # of the time a blow takes, the share he is really coming on, from his footwork
const RUNNING_ON := 0.9        # ...and already running after a man who backs away
const STEP := 0.1              # the step through as the blow falls, m
const SPARE := 0.3             # he wants the blow to arrive with this much reach to spare (more than BlowReach.CREEP_INSIDE)
const CHECK_BEYOND := 0.5      # a blow that would fall this far short is checked, not swung
const TELL_GUESS := 0.6        # seconds from the start of a blow to its landing, before one has been timed


## The near edge of the band he does his footwork in.
static func near(reach: float, waiting: bool) -> float:
	return reach + (WAITING_OUT if waiting else EDGE)


## And its far edge: beyond it he simply comes on.
static func far(reach: float, waiting: bool) -> float:
	return near(reach, waiting) + (WAITING_BAND if waiting else BAND)


## How fast he comes on while he winds up: a creep, or enough to gain on a man backing away, never
## faster than he can run (top).
static func creep_speed(away: float, top: float) -> float:
	return clampf(away + GAIN, CREEP, maxf(CREEP, top))


## How fast he follows a man: his footwork's pace (fight), unless the man is backing away, when he
## comes on fast enough to gain on him, if he can run so fast (top).
static func chase_speed(away: float, fight: float, top: float) -> float:
	if away < BACKING:
		return fight
	return clampf(away + GAIN, fight, maxf(fight, top))


## How far he comes on in so many seconds of a blow.
static func advance(seconds: float, away: float, top: float) -> float:
	return creep_speed(away, top) * maxf(seconds, 0.0) * (RUNNING_ON if away >= BACKING else COMING_ON) + STEP


## How far off his man will be when a blow lands that takes so many seconds more.
static func gap_when_it_lands(dist: float, away: float, seconds: float, top: float) -> float:
	return dist + maxf(away, 0.0) * maxf(seconds, 0.0) - advance(seconds, away, top)


## Whether to begin a blow now: only if it will have arrived when it falls.
static func commits(dist: float, reach: float, away: float, tell: float, top: float) -> bool:
	return gap_when_it_lands(dist, away, tell, top) <= reach - SPARE


## How long is left before a blow lands that takes so long in all, when so much of its clip has
## played (done) and it lands at so much of it (lands_at), both 0..1.
static func time_left(tell: float, done: float, lands_at: float) -> float:
	return tell * clampf(1.0 - done / maxf(lands_at, 0.01), 0.0, 1.0)


## Whether to check a blow he is winding up, with so many seconds left before it lands: his man
## has gone too far for it.
static func checks(dist: float, reach: float, away: float, left: float, top: float) -> bool:
	return gap_when_it_lands(dist, away, left, top) > reach + CHECK_BEYOND
