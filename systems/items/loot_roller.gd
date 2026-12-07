class_name LootRoller
extends RefCounted
## Draws items from a loot table. Everything drawn is "found in raid".

const GOOD_VALUE := 40.0   # a row worth this much silver or more is one of a table's better rolls
const POOR_VALUE := 10.0   # and one worth less than this, or nothing at all, one of its worse
const LEAN := 2.0          # at the best quality a better roll is this many times as likely and a worse one as many times less; at the worst, the other way
const TIERS_UP := 2        # the best quality opens rows this many tiers above the map's own


## abundance scales how many items are drawn: a map picked clean recently gives less (see
## CampaignDirector). place: the kind of place it stands in (LootTables.PLACES), which a store's
## contents follow. quality: how good its pickings are, 0 to 1 (LootQuality: by how near the castle
## it stands), or LootQuality.NONE for the table as it is. With a quality the table's rows stay,
## but its better rolls come up more or less often (_leaning), the richer rows of harder maps open
## as it rises, and how many things are drawn and how many of each lean the same way. Worn things
## come out part-used.
static func roll(table_id: String, tier: int, dice: Dice, abundance := 1.0, place := "", quality := LootQuality.NONE) -> Array[Item]:
	var out: Array[Item] = []
	var table: Dictionary = LootTables.TABLES.get(table_id, {})
	if table.is_empty():
		return out
	var graded := quality >= 0.0
	var reach := tier + (floori(quality * TIERS_UP + 0.0001) if graded else 0)
	var pool := []
	var weights := []
	for e in LootTables.rows_in(table_id, place):
		var min_tier := int(e[4]) if e.size() > 4 else 1
		var max_tier := int(e[5]) if e.size() > 5 else 9
		if reach >= min_tier and tier <= max_tier:
			pool.append(e)
			weights.append(float(e[1]) * (_leaning(e, quality) if graded else 1.0))
	var most := _between(int(table.rolls[0]), int(table.rolls[1]), quality, dice) if graded else dice.range_i(int(table.rolls[0]), int(table.rolls[1]))
	var draws := int(round(most * abundance))
	for i in draws:
		var e: Array = dice.pick_weighted(pool, weights)
		if e == null or str(e[0]) == "":
			continue
		var lo := int(e[2]) if e.size() > 2 else 1
		var hi := int(e[3]) if e.size() > 3 else lo
		var it := Item.found(str(e[0]), _between(lo, hi, quality, dice) if graded else dice.range_i(lo, hi))
		if it.def().get("cond", false):
			it.condition = dice.range_f(0.4, 1.0)
		if it.def().has("pool") and int(it.def().pool) > 1:
			it.uses = dice.range_i(1, int(it.def().pool))
		out.append(it)
	return out


## How much likelier a row is at a quality: a better roll (worth GOOD_VALUE or more) up to LEAN
## times at the best and as many times less at the worst; a worse one (nothing, or worth under
## POOR_VALUE) the other way; the rest as they are.
static func _leaning(row: Array, quality: float) -> float:
	var worth := 0.0 if str(row[0]) == "" else float(ItemDb.def(str(row[0])).get("value", 0.0)) * (float(row[2]) if row.size() > 2 else 1.0)
	var up := pow(LEAN, quality * 2.0 - 1.0)
	if worth >= GOOD_VALUE:
		return up
	return 1.0 / up if worth < POOR_VALUE else 1.0


## A whole number from lo to hi, from the upper half of the range at the best quality and the lower
## half at the worst.
static func _between(lo: int, hi: int, quality: float, dice: Dice) -> int:
	var span := float(hi - lo) * 0.5
	return dice.range_i(lo + roundi(span * quality), hi - roundi(span * (1.0 - quality)))


## Fills a grid with a roll. Coins and anything that doesn't fit are merged or dropped; returns
## what didn't fit, so callers can spill it onto the ground.
static func fill(grid: ItemGrid, items: Array[Item]) -> Array[Item]:
	var spill: Array[Item] = []
	for it in items:
		if not grid.add(it):
			spill.append(it)
	return spill
