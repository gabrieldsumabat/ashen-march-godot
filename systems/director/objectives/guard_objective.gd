class_name GuardObjective
extends Objective
## Holds its post and goes back to it after a fight.


func _init() -> void:
	kind = "guard"


func step(band: Warband, _dir: RaidDirector) -> void:
	if band.pos.distance_to(band.post) > Warband.ARRIVE:
		band.send(band.post, Warband.WALK)
	else:
		band.has_dest = false
