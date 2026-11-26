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
