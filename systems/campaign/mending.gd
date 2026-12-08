class_name Mending
extends RefCounted
## Osric mends armour at his bench (the browser version's "Mend all armour", paid in materials now
## rather than silver): once he is home and his bench is built, any worn piece you wear, carry or
## keep in the stash comes back whole for materials from the stash. What it takes is what it is
## made of: linen for padding, hide for leather, iron and nails for mail, iron and charcoal for
## plate. A piece worn half through takes half its STUFF, never less than one of each.

const SOUND := 0.99    # condition at which a piece needs nothing
const WORN_STOPS := 0.35   # armour worn right through still stops this share of what it would whole
const BENCH_LEVEL := 1

## What mending a piece worn right through takes.
const STUFF := {
	"coif": {"cloth": 2},
	"straw_hat": {"cloth": 1},
	"wool_hood": {"cloth": 1},
	"leg_wraps": {"cloth": 1},
	"padded_jack": {"cloth": 3},
	"leather_greaves": {"leather": 2},
	"skull_cap": {"iron_ingot": 1},
	"mail_coif": {"iron_ingot": 1, "nails": 2},
	"breastplate": {"iron_ingot": 3, "charcoal": 2, "leather": 1},
	"padded_chausses": {"cloth": 3},
	"gambeson": {"cloth": 4},
	"leather_jack": {"leather": 2},
	"nasal_helm": {"iron_ingot": 1, "nails": 1},
	"kettle_helm": {"iron_ingot": 1, "nails": 2},
	"bascinet": {"iron_ingot": 2, "charcoal": 2},
	"barbute": {"iron_ingot": 2, "charcoal": 1},
	"kaftan": {"cloth": 4},
	"great_helm": {"iron_ingot": 2, "charcoal": 2},
	"mail_chausses": {"iron_ingot": 1, "nails": 3},
	"mail_hauberk": {"iron_ingot": 2, "nails": 4},
	"brigandine": {"iron_ingot": 2, "nails": 3, "cloth": 2},
	"plate_greaves": {"iron_ingot": 2, "charcoal": 2, "leather": 1},
	"plate_harness": {"iron_ingot": 4, "charcoal": 3, "leather": 1},
	"lamellar_coat": {"iron_ingot": 2, "leather": 2},
	"turban_helm": {"iron_ingot": 1, "cloth": 1},
	"buckler": {"iron_ingot": 1, "nails": 1},
	"round_shield": {"timber": 2, "nails": 2},
	"kite_shield": {"timber": 2, "nails": 2, "leather": 1},
	"heater_shield": {"timber": 2, "nails": 2, "leather": 1},
}
const ARMOUR := ["head", "body", "legs", "shield"]


## The share of its protection a piece gives at this condition.
static func stops_share(condition: float) -> float:
	return WORN_STOPS + (1.0 - WORN_STOPS) * condition


static func is_armour(item: Item) -> bool:
	return item != null and item.category() in ARMOUR and item.def().get("cond", false)


## Worn armour you have, the most worn first: what you wear and carry, then the stash.
static func worn(camp: Campaign) -> Array[Item]:
	var out: Array[Item] = []
	var all: Array = camp.loadout.all_items()
	all.append_array(camp.stash.items())
	for it in all:
		if is_armour(it) and it.condition < SOUND:
			out.append(it)
	out.sort_custom(func(a: Item, b: Item) -> bool: return a.condition < b.condition)
	return out


## The materials mending this piece takes: its share of STUFF by how worn it is.
static func cost(item: Item) -> Dictionary:
	var out := {}
	var wear := 1.0 - item.condition
	var full: Dictionary = STUFF.get(item.id, {})
	for id in full:
		out[id] = maxi(1, ceili(int(full[id]) * wear - 0.001))
	return out


## "" when Osric can mend this piece now, else why not.
static func why_not(item: Item, camp: Campaign) -> String:
	if not camp.trade.is_unlocked("osric", camp):
		return "Osric is not home"
	if camp.works.level("bench") < BENCH_LEVEL:
		return "Needs %s built" % CampWorks.MODULES.bench.name
	if not is_armour(item) or item.condition >= SOUND:
		return "Already sound"
	return camp.can_afford({"stuff": cost(item)})


## Mends a piece: its materials go from the stash and it comes back whole.
static func mend(item: Item, camp: Campaign) -> bool:
	if why_not(item, camp) != "":
		return false
	var price := cost(item)
	for id in price:
		camp.stash.take(id, int(price[id]))
	item.condition = 1.0
	return true
