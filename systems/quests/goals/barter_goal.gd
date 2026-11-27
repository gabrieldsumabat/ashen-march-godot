class_name BarterGoal
extends QuestGoal
## Make barters at the Market while the quest is active (counted at camp, QuestLog.count_at_camp).


func kind() -> String:
	return "barter"


func icon() -> String:
	return "coin"


func counted() -> bool:
	return true


func text(o: Dictionary) -> String:
	return "Make a barter at the Market" if need(o) == 1 else "Make %d barters at the Market" % need(o)


func matches(_o: Dictionary, _event: Dictionary) -> bool:
	return true
