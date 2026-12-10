class_name WoundCare
extends RefCounted
## What a raid's wounds do in the cellar: kept, mended by the nights, or tended for silver.

const HEAL_PER_NIGHT := 0.35        # of each part's health, on a full belly
const HEAL_HUNGRY := 0.4            # how much of that heals on an empty one
const HEALED_AT := 0.995            # a part this whole counts as mended
const TENDING_PER_POINT := {"maud": 0.6, "anselm": 0.4}   # silver for each point of health mended at camp, by who tends you


## What the raid left you with. Falling costs you your kit, not your health: you wake in the cellar
## whole. Get out alive and you bring your wounds home, to mend by the nights or pay Brother Anselm.
static func take(c: Campaign, fractions: Dictionary, fell: bool) -> void:
	c.wounds = {}
	if fell:
		return
	for p in Body.PARTS:
		var f := clampf(float(fractions.get(p, 1.0)), 0.0, 1.0)
		if f < HEALED_AT:
			c.wounds[p] = f


## Health still to mend, in points across all seven parts.
static func hurt_points(c: Campaign) -> int:
	var n := 0.0
	for p in c.wounds:
		n += (1.0 - float(c.wounds[p])) * float(Body.BASE[p])
	return roundi(n)


## Who tends your wounds in the cellar: Brother Anselm once he is home, and until then Maud, who
## binds what she can and charges more for the linen.
static func tender(c: Campaign) -> String:
	return "anselm" if c.trade.is_unlocked("anselm", c) else "maud"


static func tending_cost(c: Campaign) -> int:
	return ceili(hurt_points(c) * float(TENDING_PER_POINT[tender(c)]))


## Whoever tends you (tender) mends everything, for silver.
static func tend_all(c: Campaign) -> bool:
	var cost := tending_cost(c)
	if cost <= 0 or c.can_afford({"silver": cost}) != "":
		return false
	c.pay({"silver": cost})
	c.wounds = {}
	return true


static func heal_overnight(c: Campaign, fed: bool, lines: Array[String]) -> void:
	if c.wounds.is_empty():
		return
	var rate := HEAL_PER_NIGHT * (1.0 if fed else HEAL_HUNGRY)
	for p in c.wounds.keys():
		c.wounds[p] = float(c.wounds[p]) + rate
		if c.wounds[p] >= HEALED_AT:
			c.wounds.erase(p)
	lines.append("Your wounds have closed." if c.wounds.is_empty() else "You are still hurt. Brother Anselm, a poultice, or another night would help.")
