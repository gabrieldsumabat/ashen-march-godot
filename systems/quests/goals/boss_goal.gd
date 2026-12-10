class_name BossGoal
extends QuestGoal
## Kill a boss (FactionDb.BOSSES), or whoever leads a gang (a bounty: the gang's id).


func _init() -> void:
	super("kill_boss", "crown", true)


func text(o: Dictionary) -> String:
	return "Kill %s" % str(o.get("label", FactionDb.boss_name(o.boss)))


func matches(o: Dictionary, event: Dictionary) -> bool:
	return o.boss == event.boss or o.boss == str(event.get("gang", ""))
