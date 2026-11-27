class_name TalentGoal
extends QuestGoal
## Spend talent points (Progress): "n" of them, all told.


func kind() -> String:
	return "talent"


func icon() -> String:
	return "star"


func have(_o: Dictionary, camp: Campaign, _tally: int) -> int:
	return camp.progress.spent()


func text(o: Dictionary) -> String:
	return "Learn a talent" if need(o) == 1 else "Learn %d talents" % need(o)
