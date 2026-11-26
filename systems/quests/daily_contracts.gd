class_name DailyContracts
extends RefCounted
## Each morning: a hunt (kill some of a faction that is strong on a map) and an errand (bring in
## found goods someone at camp is short of). They expire at the next dawn.

const ERRANDS := [["cloth", 4, "maud"], ["timber", 4, "maud"], ["salt_pork", 2, "maud"], ["nails", 5, "osric"],
	["iron_ingot", 2, "osric"], ["leather", 2, "osric"], ["herbs", 3, "anselm"], ["bandage", 3, "anselm"],
	["tally", 4, "ysolde"], ["dispatch", 2, "ysolde"], ["silver_ring", 1, "brand"]]


static func roll(camp: Campaign, dice: Dice) -> Array:
	var out := []
	var map_id := "dunmere"
	var faction := camp.world.strongest_on(map_id, ["host", "bandits", "order"])
	if faction != "":
		var n := dice.range_i(2, 4)
		out.append({"id": "d%d_hunt" % camp.day, "by": "maud", "daily": true, "name": "Thin Them Out",
			"text": "Today, in %s. %d of the %s." % [MapDb.get_map(map_id).name, n, FactionDb.faction_name(faction)],
			"objectives": [{"kind": "kill", "faction": faction, "map": map_id, "n": n}],
			"reward": {"coin": 40 + 20 * n, "rep": 0.03}})
	var options := []
	for e in ERRANDS:
		if camp.trade.is_unlocked(e[2], camp):
			options.append(e)
	var errand: Array = dice.pick(options)
	if errand:
		var pay := int(round(float(ItemDb.def(errand[0]).value) * errand[1] * 2.5 + 30))
		out.append({"id": "d%d_errand" % camp.day, "by": errand[2], "daily": true,
			"name": "Wanted: %s" % ItemDb.display_name(errand[0]),
			"text": "%s is short. Bring %d out of the ruins today: found, not bought." % [TraderDb.get_trader(errand[2]).name, errand[1]],
			"objectives": [{"kind": "hand", "item": errand[0], "n": errand[1], "found": true}],
			"reward": {"coin": pay, "rep": 0.03}})
	return out


## Contracts are saved whole, so a loaded one must have exactly the shape roll() makes.
static func is_valid(q: Variant) -> bool:
	if not q is Dictionary or not str(q.get("id", "")).begins_with("d") or not TraderDb.TRADERS.has(str(q.get("by", ""))):
		return false
	if not q.get("objectives") is Array or (q.objectives as Array).size() != 1 or not q.get("reward") is Dictionary:
		return false
	var o: Variant = q.objectives[0]
	if not o is Dictionary:
		return false
	if o.get("kind") == "kill":
		return FactionDb.FACTIONS.has(str(o.get("faction", ""))) and int(o.get("n", 0)) > 0
	if o.get("kind") == "hand":
		return ItemDb.has(str(o.get("item", ""))) and int(o.get("n", 0)) > 0
	return false
