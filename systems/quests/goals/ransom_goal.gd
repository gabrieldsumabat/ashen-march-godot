class_name RansomGoal
extends QuestGoal
## Pay so much silver, taken when you claim the quest.


func _init() -> void:
	super("ransom", "coin")


func need(o: Dictionary) -> int:
	return int(o.coin)


func have(_o: Dictionary, camp: Campaign, _tally: int) -> int:
	return camp.coin


func text(o: Dictionary) -> String:
	return "Pay %d silver" % need(o)


func pay(o: Dictionary, camp: Campaign) -> void:
	camp.coin -= need(o)
