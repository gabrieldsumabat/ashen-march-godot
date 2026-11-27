class_name WorkGoal
extends QuestGoal
## Build a work in the cellar up to a level (CampWorks): "work", n.


func kind() -> String:
	return "work"


func icon() -> String:
	return "hand"


func have(o: Dictionary, camp: Campaign, _tally: int) -> int:
	return camp.works.level(str(o.work))


func text(o: Dictionary) -> String:
	return CampWorks.build_to(str(o.work), need(o))
