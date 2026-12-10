class_name LarderGoal
extends QuestGoal
## So many portions of food in the larder.


func _init() -> void:
	super("larder", "bowl")


func have(_o: Dictionary, camp: Campaign, _tally: int) -> int:
	return int(camp.larder)


func text(o: Dictionary) -> String:
	return "%d portions in the larder" % need(o)
