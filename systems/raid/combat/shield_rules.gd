class_name ShieldRules
extends RefCounted
## A shield on the arm takes the blow instead of the weapon: its figure (ItemDb "block": a buckler
## 0.6, a heater 0.35) replaces the weapon's guard, and it opens the parry window (ItemDb "parry",
## seconds added: a buckler 0.15, a kite 0.04). Small shields parry, big ones block: a round
## shield, a kite or a heater can even hold a flared heavy, which breaks any other guard, at a
## heavy price in breath (CRUSH_ON_SHIELD). It needs a hand free (Loadout.shield_in_use). Each blow
## it takes wears it; worn through, it splits.

const PARRY_WINDOW := 0.2       # seconds after the guard comes up in which a blow is parried
const SHIELD_BLOCKS := 0.2      # a man with a shield gets his guard up this much more often
const SHIELD_PARRIES := 2.0     # and parries this much more often for each second it adds
const MOST_PARRY := 0.85
const SHIELD_WEAR := 0.0016     # condition a shield loses for each point of a blow it stops
const FLANK_COS := 0.3          # a kite counts a blow from this far round on its side as from the front (from_front)
const CRUSH_ON_SHIELD := 2.5    # a flared heavy held on a big shield (ItemDb "holds") costs this many heavies
const CRUSH_DRAIN := 1.5        # a mace (ItemDb "crush") that lands knocks this many times its swing's breath out of a man with no shield


## The parry window behind this shield ({} for none).
static func parry_window(shield: Dictionary) -> float:
	return PARRY_WINDOW + float(shield.get("parry", 0.0))


## What a blocked blow costs, as a multiple: the shield's figure, or the weapon's without one.
static func guard_of(weapon_guard: float, shield: Dictionary) -> float:
	return float(shield.get("block", weapon_guard))


## An enemy's chance to time his guard for a parry, with this shield on his arm.
static func parry_odds(parry_skill: float, shield: Dictionary) -> float:
	return minf(MOST_PARRY, parry_skill + SHIELD_PARRIES * float(shield.get("parry", 0.0)))


## Condition a shield loses stopping a blow of this damage.
static func shield_wear(damage: float) -> float:
	return damage * SHIELD_WEAR


## Whether a blow that lands comes from the front (one from behind lands harder: Fighter). facing,
## to_attacker: flat, normalised. A kite (ItemDb "flank") covers the left side as well.
static func from_front(facing: Vector3, to_attacker: Vector3, shield: Dictionary) -> bool:
	if facing.dot(to_attacker) > 0.17:
		return true
	return shield.get("flank", false) and Vector3.UP.cross(facing).dot(to_attacker) > FLANK_COS


## Whether a blow beats a guard down and comes on through it: a mace's (ItemDb "crush"), on a guard
## held without a shield. A shield holds it.
static func crushes(crush: bool, shield: Dictionary) -> bool:
	return crush and shield.is_empty()
