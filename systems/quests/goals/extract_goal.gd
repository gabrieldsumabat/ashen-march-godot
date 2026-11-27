class_name ExtractGoal
extends QuestGoal
## Get out alive, so many times, optionally from one map.


func kind() -> String:
	return "extract"


func icon() -> String:
	return "door"


func counted() -> bool:
	return true


func text(o: Dictionary) -> String:
	var n := need(o)
	return "Get out alive%s" % where(o) + (" ×%d" % n if n > 1 else "")


func matches(o: Dictionary, event: Dictionary) -> bool:
	return not o.has("map") or o.map == event.map
