class_name Senses
extends RefCounted
## What a man up there notices, as the browser version had it (raid-ai.js, sense):
##   - he sees as far as his eyes are good (FactionDb.UNITS view), less at dusk, much less of a man
##     who keeps low, and nobody sees through a wall (the raid checks the tile map)
##   - a man at his ease sees only what is in front of him; one who is looking about sees wider;
##     one who is fighting sees nearly all round. Creep up behind him and he does not turn.
##   - he is not sure at once: what he sees builds his awareness, quicker the nearer you are and
##     slower if you keep low, and it fades when he loses sight of you. Past SUSPECT he comes to
##     look ("huh?"); at SURE he has seen you.
##   - in the first moments nobody is looking your way: you slipped in unseen.

const SUSPECT := 0.3
const SURE := 1.0
const GAIN := 2.4             # awareness a second, scaled by how near you are within his sight
const FADE := 0.25            # awareness lost a second out of sight
const CROUCHED_SIGHT := 0.42
const CROUCHED_GAIN := 0.45
const STANDING_GAIN := 0.8
const DUSK_SIGHT := 0.45      # at full dark he sees this much less far
const FIGHTING_SIGHT := 1.4
const UNSEEN_START := 15.0    # seconds into a raid during which eyes are elsewhere
const CONE := {"idle": 0.9, "looking": 1.25, "fighting": 2.6}   # half-angle each side, radians
const TOUCH := 1.1            # this near he knows you are there whichever way he faces


## How far he sees you, in metres. view: his eyes in daylight; dusk 0..1; time: seconds into the raid.
static func sight(view: float, dusk: float, crouched: bool, fighting: bool, time := 999.0) -> float:
	var r := view * (1.0 - DUSK_SIGHT * dusk) * (CROUCHED_SIGHT if crouched else 1.0) * (FIGHTING_SIGHT if fighting else 1.0)
	return r * (0.5 if time < UNSEEN_START else 1.0)


## Whether you are where he is looking. facing and to_you on the ground; state: a CONE key.
static func in_view(state: String, facing: Vector2, to_you: Vector2, crouched: bool) -> bool:
	if to_you.length() < (TOUCH * 0.5 if crouched else TOUCH):
		return true
	return absf(facing.angle_to(to_you)) < float(CONE.get(state, CONE.idle))


## Awareness gained a second while he sees you.
static func gain(dist: float, sight_range: float, crouched: bool) -> float:
	if sight_range <= 0.0:
		return 0.0
	return GAIN * maxf(0.0, 1.3 - dist / sight_range) * (CROUCHED_GAIN if crouched else STANDING_GAIN)


# ------------------------------------------------------------------ what he hears
# Your footfalls carry (the browser version's noise): a crouched step barely past arm's length, a
# walk a few metres, a run a long way; louder the heavier you are and in water; half as far through
# a wall. A man who hears you grows warier with each step, and past SUSPECT turns and comes to look,
# and then he sees you. Hearing alone never makes him sure: you can still be gone before he looks.

const HEARD_CROUCHED := 1.5    # metres a crouched footfall carries
const HEARD_WALKING := 6.5
const HEARD_RUNNING := 15.0
const WET := 1.4               # splashing through water
const THROUGH_WALL := 0.5
const STEP_HEARD := 0.22       # awareness from a footfall at his elbow
const HEARING_TOPS := SUSPECT + 0.25


## How far a footfall carries, in metres. pace: Burden.pace of the one stepping.
static func step_heard(crouched: bool, running: bool, pace: float, wet := false) -> float:
	var r := HEARD_CROUCHED if crouched else (HEARD_RUNNING if running else HEARD_WALKING)
	return r * (2.0 - pace) * (WET if wet else 1.0)


## Awareness a man gains from hearing a footfall this far off, of one that carries this far.
static func hearing_gain(dist: float, reach: float) -> float:
	if reach <= 0.0 or dist >= reach:
		return 0.0
	return STEP_HEARD * (1.2 - dist / reach)
