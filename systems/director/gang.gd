class_name Gang
extends RefCounted
## One bandit gang in the hills: its name and style (GangStyles), its boss and lieutenants, its
## renown, and whom it holds a grudge against. Renown grows each time one of its parties gets off
## the map (more men, better men, a tougher boss) and when it swallows another gang.

const MOST_RENOWN := 30
const BOSS_UNIT := "raider"

var id := 0
var name := ""
var style := "rabble"
var boss := ""
var lieutenants: Array[String] = []
var renown := 0
var grudges: Array[String] = []     # "player" or another gang's who() ("gang:<id>")
var holds_hall := false


func who() -> String:
	return "gang:%d" % id


## Its name in the middle of a sentence ("the Gallows Lot"), or its boss's ("Black Tom's men").
func called() -> String:
	return name


## How hard its boss is to kill: a gang that has grown has a bigger man at its head.
func boss_hp_mult() -> float:
	return minf(2.6, 1.6 + 0.03 * renown)


## How strong it is, to weigh off-map fights and who swallows whom.
func strength() -> float:
	return 3.0 + renown / 3.0


## No boss and nobody to take his place: what is left of it scatters or is swallowed.
func is_broken() -> bool:
	return boss == "" and lieutenants.is_empty()


func has_grudge(against: String) -> bool:
	return against in grudges


func wants() -> Array:
	return GangStyles.style(style).wants


## The men of one of its parties: two or three, more as it grows, and more of its elite.
func party_units(dice: Dice) -> Array[String]:
	var s := GangStyles.style(style)
	var units: Array[String] = []
	var n := mini(5, dice.range_i(2, 3) + int(renown / 6))
	var elite_chance := minf(0.6, 0.1 + 0.02 * renown)
	var roster: Array = s.roster
	for i in n:
		if i == 0 and dice.chance(elite_chance):
			units.append(str(s.elite))
		else:
			units.append(str(dice.pick_weighted(roster.map(func(r: Array) -> String: return r[0]), roster.map(func(r: Array) -> float: return float(r[1])))))
	return units


## Its scouts: the first it sends out in a raid, two or three of its common men and no named leader.
func scout_units(dice: Dice) -> Array[String]:
	var roster: Array = GangStyles.style(style).roster
	var units: Array[String] = []
	for i in dice.range_i(2, 3):
		units.append(str(dice.pick_weighted(roster.map(func(r: Array) -> String: return r[0]), roster.map(func(r: Array) -> float: return float(r[1])))))
	return units

func to_dict() -> Dictionary:
	return {"id": id, "name": name, "style": style, "boss": boss, "lieutenants": lieutenants.duplicate(),
		"renown": renown, "grudges": grudges.duplicate(), "holds_hall": holds_hall}


static func from_dict(d: Dictionary) -> Gang:
	var g := Gang.new()
	g.id = int(d.get("id", 0))
	g.name = str(d.get("name", "a gang"))
	g.style = str(d.get("style", "rabble")) if GangStyles.STYLES.has(str(d.get("style", ""))) else "rabble"
	g.boss = str(d.get("boss", ""))
	for l in d.get("lieutenants", []):
		g.lieutenants.append(str(l))
	g.renown = clampi(int(d.get("renown", 0)), 0, MOST_RENOWN)
	for gr in d.get("grudges", []):
		g.grudges.append(str(gr))
	g.holds_hall = bool(d.get("holds_hall", false))
	return g
