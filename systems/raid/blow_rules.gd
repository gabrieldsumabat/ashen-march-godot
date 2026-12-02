class_name BlowRules
extends RefCounted
## How a blow goes through armour. A weapon's blows are a mix of three kinds (ItemDb "mix"), each
## meeting armour by what the armour is made of (ItemDb "stuff"):
##   cut     the most harm, but stopped by the armour's own share of it (ItemDb "prot"), which
##           climbs steeply from cloth to mail to plate: an edge is soon worth little on a harnessed man
##   pierce  goes through cloth as if it were not there; mail and plate stop their share
##   blunt   the least harm, but goes through cloth and mail; only plate takes anything off it
## "pen" is the share of the armour a blow ignores (a rondel dagger 0.4, a war hammer 0.45). Each
## kind is stopped apart, and the parts that get through make the wound (its kind: whichever did
## most).

const KINDS := ["cut", "pierce", "blunt"]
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


## Whether a blow skates off worn armour that stops this share of its edge: a light blow, mostly an
## edge, on what turns most of one.
static func glances_worn(stops_share: float, heavy: bool, kind: String) -> bool:
	return not heavy and kind == "cut" and stops_share >= GLANCE_STOPS


## What worn armour stops of a blow that ignores pen of it.
static func stops(prot: float, pen: float) -> float:
	return prot * (1.0 - clampf(pen, 0.0, 1.0))


## What a piece of armour (its ItemDb def) stops of one kind of blow, new: a point goes through
## cloth, a club through anything but plate.
static func stops_worn(armour: Dictionary, kind: String, pen := 0.0) -> float:
	var stuff := str(armour.get("stuff", "cloth"))
	if kind == "pierce" and stuff == "cloth":
		return 0.0
	if kind == "blunt" and stuff != "plate":
		return 0.0
	return stops(float((armour.get("prot", {}) as Dictionary).get(kind, 0.0)), pen)


## The share of a blow's harm a part takes when the weapon reaches it through `before` other parts
## of the same man: each part it cuts through takes half of what the last one did.
static func cleave_share(before: int) -> float:
	return pow(CLEAVE_ON, maxi(before, 0))


## What a weapon's blows are made of: kind -> share, the shares summing to 1 (ItemDb "mix", or all
## of its one "type"; a cut without either).
static func mix_of(weapon: Dictionary) -> Dictionary:
	var raw: Dictionary = weapon.get("mix", {str(weapon.get("type", "cut")): 1.0})
	var total := 0.0
	for k in KINDS:
		total += float(raw.get(k, 0.0))
	if total <= 0.0:
		return {"cut": 1.0}
	var out := {}
	for k in KINDS:
		if float(raw.get(k, 0.0)) > 0.0:
			out[k] = float(raw[k]) / total
	return out


## The kind that is most of a mix (kind -> share or harm).
static func main_kind(mix: Dictionary) -> String:
	var best := "cut"
	var most := -1.0
	for k in KINDS:
		if float(mix.get(k, 0.0)) > most:
			most = float(mix.get(k, 0.0))
			best = k
	return best


## What a weapon's blows mostly are.
static func kind_of(weapon: Dictionary) -> String:
	return main_kind(mix_of(weapon))


## A mix as three numbers, [cut, pierce, blunt]: as the wire carries it.
static func mix_to_list(mix: Dictionary) -> Array[float]:
	var out: Array[float] = []
	for k in KINDS:
		out.append(float(mix.get(k, 0.0)))
	return out


## Three numbers back into a mix; anything that is not three shares is a cut.
static func mix_from_list(list: Array) -> Dictionary:
	if list.size() != KINDS.size():
		return {"cut": 1.0}
	var raw := {}
	for i in KINDS.size():
		raw[KINDS[i]] = clampf(float(list[i]), 0.0, 1.0)
	return mix_of({"mix": raw})


## What gets through armour (an ItemDb def, or {} for none) of a blow of this harm and mix, kind by
## kind: kind -> harm. `share`: how much of what it stops it still stops (worn armour stops less,
## Mending.stops_share; an arm under a sleeve a little less again).
static func dealt(harm: float, mix: Dictionary, armour: Dictionary, pen := 0.0, share := 1.0) -> Dictionary:
	var out := {}
	for k in mix:
		var stop := stops_worn(armour, k, pen) * share if not armour.is_empty() else 0.0
		out[k] = harm * float(mix[k]) * (1.0 - stop)
	return out


## The whole of what got through (dealt).
static func total(by_kind: Dictionary) -> float:
	var n := 0.0
	for k in by_kind:
		n += float(by_kind[k])
	return n
