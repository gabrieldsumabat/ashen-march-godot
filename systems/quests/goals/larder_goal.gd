class_name LarderGoal
extends QuestGoal
## So many portions of food in the larder.


func kind() -> String:
	return "larder"


func icon() -> String:
	return "bowl"


func have(_o: Dictionary, camp: Campaign, _tally: int) -> int:
	return int(camp.larder)


func text(o: Dictionary) -> String:
	return "%d portions in the larder" % need(o)
