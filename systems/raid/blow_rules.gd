class_name BlowRules
extends RefCounted
## How a blow goes through armour, by what it is (ItemDb "type": cut, pierce or blunt) and how much
## of the armour it ignores (ItemDb "pen": a rondel dagger 0.4, a war hammer 0.45), as the browser
## version had it. An edge skates off mail and plate unless it is a heavy; a point finds the rings;
## a mace or a hammer never glances, and mail does little against it (so maces beat the Host).

## The simple armour of a fighter without a Body (Fighter.armor): the share of a blow that gets through, [light, heavy].
const THROUGH := {
	"none": {"cut": [1.0, 1.0], "pierce": [1.0, 1.0], "blunt": [1.0, 1.0]},
	"armored": {"cut": [0.2, 0.65], "pierce": [0.8, 1.0], "blunt": [0.75, 0.9]},
	"super": {"cut": [0.08, 0.4], "pierce": [0.45, 0.9], "blunt": [0.4, 0.75]},
}
const GLANCE_STOPS := 0.6   # worn armour that stops this much of a light cut turns the edge aside
const CLEAVE_ON := 0.5      # what a blow keeps for each part of a man it cuts through into the next


## The share of a blow that gets through an enemy's armour.
static func through(armor: String, heavy: bool, kind: String, pen := 0.0) -> float:
	var row: Array = THROUGH.get(armor, THROUGH.none).get(kind, THROUGH.none.cut)
	var share := float(row[1 if heavy else 0])
	return share + (1.0 - share) * clampf(pen, 0.0, 1.0)


## Whether it skates off and bounces: a light cut on mail or plate.
static func glances(armor: String, heavy: bool, kind: String) -> bool:
	return armor != "none" and not heavy and kind == "cut"


## Whether a blow skates off worn armour that stops this share of it: a light cut on what turns
## most of an edge.
static func glances_worn(stops_share: float, heavy: bool, kind: String) -> bool:
	return not heavy and kind == "cut" and stops_share >= GLANCE_STOPS


## What worn armour stops of a blow that ignores pen of it (Fighter._through_armour).
static func stops(prot: float, pen: float) -> float:
	return prot * (1.0 - clampf(pen, 0.0, 1.0))


## The share of a blow's harm a part takes when the weapon reaches it through `before` other parts
## of the same man: each part it cuts through takes half of what the last one did.
static func cleave_share(before: int) -> float:
	return pow(CLEAVE_ON, maxi(before, 0))


## What a weapon's blows are, from its item ("type"); "cut" without one.
static func kind_of(weapon: Dictionary) -> String:
	return str(weapon.get("type", "cut"))
