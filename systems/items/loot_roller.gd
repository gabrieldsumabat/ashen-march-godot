class_name LootRoller
extends RefCounted
## Draws items from a loot table. Everything drawn is "found in raid".


## abundance scales how many items are drawn: a map picked clean recently gives less (see
## CampaignDirector). place: the kind of place it stands in (LootTables.PLACES), which a store's
## contents follow. Worn things come out part-used.
static func roll(table_id: String, tier: int, dice: Dice, abundance := 1.0, place := "") -> Array[Item]:
	var out: Array[Item] = []
	var table: Dictionary = LootTables.TABLES.get(table_id, {})
	if table.is_empty():
		return out
	var pool := []
	var weights := []
	for e in LootTables.rows_in(table_id, place):
		var min_tier := int(e[4]) if e.size() > 4 else 1
		var max_tier := int(e[5]) if e.size() > 5 else 9
		if tier >= min_tier and tier <= max_tier:
			pool.append(e)
			weights.append(float(e[1]))
	var draws := int(round(dice.range_i(int(table.rolls[0]), int(table.rolls[1])) * abundance))
	for i in draws:
		var e: Array = dice.pick_weighted(pool, weights)
		if e == null or str(e[0]) == "":
			continue
		var lo := int(e[2]) if e.size() > 2 else 1
		var hi := int(e[3]) if e.size() > 3 else lo
		var it := Item.found(str(e[0]), dice.range_i(lo, hi))
		if it.def().get("cond", false):
			it.condition = dice.range_f(0.4, 1.0)
		if it.def().has("pool") and int(it.def().pool) > 1:
			it.uses = dice.range_i(1, int(it.def().pool))
		out.append(it)
	return out


## Fills a grid with a roll. Coins and anything that doesn't fit are merged or dropped; returns
## what didn't fit, so callers can spill it onto the ground.
static func fill(grid: ItemGrid, items: Array[Item]) -> Array[Item]:
	var spill: Array[Item] = []
	for it in items:
		if not grid.add(it):
			spill.append(it)
	return spill
