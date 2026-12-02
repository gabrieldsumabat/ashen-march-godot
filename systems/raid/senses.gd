class_name Senses
extends RefCounted
## What a man up there notices, as the browser version had it (raid-ai.js, sense):
##   - he sees as far as his eyes are good (FactionDb.UNITS view), less at dusk, much less of a man
##     who keeps low, and nobody sees through a wall (the raid checks the tile map)
##   - a man at his ease sees what is in front of him; one who is looking about sees wider; one who
##     is fighting sees nearly all round. At the edge of his sight he catches only a man moving
##     upright (EDGE). Now and then a man at his ease glances over his shoulder (GLANCE_*), so
##     creeping up behind him is a matter of timing (decided 2026-11-26: sharper than the browser).
##   - he is not sure at once: what he sees builds his awareness, quicker the nearer you are and
##     slower if you keep low, and it fades when he loses sight of you. Past SUSPECT he comes to
##     look ("huh?"); at SURE he has seen you.
##   - in the first moments nobody is looking your way: you slipped in unseen.

const SUSPECT := 0.3
const SURE := 1.0
const GAIN := 3.0             # awareness a second, scaled by how near you are within his sight
const FADE := 0.12            # awareness lost a second out of sight
const CROUCHED_SIGHT := 0.42
const CROUCHED_GAIN := 0.45
const STANDING_GAIN := 0.8
const DUSK_SIGHT := 0.45      # at full dark he sees this much less far
const FIGHTING_SIGHT := 1.4
const UNSEEN_START := 8.0     # seconds into a raid during which eyes are elsewhere
const CONE := {"idle": 1.2, "looking": 1.6, "fighting": 2.6}   # half-angle each side, radians
const EDGE := 1.9             # the edge of sight: a man moving upright is caught out to here
const EDGE_GAIN := 0.33       # and is made out this much more slowly there
const MOVING := 0.6           # m/s: faster than this, a man is moving
const GLANCE_EVERY := Vector2(6.0, 12.0)   # seconds between a man's glances about, at his ease
const GLANCE_TURN := 2.6      # how far round he looks, radians either way (150 degrees)
const GLANCE_FOR := 1.5       # seconds he looks before turning back
const TOUCH := 1.1            # this near he knows you are there whichever way he faces


## How far he sees you, in metres. view: his eyes in daylight; dusk 0..1; time: seconds into the raid.
static func sight(view: float, dusk: float, crouched: bool, fighting: bool, time := 999.0) -> float:
	var r := view * (1.0 - DUSK_SIGHT * dusk) * (CROUCHED_SIGHT if crouched else 1.0) * (FIGHTING_SIGHT if fighting else 1.0)
	return r * (0.5 if time < UNSEEN_START else 1.0)


## Whether you are where he is looking. facing and to_you on the ground; state: a CONE key.
static func in_view(state: String, facing: Vector2, to_you: Vector2, crouched: bool, moving := false) -> bool:
	return view_band(state, facing, to_you, crouched, moving) != "none"


## "full": where he is looking; "edge": at the edge of his sight, where only a man moving upright
## is caught; "none".
static func view_band(state: String, facing: Vector2, to_you: Vector2, crouched: bool, moving: bool) -> String:
	if to_you.length() < (TOUCH * 0.5 if crouched else TOUCH):
		return "full"
	var off := absf(facing.angle_to(to_you))
	if off < float(CONE.get(state, CONE.idle)):
		return "full"
	if off < maxf(EDGE, float(CONE.get(state, CONE.idle))) and moving and not crouched:
		return "edge"
	return "none"


## Awareness gained a second while he sees you. edge: only at the edge of his sight.
static func gain(dist: float, sight_range: float, crouched: bool, edge := false) -> float:
	if sight_range <= 0.0:
		return 0.0
	return GAIN * maxf(0.0, 1.3 - dist / sight_range) * (CROUCHED_GAIN if crouched else STANDING_GAIN) * (EDGE_GAIN if edge else 1.0)


# ------------------------------------------------------------------ what he hears
# Your footfalls carry (the browser version's noise): a crouched step barely past arm's length, a
# walk a few metres, a run a long way; louder the heavier you are and in water; half as far through
# a wall. A man who hears anything turns his head that way at once; he grows warier with each step,
# and past SUSPECT comes to look, and then he sees you. Hearing alone never makes him sure: you can
# still be gone before he looks.

const HEARD_CROUCHED := 2.2    # metres a crouched footfall carries
const HEARD_WALKING := 9.0
const HEARD_RUNNING := 22.0
const WET := 1.4               # splashing through water
const THROUGH_WALL := 0.5
const STEP_HEARD := 0.22       # awareness from a footfall at his elbow
const HEARING_TOPS := SURE - 0.2


## How far a footfall carries, in metres. pace: Burden.pace of the one stepping.
static func step_heard(crouched: bool, running: bool, pace: float, wet := false) -> float:
	var r := HEARD_CROUCHED if crouched else (HEARD_RUNNING if running else HEARD_WALKING)
	return r * (2.0 - pace) * (WET if wet else 1.0)


## Awareness a man gains from hearing a footfall this far off, of one that carries this far.
static func hearing_gain(dist: float, reach: float) -> float:
	if reach <= 0.0 or dist >= reach:
		return 0.0
	return STEP_HEARD * (1.2 - dist / reach)


# ------------------------------------------------------------------ the dead
# A man who sees one of his own lying dead near by knows something is wrong: he shouts, goes to the
# body, and searches round it.

const BODY_SEEN := 12.0        # metres he notices a fallen comrade
const BODY_ALARM := 0.8        # his awareness after
const BODY_SEARCH := 3         # corners round it he tries
const BODY_FRESH := 150.0      # seconds a body is fresh enough to alarm him


## Whether a fallen comrade this far off, this many seconds dead, alarms him.
static func body_alarms(dist: float, dead_for: float) -> bool:
	return dist <= BODY_SEEN and dead_for <= BODY_FRESH


# ------------------------------------------------------------------ the party
# A party in a fight shares what it sees: while any one of them sees the man they fight, he calls
# where he is, and all of them know it. Only when none of them sees him do they hunt for him.


## Whether a man knows where his foe is from his party. sightings: one [sees, foe id] for each of
## them fighting; foe_id: the one he fights.
static func party_knows(sightings: Array, foe_id: int) -> bool:
	for s: Array in sightings:
		if s[0] and int(s[1]) == foe_id:
			return true
	return false


## Whether a man goes to look at what he half-noticed (sight past SUSPECT, a step heard): not when
## it is you and his side lets you be (Standing). He knows you, and keeps to his own business.
static func goes_to_look(aware: float, lets_you_be: bool) -> bool:
	return aware > SUSPECT and not lets_you_be
