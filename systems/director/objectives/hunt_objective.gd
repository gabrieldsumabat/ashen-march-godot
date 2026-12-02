class_name HuntObjective
extends Objective
## Hurries to where something happened (one of theirs killed) and then searches around it.

const KIND := "hunt"
const SEARCH_TIME := 45.0


func _init() -> void:
	kind = KIND


func step(band: Warband, _dir: RaidDirector) -> void:
	if not band.has_dest:
		band.send(band.hunt_point, Warband.HURRY)
		return
	if band.arrived():
		band.search_left = SEARCH_TIME
		band.set_objective(PatrolObjective.KIND)
