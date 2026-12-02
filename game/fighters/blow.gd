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
var kind := "cut"            # cut, pierce or blunt (BlowRules)
var stagger_power := -1.0    # how hard it staggers (-1: by whether it is heavy)
var unblockable := false     # a red glint: no guard stops it, only a dodge
var pen := 0.0               # the share of armour it ignores (BlowRules)
var cleave := false          # the weapon, through his guard already, going on into another part (Fighter.cleave_through)


func _init(by: Fighter, harm: float, at_zone: String) -> void:
	from = by
	damage = harm
	zone = at_zone
