class_name WarDealing
extends RefCounted
## What passes between you and a side's man at his base, in a raid, out of what you carry (your
## belt, your pack and your pouch; what you wear is not his to take): whether the quest in your
## hand is done, the handing over of what it asks for, his pay into your pack, the kit your side
## owes you at the end, and his barter (STOCK). What will not fit on you is given back as a heap
## to lay at your feet.

const SELL_RATE := 0.6         # of its worth, what the dragoman pays in silver for a valuable

## A side's man's goods: each {"item", "n", "for": {item id: n} out of your pack, "after": how
## many of his quests you must have handed in}.
const STOCK := {
	FactionDb.THE_ORDER: [
		{"item": "poultice", "n": 1, "for": {"herbs": 2}, "after": 1},
		{"item": "flanged_mace", "n": 1, "for": {"iron_ingot": 2}, "after": 2},
		{"item": "kettle_helm", "n": 1, "for": {"iron_ingot": 2, "leather": 1}, "after": 2},
		{"item": "kite_shield", "n": 1, "for": {"timber": 2, "leather": 2}, "after": 3},
		{"item": "mail_hauberk", "n": 1, "for": {"iron_ingot": 4, "coin": 60}, "after": 4},
		{"item": "great_helm", "n": 1, "for": {"iron_ingot": 3, "coin": 80}, "after": 5},
	],
	FactionDb.MAMLUKS: [
		{"item": "tincture", "n": 1, "for": {"honey": 1}, "after": 1},
		{"item": "sabre", "n": 1, "for": {"iron_ingot": 2}, "after": 2},
		{"item": "turban_helm", "n": 1, "for": {"iron_ingot": 1, "cloth": 2}, "after": 2},
		{"item": "round_shield", "n": 1, "for": {"timber": 2, "leather": 1}, "after": 3},
		{"item": "kaftan", "n": 1, "for": {"cloth": 4}, "after": 3},
		{"item": "lamellar_coat", "n": 1, "for": {"iron_ingot": 4, "coin": 60}, "after": 5},
	],
}


## How many of each thing you carry: {item id: n}. found_only: only what was found this raid.
static func carried(kit: Loadout, found_only := false) -> Dictionary:
	var out := {}
	for g in kit.all_grids():
		for it in g.items():
			if not found_only or it.found_in_raid:
				out[it.id] = int(out.get(it.id, 0)) + it.count
	return out


## How many of one thing you carry.
static func carries(kit: Loadout, item_id: String) -> int:
	var n := 0
	for g in kit.all_grids():
		n += g.count(item_id)
	return n


## The portions of food you carry.
static func portions(kit: Loadout) -> int:
	var n := 0.0
	for g in kit.all_grids():
		for it in g.items():
			n += Campaign.portions_in(it)
	return int(n)


## Whether the quest in your hand from a side is done, with what you carry.
static func ready(war: HolyWar, side: String, kit: Loadout) -> bool:
	return war.has_taken(side) and progress(war, side, kit).all(func(p: Array) -> bool: return p[0] >= p[1])


## How far each objective of the quest in your hand has got: [[done, of], ...] in their order.
static func progress(war: HolyWar, side: String, kit: Loadout) -> Array:
	var have := carried(kit)
	var found := carried(kit, true)
	var food := portions(kit)
	return (war.quest(side).objectives as Array).map(func(o: Dictionary) -> Array: return war.progress(side, o, have, found, food))


## You hand the quest in: what it asks for leaves your pack, and his pay comes into it.
## {"done": false} if it is not ready; else {"done", "casket": the casket changed hands,
## "given": what he paid, [[item id, n]], "heap": what of that would not fit on you}.
static func hand_in(war: HolyWar, side: String, kit: Loadout) -> Dictionary:
	if not ready(war, side, kit):
		return {"done": false}
	var takes := war.takes(side)
	for id: String in takes:
		if id == "food":
			_take_food(kit, int(takes[id]))
		else:
			_take(kit, id, int(takes[id]), _found_only(war, side, id))
	var got := war.hand_in(side)
	return {"done": true, "casket": bool(got.casket), "given": got.gives, "heap": _give(kit, got.gives)}


## Your side's commander gives its best man's kit, once: {"given", "heap"} as hand_in's.
static func take_gear(war: HolyWar, kit: Loadout) -> Dictionary:
	var gear := war.give_gear().map(func(id: String) -> Array: return [id, 1])
	return {"given": gear, "heap": _give(kit, gear)}


## A side's man's goods you may barter for now: the entries of STOCK his quests have opened.
static func offers(war: HolyWar, side: String) -> Array:
	if not war.deals(side):
		return []
	return (STOCK.get(side, []) as Array).filter(func(e: Dictionary) -> bool: return int(war.next[side]) >= int(e.after))


## Why you cannot have an offer, or "" if you can: what you are short of.
static func why_not(offer: Dictionary, kit: Loadout) -> String:
	var have := carried(kit)
	var short: Array[String] = []
	for id: String in offer.for:
		var lacking := int(offer.for[id]) - int(have.get(id, 0))
		if lacking > 0:
			short.append("%d %s" % [lacking, ItemDb.display_name(id).to_lower()])
	return "" if short.is_empty() else "You are short %s." % ", ".join(short)


## You barter for an offer: its price leaves your pack and it comes into it. {"done": false}
## if you are short; else {"done", "heap": it, if it would not fit on you}.
static func buy(offer: Dictionary, kit: Loadout) -> Dictionary:
	if why_not(offer, kit) != "":
		return {"done": false}
	for id: String in offer.for:
		_take(kit, id, int(offer.for[id]), false)
	return {"done": true, "heap": _give(kit, [[offer.item, offer.n]])}


## What the dragoman would pay in silver for every valuable you carry (never coin, never a thing
## a quest wants).
static func valuables_worth(kit: Loadout) -> int:
	var worth := 0.0
	for it in _valuables(kit):
		worth += it.value() * SELL_RATE
	return int(worth)


## He takes them and counts the silver into your pack. Returns the silver.
static func sell_valuables(kit: Loadout) -> int:
	var silver := valuables_worth(kit)
	for it in _valuables(kit):
		for g in kit.all_grids():
			g.remove(it)
	var left := silver
	while left > 0:   # silver pennies stack so high and no higher
		var purse := Item.found("coin", mini(left, int(ItemDb.def("coin").get("stack", 200))))
		left -= purse.count
		if not kit.take_in(purse):
			break
	return silver


static func _valuables(kit: Loadout) -> Array[Item]:
	var out: Array[Item] = []
	for g in kit.all_grids():
		for it in g.items():
			if it.category() == "valuable" and it.id != "coin":
				out.append(it)
	return out


static func _found_only(war: HolyWar, side: String, item_id: String) -> bool:
	for o: Dictionary in war.quest(side).objectives:
		if o.kind == "hand" and str(o.item) == item_id:
			return bool(o.get("found", false))
	return false


## Takes n of an item out of what you carry, from wherever it lies.
static func _take(kit: Loadout, item_id: String, n: int, found_only: bool) -> void:
	for g in kit.all_grids():
		var here := mini(n, g.count(item_id, found_only))
		if here > 0 and g.take(item_id, here, found_only):
			n -= here
		if n <= 0:
			return


## Takes food out of what you carry until so many portions have gone, the smallest things first.
static func _take_food(kit: Loadout, wanted: int) -> void:
	var food: Array = []
	for g in kit.all_grids():
		for it in g.items():
			if int(it.def().get("portions", 0)) > 0:
				food.append([it, g])
	food.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0].def().portions) < int(b[0].def().portions))
	for pair: Array in food:
		var it: Item = pair[0]
		var each := int(it.def().portions)
		while wanted > 0 and it.count > 0:
			it.count -= 1
			wanted -= each
		if it.count <= 0:
			(pair[1] as ItemGrid).remove(it)
		if wanted <= 0:
			return


## Puts things on you: worn if the slot is free, else carried. Returns what would not fit.
static func _give(kit: Loadout, pairs: Array) -> Array[Item]:
	var heap: Array[Item] = []
	for pair: Array in pairs:
		for i in int(pair[1]):
			var it := Item.make(str(pair[0]))
			if not kit.pick_up(it) and not kit.take_in(it):
				heap.append(it)
	return heap
