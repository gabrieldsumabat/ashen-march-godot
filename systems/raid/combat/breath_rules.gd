class_name BreathRules
extends RefCounted
## Breath, the bar every swing, block and shove draws on.
##
## A swing costs the swinger breath by his weapon (ItemDb "stam"), a heavy more than twice a light.
## A blocked blow takes breath from the blocker: a heavy more than twice a light, more from a
## heavier weapon (its weight against an arming sword's), more or less by the side it comes from
## (BlockRules.side_cost), more with a bad arm, and less behind a weapon that guards well (ItemDb
## "guard": 0.65 a longsword, 1.2 a hatchet).
##
## Breath comes back once it has waited: a moment after a swing or a push, longer after a blow or a
## shove taken on the guard (so a guard under blows that keep coming gets nothing back), longest
## after the guard is broken. A raised guard gets it back slowly; a heavy load and hunger slow it
## more.

const BREATH := 50.0           # a man's breath, a full bar of it (enemies have their own, Raider)
const LIGHT_SWING := 0.75
const HEAVY_SWING := 1.65
const GUARD_LIGHT := 12.0
const GUARD_HEAVY := 26.0
const REFERENCE_KG := 1.2      # an arming sword
const BAD_ARM := 0.25

const BREATH_BACK := 12.0      # a second, at rest: an empty bar of 50 fills in about four seconds
const GUARDING_BACK := 0.4     # with the guard up
const SPENT_WAIT := 0.7        # seconds before it comes back after a swing or a push
const BATTERED_WAIT := 1.5     # after a blow or a shove taken on the guard
const BROKEN_WAIT := 2.5       # after the guard is broken
const RESERVE_MOST := 0.25    # the most of his bar an enemy keeps back for his guard (the user, 2026-12-03: a quarter, not half)


## Breath a swing costs, from the weapon's stamina figure.
static func swing_cost(weapon_stam: float, heavy: bool) -> float:
	return weapon_stam * (HEAVY_SWING if heavy else LIGHT_SWING)


## Whether a man has the breath to begin a blow: all of what it will cost him (swing_cost), never a
## swing he cannot pay for.
static func can_swing(breath: float, cost: float) -> bool:
	return breath >= cost


## Breath a blocked blow takes from the blocker. from_side: what the side it comes from makes of
## the cost (BlockRules.side_cost); 1 is what a block costs.
static func guard_damage(attacker_kg: float, heavy: bool, guard: float, from_side := 1.0, arms_bad := 0) -> float:
	var weight := clampf(attacker_kg / REFERENCE_KG, 0.6, 2.5)
	return (GUARD_HEAVY if heavy else GUARD_LIGHT) * weight * guard * from_side * (1.0 + BAD_ARM * arms_bad)


## Breath back over dt once the wait is over. recovery: what a heavy load and hunger leave of it.
static func breath_back(guard_up: bool, recovery: float, dt: float) -> float:
	return BREATH_BACK * (GUARDING_BACK if guard_up else 1.0) * recovery * dt


## Whether an enemy may begin a blow and still keep back the breath to block one blow (block_cost: a light):
## never more than RESERVE_MOST of his bar, nor so much that a full bar could not pay for the blow.
static func keeps_reserve(breath: float, most: float, cost: float, block_cost: float) -> bool:
	var reserve := minf(block_cost, minf(most * RESERVE_MOST, most - cost))
	return can_swing(breath, cost) and breath - cost >= reserve
