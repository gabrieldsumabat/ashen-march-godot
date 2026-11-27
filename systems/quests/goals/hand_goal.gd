class_name HandGoal
extends QuestGoal
## Hand over so many of an item from the stash; "found": only what you found in a raid counts.


func kind() -> String:
	return "hand"


func icon() -> String:
	return "hand"


func have(o: Dictionary, camp: Campaign, _tally: int) -> int:
	return camp.stash.count(o.item, o.get("found", false))


func text(o: Dictionary) -> String:
	return "Hand over %d · %s%s" % [need(o), ItemDb.display_name(o.item), " (found)" if o.get("found", false) else ""]


func wants(o: Dictionary) -> String:
	return str(o.item)


func pay(o: Dictionary, camp: Campaign) -> void:
	camp.stash.take(o.item, need(o), o.get("found", false))
