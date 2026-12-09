class_name ShadowObjective
extends Objective
## Keeps after someone who is moving (the one who carries the casket, RaidWar): makes for where
## he was last known to be (Warband.hunt_point, which its sender keeps fresh) and stays by him.

const KIND := "shadow"
const NEAR := 6.0              # this near him it has come up with him


func _init() -> void:
	kind = KIND


func step(band: Warband, _dir: RaidDirector) -> void:
	if band.pos.distance_to(band.hunt_point) <= NEAR:
		band.has_dest = false
		return
	if not band.has_dest or band.dest.distance_to(band.hunt_point) > NEAR * 0.5:
		band.send(band.hunt_point, Warband.HURRY)
