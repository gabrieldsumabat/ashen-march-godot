class_name SwingPace
extends RefCounted
## How a blow holds your feet and your turn while you swing it.
##
## A blow plants your feet: you slow to a shuffle while you swing, more for a heavy and a heavier
## weapon, and backing away while you swing halves it again, so nobody fights walking backwards.
##
## A blow carries you round with it, not the other way: once it is under way you cannot whip it
## round after a man at your side. In a heavy you can hardly turn at all; in a light a little less
## freely than at rest; a longer weapon turns slower still, so a spear swung round does not sweep a
## wide arc. TURN is radians a second, by the kind of blow and its part.

const SWING_FEET := {"light": 0.45, "heavy": 0.25, "recover": 0.65}
const FEET_PER_KG := 0.06      # less for each kg of weapon over an arming sword's
const BACKING_AWAY := 0.5

const TURN := {
	"light": {"windup": 8.0, "strike": 4.5, "recover": 7.0},
	"heavy": {"windup": 2.5, "strike": 1.0, "recover": 3.0},
}
const TURN_REACH := 2.0        # weapons reaching further than this (view_reach, m) turn slower in proportion


## Your pace in a swing, as a share of your walk. kind: "light", "heavy", "recover", or "" (not
## swinging).
static func footwork(kind: String, weapon_kg: float, backwards: bool) -> float:
	if kind == "":
		return 1.0
	var k := float(SWING_FEET.get(kind, 1.0)) - FEET_PER_KG * maxf(0.0, weapon_kg - BreathRules.REFERENCE_KG)
	return maxf(0.12, k) * (BACKING_AWAY if backwards else 1.0)


## How fast you can turn, rad/s, in this kind of blow ("light", "heavy") and part of it ("windup",
## "strike", "recover"); INF when you are not swinging. reach: your weapon's, m.
static func turn_rate(kind: String, part: String, reach: float) -> float:
	if not TURN.has(kind) or not (TURN[kind] as Dictionary).has(part):
		return INF
	return float(TURN[kind][part]) * TURN_REACH / maxf(TURN_REACH, reach)
