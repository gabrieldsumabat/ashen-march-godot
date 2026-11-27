class_name FeedObjective
extends Objective
## Wolves at the dead: goes to the fresh body it smelt (RaidDirector.feeding) and feeds on it a
## while, busy but guarding the kill (wary: it fights if you come close), then prowls again.

const FEED_TIME := 60.0


func _init() -> void:
	kind = "feed"


func step(band: Warband, dir: RaidDirector) -> void:
	if band.work == 0.0 and not band.has_dest:
		band.send(band.hunt_point, Warband.WALK)
	if band.has_dest and not band.arrived():
		return
	band.has_dest = false
	band.work += RaidDirector.STEP
	if band.work >= FEED_TIME:
		dir.wolves.eaten[band.feeding] = true
		band.feeding = ""
		band.aggression = 2
		band.set_objective("prowl")
