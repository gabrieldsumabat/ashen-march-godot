class_name BossGoal
extends QuestGoal
## Kill a boss (FactionDb.BOSSES), or whoever leads a gang (a bounty: the gang's id).


func kind() -> String:
	return "kill_boss"


func icon() -> String:
	return "crown"


func counted() -> bool:
	return true


func text(o: Dictionary) -> String:
	return "Kill %s" % str(o.get("label", FactionDb.boss_name(o.boss)))


func matches(o: Dictionary, event: Dictionary) -> bool:
	return o.boss == event.boss or o.boss == str(event.get("gang", ""))
