class_name DailyContracts
extends RefCounted
## Each morning: a hunt (kill some of a faction that is strong on a map; the built maps take it in
## turns by the day) and an errand (bring in found goods someone at camp is short of). They expire
## at the next dawn. They pay in what the cellar is built from (GOODS), the errand some silver
## besides.

const ERRANDS := [["cloth", 4, "maud"], ["timber", 4, "maud"], ["salt_pork", 2, "maud"], ["nails", 5, "osric"],
	["iron_ingot", 2, "osric"], ["leather", 2, "osric"], ["herbs", 3, "anselm"], ["bandage", 3, "anselm"],
	["tally", 4, "ysolde"], ["dispatch", 2, "ysolde"], ["silver_ring", 1, "brand"]]
## What a contract pays in: a building good and how many of it a three-man hunt earns.
const GOODS := [["timber", 4], ["nails", 4], ["iron_ingot", 1], ["rope", 2], ["cloth", 4], ["herbs", 3], ["charcoal", 4], ["leather", 2]]


static func roll(camp: Campaign, dice: Dice) -> Array:
	var out := []
	var map_id: String = MapDb.built()[0]
	var faction := camp.world.strongest_on(map_id, [FactionDb.HOST, FactionDb.BANDITS])   # never the holy war's two sides: whom you kill of them is its own business (HolyWar)
	if faction != "":
		var n := dice.range_i(2, 4)
		out.append({"id": "d%d_hunt" % camp.day, "by": "maud", "daily": true, "name": "Thin Them Out",
			"text": "Today, in %s. %d of the %s." % [MapDb.get_map(map_id).name, n, FactionDb.faction_name(faction)],
			"objectives": [{"kind": "kill", "faction": faction, "map": map_id, "n": n}],
			"reward": {"items": [_goods(dice, n / 3.0)]}})
	var options := []
	for e in ERRANDS:
		if camp.trade.is_unlocked(e[2], camp):
			options.append(e)
	var errand: Array = dice.pick(options)
	if errand:
		var pay := int(round(float(ItemDb.def(errand[0]).value) * errand[1] * 1.2 + 15))
		out.append({"id": "d%d_errand" % camp.day, "by": errand[2], "daily": true,
			"name": "Wanted: %s" % ItemDb.display_name(errand[0]),
			"text": "%s is short. Bring %d out of the ruins today: found, not bought." % [TraderDb.get_trader(errand[2]).name, errand[1]],
			"objectives": [{"kind": "hand", "item": errand[0], "n": errand[1], "found": true}],
			"reward": {"coin": pay, "items": [_goods(dice, 0.7)]}})
	return out


static func _goods(dice: Dice, share: float) -> Array:
	var g: Array = dice.pick(GOODS)
	return [g[0], maxi(1, roundi(int(g[1]) * share))]


## A contract's id: "d<day>_hunt" or "d<day>_errand".
static func is_id(id: String) -> bool:
	return id.begins_with("d") and id.substr(1).get_slice("_", 0).is_valid_int() and id.get_slice("_", 1) in ["hunt", "errand"]


## Contracts are saved whole, so a loaded one must have exactly the shape roll() makes.
static func is_valid(q: Variant) -> bool:
	if not QuestDb.is_rolled(q) or not is_id(str(q.get("id", ""))):
		return false
	var o: Dictionary = q.objectives[0]
	if o.get("kind") == "kill":
		return FactionDb.FACTIONS.has(str(o.get("faction", ""))) and MapDb.MAPS.has(str(o.get("map", ""))) and SaveRead.whole_at(o, "n") > 0
	if o.get("kind") == "hand":
		return ItemDb.has(str(o.get("item", ""))) and SaveRead.whole_at(o, "n") > 0
	return false
