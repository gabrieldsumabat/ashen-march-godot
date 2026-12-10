class_name RescueGoal
extends QuestGoal
## Free a trader held captive, and get out with them.


func _init() -> void:
	super("rescue", "chain", true)


func text(o: Dictionary) -> String:
	return "Free %s and get out" % MapDb.captive_name(str(o.captive))


func matches(o: Dictionary, event: Dictionary) -> bool:
	return o.captive == event.captive
