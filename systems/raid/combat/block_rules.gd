class_name BlockRules
extends RefCounted
## What a blocked blow does to the one who blocked it, as in Vermintide: the guard holds, but the
## blow lands like a hit. You are shoved back off your feet and stunned for a moment, with no
## swing and no dodge until you find them again. A heavier weapon hits the guard harder; a heavier
## weapon of your own braces it.
##
## A raised guard covers every side, at a price by where the blow comes from (decided 2026-12-01):
## from the quarter before you, 45 degrees either side of where you face, it costs half what a
## block costs; from either flank, what a block costs; from the quarter behind you, twice that. A
## kite (ItemDb "flank") covers the left flank as it does the front.
##
## An enemy's guard differs in two things. His breath is tuned as his guard's while he faces his
## man (RaiderRoster.TYPES), so a blow from his front costs him the whole of a block. And when his guard
## is beaten down for want of breath, half the blow gets through it; yours still stops the blow it
## met, as a guard smashed aside by a flared heavy does.

const STUN_LIGHT := 0.4        # seconds rocked by a blocked light blow of an arming sword
const STUN_HEAVY := 0.55       # and by a blocked heavy
const PUSH := 2.6              # m/s of shove from a blocked light blow of an arming sword
const HEAVY_PUSH := 1.9        # a heavy shoves this many times harder
const FROM_BEHIND := 1.3       # caught on the guard from the side or behind: twisted round, rocked more

const FRONT := "front"
const FLANK := "flank"
const BACK := "back"
const QUARTER := 45.0          # degrees either side of straight ahead, and of straight behind
const SIDE_COST := {"front": 0.5, "flank": 1.0, "back": 2.0}
const BEATEN_LETS := 0.5       # of a blow gets through an enemy's guard as it is beaten down


## Seconds you are stunned. weights: 1 is an arming sword.
static func stun(attacker_weight: float, own_weight: float, heavy: bool, behind := false) -> float:
	var t := (STUN_HEAVY if heavy else STUN_LIGHT) * sqrt(_hit(attacker_weight)) / _brace(own_weight)
	return t * (FROM_BEHIND if behind else 1.0)


## How hard you are shoved back, in m/s.
static func push(attacker_weight: float, own_weight: float, heavy: bool, behind := false) -> float:
	var v := PUSH * _hit(attacker_weight) / _brace(own_weight) * (HEAVY_PUSH if heavy else 1.0)
	return v * (FROM_BEHIND if behind else 1.0)


static func _hit(weight: float) -> float:
	return clampf(weight, 0.6, 2.0)


static func _brace(weight: float) -> float:
	return sqrt(clampf(weight, 0.8, 1.6))


## The side of a guard a blow comes from: FRONT, FLANK or BACK. facing, to_attacker: flat,
## normalised.
static func side_of(facing: Vector3, to_attacker: Vector3, shield: Dictionary) -> String:
	var ahead := facing.dot(to_attacker)
	var quarter := cos(deg_to_rad(QUARTER))
	if ahead >= quarter:
		return FRONT
	if ahead <= -quarter:
		return BACK
	var on_left := Vector3.UP.cross(facing).dot(to_attacker) > 0.0
	return FRONT if on_left and shield.get("flank", false) else FLANK


## What a blow on a guard costs from that side, as a multiple of what a block costs. yours: the
## guard is a player's, not an enemy's.
static func side_cost(side: String, yours: bool) -> float:
	var cost := float(SIDE_COST[side])
	return cost if yours else maxf(1.0, cost)


## The share of a blow that gets through a guard beaten down for want of breath.
static func through_beaten(yours: bool) -> float:
	return 0.0 if yours else BEATEN_LETS
