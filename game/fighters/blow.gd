class_name Blow
extends RefCounted
## One blow as it reaches a man (Fighter.receive_blow): who struck it, how hard and where, and what
## kind of blow it is.

var from: Fighter
var damage := 0.0
var zone := "chest"          # head, chest, stomach, arm or leg
var part := ""               # the Body part the blade crossed first, when it is known (BladeSweep); "": by the zone
var heavy := false           # a heavy (or a blow that staggers like one)
var crushing := false        # an enemy's flared heavy: it breaks any guard but a big shield's
var kind := "cut"            # what it mostly is: cut, pierce or blunt (BlowRules.main_kind of its mix)
var mix := {"cut": 1.0}      # what it is made of: kind -> share (BlowRules.mix_of its weapon)
var crush := false           # a mace's: it beats down a guard held without a shield
var drain := 0.0             # a mace's: breath it knocks out of a man with no shield whom it hits
var shield_wear := 1.0       # how many times the wear a shield takes stopping it (an axe's bites twice)
var stagger_power := -1.0    # how hard it staggers (-1: by whether it is heavy)
var unblockable := false     # a red glint: no guard stops it, only a dodge
var pen := 0.0               # the share of armour it ignores (BlowRules)
var cleave := false          # the weapon, through his guard already, going on into another part (Fighter.cleave_through)


func _init(by: Fighter, harm: float, at_zone: String) -> void:
	from = by
	damage = harm
	zone = at_zone


## Takes on what its weapon (an ItemDb def) makes of a blow: what it is made of, how much armour it
## ignores, and a mace's or an axe's way with a guard. A mace's blow that lands knocks out of a man
## with no shield half again the breath its swing cost.
func of_weapon(weapon: Dictionary, heavy_swing: bool) -> Blow:
	mix = BlowRules.mix_of(weapon)
	kind = BlowRules.main_kind(mix)
	pen = float(weapon.get("pen", 0.0))
	crush = bool(weapon.get("crush", false))
	drain = ShieldRules.CRUSH_DRAIN * BreathRules.swing_cost(float(weapon.get("stam", 0.0)), heavy_swing) if crush else 0.0
	shield_wear = float(weapon.get("shield_wear", 1.0))
	return self


## A thrust: all point, whatever the weapon.
func as_thrust() -> Blow:
	mix = {"pierce": 1.0}
	kind = "pierce"
	return self
