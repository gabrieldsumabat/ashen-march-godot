class_name RescueGoal
extends QuestGoal
## Free a named captive, or so many of anyone, and get out with them.


func kind() -> String:
	return "rescue"


func icon() -> String:
	return "chain"


func counted() -> bool:
	return true


func text(o: Dictionary) -> String:
	if str(o.get("captive", "")) != "":
		return "Free %s and get out" % MapDb.captive_name(str(o.captive))
	return "Free %d captives and get out" % need(o)


func matches(o: Dictionary, event: Dictionary) -> bool:
	return str(o.get("captive", "")) == "" or o.captive == event.captive
