class_name GuardRules
extends RefCounted
## What becomes of a blow that meets a raised guard (as in Vermintide): parried if the guard went
## up just in time and its owner faces the attacker; smashed aside if it is a flared heavy and he
## holds no big shield; crushed through if it is a mace's and he holds no shield; held, at a price
## in breath, if he has the breath for it; and beaten down if he has not (BlockRules.through_beaten
## says how much then gets through). Fighter works out the facts and applies the verdict.

const PARRIED := "parried"       # the attacker reels, and the parrier may strike back
const SMASHED := "smashed"       # a flared heavy knocks the guard aside and stops there
const CRUSHED := "crushed"       # a mace beats the guard down and comes on through it
const HELD := "held"             # the guard stops it, at a price in breath
const BEATEN := "beaten"         # no breath for the blow: the guard is beaten down

const PARRY_FACING_COS := 0.6    # about 53 degrees either side: you must be facing who you parry
const RIPOSTE_TIME := 0.8        # seconds after a parry in which a counter lands
const PARRY_COST := 3.0          # breath a parry costs
const PARRIED_REEL := Vector2(0.8, 2.0)   # seconds the parried attacker reels, and the power that does it
const BROKEN_STAGGER := 1.5      # seconds reeling after a heavy breaks you
const BROKEN_POWER := 3.0        # nothing resists a broken guard's reel
const BROKEN_PUSH := 1.2         # times a blocked heavy's shove: sent staggering back
const BEATEN_STAGGER := 0.9      # seconds the guard is gone after it is beaten down for want of breath


## How a blow meets a raised guard. facing_dot: how squarely he faces the attacker (flat, 1 is
## straight at him); guard_age: seconds since the guard went up; window: the seconds he has to
## parry in; cost: what the guard would pay to hold it (block_cost).
static func verdict(facing_dot: float, guard_age: float, window: float, crushing: bool, crush: bool, shield: Dictionary, stamina: float, cost: float) -> String:
	if facing_dot > PARRY_FACING_COS and guard_age <= window:
		return PARRIED
	if crushing and not shield.get("holds", false):
		return SMASHED
	if ShieldRules.crushes(crush, shield):
		return CRUSHED
	return HELD if stamina >= cost else BEATEN


## What holding a blow costs in breath: the base cost, and a big shield holding a flared heavy pays
## for it.
static func block_cost(base: float, crushing: bool) -> float:
	return base * ShieldRules.CRUSH_ON_SHIELD if crushing else base
