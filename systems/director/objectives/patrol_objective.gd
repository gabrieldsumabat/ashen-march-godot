class_name PatrolObjective
extends Objective
## Walks from anchor to anchor with a pause at each. After a hunt it searches around the spot
## it was sent to instead (search_left counts down).

const KIND := "patrol"
const PAUSE := Vector2(6.0, 18.0)   # seconds it stops at each anchor, least and most
const SEARCH_FROM := 4.0            # metres from where it was sent: the nearest it searches (SEARCH_RADIUS the farthest)
const SEARCH_RADIUS := 14.0


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	if band.search_left > 0.0:
		band.search_left -= RaidDirector.STEP
	if _paused(band, dir, PAUSE):
		return
	if band.search_left > 0.0:
		_search_round(band, dir, SEARCH_FROM, SEARCH_RADIUS)
		return
	band.send(dir.dice.pick(dir.patrol_points_for(band)), Warband.WALK)
