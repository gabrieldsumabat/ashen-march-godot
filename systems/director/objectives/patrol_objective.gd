class_name PatrolObjective
extends Objective
## Walks from anchor to anchor with a pause at each. After a hunt it searches around the spot
## it was sent to instead (search_left counts down).

const KIND := "patrol"
const SEARCH_RADIUS := 14.0


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	if band.search_left > 0.0:
		band.search_left -= RaidDirector.STEP
	if band.has_dest and not band.arrived():
		return
	if band.has_dest:
		band.has_dest = false
		band.wait = dir.dice.range_f(6.0, 18.0)
	if band.wait > 0.0:
		band.wait -= RaidDirector.STEP
		return
	if band.search_left > 0.0:
		var offset := Vector2(dir.dice.range_f(-1, 1), dir.dice.range_f(-1, 1)).normalized() * dir.dice.range_f(4.0, SEARCH_RADIUS)
		band.send(dir.clamp_to_map(band.hunt_point + offset), Warband.WALK)
		return
	band.send(dir.dice.pick(dir.patrol_points_for(band)), Warband.WALK)
