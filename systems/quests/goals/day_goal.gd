class_name DayGoal
extends QuestGoal
## Live to see a given day.


func _init() -> void:
	super("day", "sun")


func have(_o: Dictionary, camp: Campaign, _tally: int) -> int:
	return camp.day


func text(o: Dictionary) -> String:
	return "See day %d" % need(o)
