class_name GuardObjective
extends Objective
## Holds its post and goes back to it after a fight.

const KIND := "guard"


func _init() -> void:
	kind = KIND


func step(band: Warband, _dir: RaidDirector) -> void:
	if band.pos.distance_to(band.post) > Warband.ARRIVE:
		band.send(band.post, Warband.WALK)
	else:
		band.has_dest = false
