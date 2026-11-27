class_name MedicineGoal
extends QuestGoal
## Medicine put by in the chest for the road (Campaign.medicine): "n".


func kind() -> String:
	return "medicine"


func icon() -> String:
	return "flask"


func have(_o: Dictionary, camp: Campaign, _tally: int) -> int:
	return int(camp.medicine)


func text(o: Dictionary) -> String:
	return "Put %d medicine in the chest" % need(o)
