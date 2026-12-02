class_name ChurchWar
extends RefCounted
## The Order of the White Hart and the Sultan's men, at each church where both are: who is on top
## (power: + the Order, - the Sultan's men), and so who holds the church in the next raid. It swings
## and stays even: each day both sides send men from afar (power eases back toward even, REVERT),
## and they clash out of sight, the side on top a little likelier to win (LEAN). A clash in a raid
## moves it (SHIFT), and so does every man either side loses there (MAN).
## The Gilded Casket ends it or sharpens it: given to the Sultan's men, their errand is done and they
## leave the March over the following days; given back to the Order, the Sultan's men come on harder.

const REVERT := 0.15
const SHIFT := 0.25
const LEAN := 0.2
const MAN := 0.03
const FURY := 0.1              # the casket back with the Order: the Sultan's men win this much more often
const LEAVING := 0.12          # the casket with the Sultan's men: their strength a day as they go home

var power := {}                # map id -> -1..1
var casket_with := ""          # "", "order" or "mamluks": where Brother Anselm saw it go


## Who holds this map's church: "order", "mamluks", or "" (no contest there).
func holder(map_id: String) -> String:
	if not power.has(map_id):
		return ""
	return FactionDb.THE_ORDER if float(power[map_id]) >= 0.0 else FactionDb.MAMLUKS


## A contest begins (or goes on) at a map where both sides are.
func contest(map_id: String) -> void:
	if not power.has(map_id):
		power[map_id] = 0.1   # the Order is there first


func end(map_id: String) -> void:
	power.erase(map_id)


## Overnight: both send men from afar, and they clash out of sight. Returns news.
func advance_day(dice: Dice, place_name: Callable) -> Array[String]:
	var news: Array[String] = []
	for map_id in power.keys():
		var before := holder(map_id)
		var p := float(power[map_id]) * (1.0 - REVERT)
		var lean := LEAN * p - (FURY if casket_with == FactionDb.THE_ORDER else 0.0)
		p += SHIFT if dice.chance(clampf(0.5 + lean, 0.1, 0.9)) else -SHIFT
		power[map_id] = clampf(p, -1.0, 1.0)
		var after := holder(map_id)
		if after != before:
			news.append(changed_hands(after, str(place_name.call(map_id))))
	return news


## What a raid did there: its clash, and the men each side lost (RaidDirector.chronicle).
func apply(map_id: String, chronicle: Array) -> void:
	if not power.has(map_id):
		return
	var p := float(power[map_id])
	for e: Dictionary in chronicle:
		if e.kind == "clash":
			p += SHIFT if e.winner == FactionDb.THE_ORDER else -SHIFT
		elif e.kind == "death" and e.faction in FactionDb.CHURCH_SIDES:
			p += -MAN if e.faction == FactionDb.THE_ORDER else MAN
	power[map_id] = clampf(p, -1.0, 1.0)


static func changed_hands(now_holding: String, place: String) -> String:
	if now_holding == FactionDb.MAMLUKS:
		return "The Sultan's men have driven the White Hart out of %s. Its brothers fall back and gather again." % place
	return "The Order of the White Hart has taken back %s. The Sultan's men camp in sight of it." % place


func to_dict() -> Dictionary:
	return {"power": power.duplicate(), "casket_with": casket_with}


func load_from(d: Dictionary) -> void:
	power = {}
	var raw_power := SaveRead.dict_at(d, "power")
	for k in raw_power:
		if MapDb.MAPS.has(str(k)):
			power[str(k)] = clampf(SaveRead.number(raw_power[k]), -1.0, 1.0)
	var casket := str(d.get("casket_with", ""))
	casket_with = casket if casket in FactionDb.CHURCH_SIDES else ""
