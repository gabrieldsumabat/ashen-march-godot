class_name VisitGoal
extends QuestGoal
## Stand in a zone of a map. It counts whether or not you get out.


func kind() -> String:
	return "visit"


func icon() -> String:
	return "eye"


func counted() -> bool:
	return true


func text(o: Dictionary) -> String:
	return "Stand in %s" % MapDb.zone_name(o.map, o.zone)


func matches(o: Dictionary, event: Dictionary) -> bool:
	return o.map == event.map and o.zone == event.zone
