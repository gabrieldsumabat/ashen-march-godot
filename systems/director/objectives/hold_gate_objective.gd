class_name HoldGateObjective
extends Objective
## Holds a way out: picks a gate nobody else holds (RaidDirector.free_gate), stands just inside it,
## and goes back to it after a fight. While it stands there the way out is told as held
## (RaidState.held_exits).

const KIND := "gate"


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	if band.gate == "":
		band.gate = dir.free_gate(band)
		if band.gate == "":
			band.set_objective(PatrolObjective.KIND)
			return
		band.post = dir.gate_post(band.gate)
	if band.pos.distance_to(band.post) > Warband.ARRIVE:
		band.send(band.post, Warband.WALK)
	else:
		band.has_dest = false
