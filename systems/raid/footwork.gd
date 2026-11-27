class_name Footwork
extends RefCounted
## How a man moves about you between blows, as the browser version's men did: nobody orbits at a
## steady speed. He picks a short intention, commits to it for a beat, then picks again, each
## intention at its own pace (a slow stalk, a quick shuffle, a dart, a sudden rush).
##   hold   stands his ground
##   drift  sideways round you, often turning about
##   in     a dart in
##   out    gives ground
##   rush   a burst to close
## Each step: [share of picks, intention, pace range (Vector2.ZERO: keep his pace), beat range in
## seconds, chance he turns about].

const STEPS := [
	[0.2, "hold", Vector2.ZERO, Vector2(0.3, 0.9), 0.0],
	[0.25, "drift", Vector2(0.25, 0.5), Vector2(0.8, 1.6), 0.45],
	[0.15, "drift", Vector2(0.9, 1.3), Vector2(0.25, 0.5), 0.5],
	[0.18, "in", Vector2(1.0, 1.5), Vector2(0.2, 0.45), 0.0],
	[0.12, "out", Vector2(0.5, 1.1), Vector2(0.25, 0.6), 0.0],
	[0.1, "rush", Vector2(1.5, 1.9), Vector2(0.3, 0.5), 0.0],
]


## The next intention: {"intent", "pace" (-1: keep his own), "beat" (seconds to keep it), "turn"
## (turn about first)}.
static func pick(dice: Dice) -> Dictionary:
	var roll := dice.range_f(0.0, 1.0)
	var step: Array = STEPS[STEPS.size() - 1]
	for s: Array in STEPS:
		if roll < float(s[0]):
			step = s
			break
		roll -= float(s[0])
	var pace_range: Vector2 = step[2]
	return {
		"intent": step[1],
		"turn": dice.chance(float(step[4])) if float(step[4]) > 0.0 else false,
		"pace": dice.range_f(pace_range.x, pace_range.y) if pace_range != Vector2.ZERO else -1.0,
		"beat": dice.range_f((step[3] as Vector2).x, (step[3] as Vector2).y),
	}
