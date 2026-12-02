class_name SwingTell
extends RefCounted
## How an enemy's blow with a weapon held in both hands, a greatsword or a halberd, is told before
## it falls, as a Stormvermin's is in Vermintide: the weapon is gathered up through a wide arc to
## the top of its wind-up, hangs there a moment, and then falls fast. The gathering and the
## hanging together last TOLD_LEAST to TOLD_MOST seconds: the time you have to see the blow and
## answer it. The user (2026-12-01): "it feels like they take a very small swing that doesnt give
## the player enough time to react. I'm ok with them winding up to the top and then a small pause
## that totals 0.5-0.75 seconds then a fast swing downwards."
##
## The arc is in the moves themselves (MoveBook "long_" and "pole_": swung_through); this is the
## time. heavy: a heavy blow, told for longer than a light one. pace: how fast the man swings: 1
## the usual, a knight 0.9, a man with a hurt arm slower still.

const SETS: Array[String] = ["long", "pole"]   # the move sets told so (RaiderRoster.FORGED); a one-handed blow keeps its own pace
const GATHER := {false: 0.4, true: 0.5}        # seconds from the stance to the top of the wind-up: a light blow, a heavy one
const HANG := {false: 0.12, true: 0.2}         # seconds the weapon hangs there
const TOLD_LEAST := 0.5
const TOLD_MOST := 0.75
const FALL := 0.16         # seconds from the top to the blow landing
const HANG_CREEP := 0.1    # the pace a clip keeps while the weapon hangs: still moving, never a dead stop


## Whether a set of moves is told this way.
static func tells(set_name: String) -> bool:
	return SETS.has(set_name)


## Seconds from a blow beginning until it falls: the weapon gathered, then hung.
static func told(heavy: bool, pace := 1.0) -> float:
	return clampf(_usual(heavy) / maxf(pace, 0.01), TOLD_LEAST, TOLD_MOST)


## Seconds of that spent gathering the weapon up to the top of its wind-up.
static func gather(heavy: bool, pace := 1.0) -> float:
	return told(heavy, pace) * float(GATHER[heavy]) / _usual(heavy)


## Seconds of it the weapon hangs at the top.
static func hang(heavy: bool, pace := 1.0) -> float:
	return told(heavy, pace) - gather(heavy, pace)


## The pace a clip plays at while the weapon is gathered, so that a wind-up keyed to last
## clip_seconds takes gather().
static func gather_pace(clip_seconds: float, heavy: bool, pace := 1.0) -> float:
	return clip_seconds / gather(heavy, pace)


## The pace a clip plays at while the blow falls, so that the clip_seconds keyed between the top
## of the wind-up and the blow landing take FALL.
static func fall_pace(clip_seconds: float) -> float:
	return clip_seconds / FALL


static func _usual(heavy: bool) -> float:
	return float(GATHER[heavy]) + float(HANG[heavy])
