class_name KillGoal
extends QuestGoal
## Kill so many of a faction, or of some kinds of men, optionally on one map.


func kind() -> String:
	return "kill"


func icon() -> String:
	return "skull"


func counted() -> bool:
	return true


func text(o: Dictionary) -> String:
	var who: String = FactionDb.faction_name(o.faction) if o.has("faction") else " or ".join(o.units.map(func(u: String) -> String: return FactionDb.unit_name(u)))
	return "Kill %d · %s%s" % [need(o), who, where(o)]


func matches(o: Dictionary, event: Dictionary) -> bool:
	if o.has("faction") and o.faction != event.faction:
		return false
	if o.has("units") and not event.unit in o.units:
		return false
	return not o.has("map") or o.map == event.map
