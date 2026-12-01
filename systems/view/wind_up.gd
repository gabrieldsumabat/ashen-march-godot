class_name WindUp
extends RefCounted
## How a blow is drawn back while it is not yet known what blow it will be. An attack let go at
## once is a light blow; held to the top of its wind-up it becomes the next heavy one, and the
## next heavy blow is not always drawn on the side the next light one is (a greatsword's second
## light comes from the left, its second heavy from above). A weapon drawn for the light blow and
## then carried across to the heavy one's is seen to go the wrong way first.
##
## So an attack that is held draws the weapon toward where the heavy blow starts, and straight
## there: but not for its first moment (UNSURE), in which a quick press is let go, so that a light
## blow is never begun the wrong way. In that moment a weapon still down where the last blow ended
## comes up toward the ready, which is on the way to any draw. Let go on the way, the weapon is
## drawn for the light blow after all, from wherever it has got to, and is given time enough to
## get there (LET_GO).

const UNSURE := 0.12   # seconds an attack is held before the weapon is drawn for the heavy blow
const LET_GO := 0.12   # seconds a blow let go late in its wind-up still takes to be drawn
const RISE := 0.3      # seconds a held weapon takes to come up from where the last blow ended
## A heavy blow held back is drawn this much further than where it starts, in the eye's frame: to
## the right, up, and back toward you. Every heavy's start leaves room for it (tests/view).
const HELD_BACK := Vector3(0.03, 0.04, 0.02)


## The cut the weapon is drawn for. held: the attack has not been let go since the wind-up began.
static func drawn_for(light: String, heavy: String, held: bool) -> String:
	return heavy if held else light


## How far a held weapon has gathered toward where the heavy blow starts (0 to 1). spent: seconds
## the wind-up has run. length: seconds it lasts. It stays where it was while a quick press might
## yet be let go (UNSURE, or half of a short wind-up), then goes all the way in what is left.
static func gathered(spent: float, length: float) -> float:
	var still := minf(UNSURE, length * 0.5)
	var t := clampf((spent - still) / maxf(length - still, 0.0001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## How far a held weapon has come up from where the wind-up found it toward the ready (0 to 1),
## quickly at first. spent: seconds the wind-up has run. A heavy blow is drawn from there (gathered),
## so one begun at the ready is drawn from the ready, and one begun where the last blow ended does
## not wait down there.
static func risen(spent: float) -> float:
	var t := clampf(spent / RISE, 0.0, 1.0)
	return 1.0 - (1.0 - t) * (1.0 - t)


## How far through its present course a wind-up is (0 to 1). share: how far through the whole
## wind-up it is. from: the share at which it was last set on a new course (let_go).
static func through(share: float, from: float) -> float:
	return clampf((share - from) / maxf(1.0 - from, 0.0001), 0.0, 1.0)


## A held wind-up let go: it is set on a new course, for the light blow. spent: seconds it has
## run. length: seconds it was to last. Returns "length", how long it lasts now, which is longer
## only if less than LET_GO was left of it, and "from", the share of that at which the new course
## begins.
static func let_go(spent: float, length: float) -> Dictionary:
	var lasts := spent + maxf(length - spent, LET_GO)
	return {"length": lasts, "from": spent / lasts}
