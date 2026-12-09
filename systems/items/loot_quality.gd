class_name LootQuality
extends RefCounted
## How good the pickings of a place are, by how near it stands to the Duke's castle (the user,
## 2026-12-06: "loot closer to the castle should be better and loot further from the castle should
## be worse"). One number from each container's distance to the castle gate: 1 within RICH_WITHIN,
## falling off evenly to 0 at POOR_FROM and beyond. A container's own table stays; the number
## shifts it toward its better or its worse rolls (LootRoller). The bandits' holds and the Sultan's
## camp are left out: what they hold is their own, wherever they stand.

const RICH_WITHIN := 80.0
const POOR_FROM := 200.0
const NONE := -1.0             # no quality: the table as it is (a hold's stores, the dead, a map with no castle)
const BANDS := [[80.0, "rich"], [120.0, "good"], [160.0, "fair"]]   # under so many metres from the gate; beyond the last, "poor"
const HOLD := "hold"           # a kind of place (LootTables.PLACES) the rule leaves out
const LEFT_OUT := [HOLD, "warcamp"]


## The quality of what lies this far from the castle gate, 0 (poor) to 1 (rich).
static func at(metres: float) -> float:
	return clampf(1.0 - (metres - RICH_WITHIN) / (POOR_FROM - RICH_WITHIN), 0.0, 1.0)


## The band a place this far from the gate is in: "rich", "good", "fair" or "poor".
static func band(metres: float) -> String:
	for b: Array in BANDS:
		if metres < float(b[0]):
			return str(b[1])
	return "poor"


## The quality of a container in a kind of place at a spot on a map (MapDb.get_map's dictionary):
## NONE in a bandits' hold, and on a map with no castle.
static func of(map: Dictionary, place: String, pos: Vector2) -> float:
	var castle: Dictionary = map.get("castle", {})
	if place in LEFT_OUT or not castle.has("gate_pos"):
		return NONE
	return at(pos.distance_to(castle.gate_pos))
