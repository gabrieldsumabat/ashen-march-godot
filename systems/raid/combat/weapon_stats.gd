class_name WeaponStats
extends RefCounted
## What a weapon makes of a blow, the same for every hand that holds it, yours or an enemy's: how hard
## it lands, how far it reaches and how long it takes. Each rig's blows (Weapons.ALL) were tuned for
## one weapon (RIG_REF); another weapon on the same rig scales them by its own numbers (ItemDb "dmg",
## "reach", "blow"), and a dull edge takes off its share (ItemUse.edge_share).

## Each rig's reference weapon.
const RIG_REF := {"sword": "arming_sword", "axe": "bearded_axe", "spear": "spear", "greatsword": "greatsword",
	"knife": "seax", "mace": "flanged_mace", "staff": "quarterstaff", "polearm": "halberd", "estoc": "estoc"}
## The harm each rig's blows were tuned for (its reference weapon's, before the 2026-12-02 rebalance):
## a weapon's blows are the rig's scaled by its own harm against this.
const RIG_TUNED_DMG := {"sword": 27.0, "axe": 33.0, "spear": 25.0, "greatsword": 42.0, "knife": 17.0, "mace": 26.0, "staff": 17.0, "polearm": 40.0, "estoc": 30.0}
const DEFAULT_REACH := 2.0


## The rig a weapon is swung on ("" for none).
static func rig_of(weapon: Dictionary) -> String:
	var rig := str(weapon.get("rig", ""))
	return rig if RIG_REF.has(rig) else ""


## How much harder or lighter than its rig's blows this weapon's are, at this edge.
static func harm_scale(weapon: Dictionary, condition := 1.0) -> float:
	var rig := rig_of(weapon)
	if rig == "":
		return 1.0
	var ref := ItemDb.def(RIG_REF[rig])
	var edge := ItemUse.edge_share(condition) if weapon.get("cond", false) else 1.0
	return float(weapon.get("dmg", ref.dmg)) / float(RIG_TUNED_DMG[rig]) * edge


## How long its blows take against its rig's (more than 1: slower).
static func pace(weapon: Dictionary) -> float:
	var rig := rig_of(weapon)
	if rig == "":
		return 1.0
	var ref := ItemDb.def(RIG_REF[rig])
	return float(weapon.get("blow", ref.blow)) / float(ref.blow)


## How far its blows reach, eye or middle to the steel's end (m): its rig's, by its own length
## against the reference weapon's.
static func reach(weapon: Dictionary) -> float:
	var rig := rig_of(weapon)
	if rig == "":
		return DEFAULT_REACH
	var ref := ItemDb.def(RIG_REF[rig])
	return float(Weapons.ALL[rig].view_reach) * float(weapon.get("reach", ref.reach)) / float(ref.reach)


## The harm of one of its light or heavy blows, taken over its rig's chain of them: what a man who does
## not follow the chain blow by blow (an enemy) strikes with.
static func blow_harm(weapon: Dictionary, heavy: bool, condition := 1.0) -> float:
	var rig := rig_of(weapon)
	if rig == "":
		return 0.0
	var chain: Array = Weapons.ALL[rig].heavy if heavy else Weapons.ALL[rig].light
	var sum := 0.0
	for entry: Dictionary in chain:
		sum += float(entry.dmg)
	return sum / maxf(1.0, chain.size()) * harm_scale(weapon, condition)
