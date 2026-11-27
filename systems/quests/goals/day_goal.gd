class_name DayGoal
extends QuestGoal
## Live to see a given day.


func kind() -> String:
	return "day"


func icon() -> String:
	return "sun"


func have(_o: Dictionary, camp: Campaign, _tally: int) -> int:
	return camp.day


func text(o: Dictionary) -> String:
	return "See day %d" % need(o)
