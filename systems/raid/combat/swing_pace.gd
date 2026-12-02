class_name SwingPace
extends RefCounted
## How a blow holds your feet and your turn while you swing it, and the rhythm an enemy's own
## blow keeps (a slow raise, a held beat, then fast into the impact, as Vermintide's Stormvermin).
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

const RAISE := {"heavy": 0.95, "light": 1.15}   # pace of a wind-up: a heavy plays slow, a light is brisk but plain to see
const HEAVY_SPEEDUP := 1.25    # gold and red heavies: the wind-up only
const TOP_SLOWS := {"heavy": 0.4, "light": 0.6}   # how far the wind-up slows as it reaches the top
const SLOWS_FROM := 0.65       # of the wind-up, it begins to slow here
const HELD_CREEP := 0.15       # the pace of the held beat at the top: never a dead stop
const STRIKE := 1.8            # the blow itself is fast...
const STRIKE_QUICKENS := 1.5   # ...and faster into the impact
const FOLLOW_THROUGH := Vector2(1.6, 0.9)   # the pace bleeding off after the impact...
const FOLLOW_SPAN := 0.15      # ...over this share of the move
const SKILL_FLOOR := 0.6       # a man with no skill waits this much the longer: the pause is divided by it plus his skill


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


## The pace of an enemy's wind-up, r (0..1) of the way to the top: slower as it gathers, and a
## heavy's quicker only here, so the fall of the blade stays readable. swing, tell: his pace and
## how quick his rank makes it.
static func raise_pace(heavy: bool, swing: float, tell: float, r: float) -> float:
	var kind := "heavy" if heavy else "light"
	var base := float(RAISE[kind]) * swing * tell
	var sp := base * lerpf(1.0, float(TOP_SLOWS[kind]), smoothstep(SLOWS_FROM, 1.0, r))
	return sp * HEAVY_SPEEDUP if heavy else sp


## The pace of the blow itself, p (0..1) of the way from the top to the impact.
static func strike_pace(p: float) -> float:
	return lerpf(STRIKE, STRIKE * STRIKE_QUICKENS, clampf(p, 0.0, 1.0))


## The pace bleeding off after the impact, q (0..1) of the way through the follow-through.
static func follow_pace(q: float) -> float:
	return lerpf(FOLLOW_THROUGH.x, FOLLOW_THROUGH.y, clampf(q, 0.0, 1.0))


## How long he waits before the next blow: the pause he rolled, shorter the more skill he has,
## longer the more patient he is (DefenceOdds.patience).
static func pause_after(rolled: float, skill: float, patience: float) -> float:
	return rolled / (SKILL_FLOOR + skill) * patience
