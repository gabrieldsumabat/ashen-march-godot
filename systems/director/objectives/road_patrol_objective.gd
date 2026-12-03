class_name RoadPatrolObjective
extends Objective
## Walks one road of the village up and back (Warband.road), stopping a while at each end. Called to a
## horn, it hurries there, searches round it a while (search_left), then takes up its road again.

const KIND := "road_patrol"
const END_WAIT := Vector2(6.0, 14.0)   # seconds it stops at either end of its road
const SEARCH_RADIUS := 12.0


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	if band.search_left > 0.0:
		band.search_left -= RaidDirector.STEP
		if not band.has_dest or band.arrived():
			var offset := Vector2(dir.dice.range_f(-1, 1), dir.dice.range_f(-1, 1)).normalized() * dir.dice.range_f(3.0, SEARCH_RADIUS)
			band.send(dir.clamp_to_map(band.hunt_point + offset), Warband.WALK)
		return
	if band.road.size() < 2:
		band.set_objective(PatrolObjective.KIND)
		return
	if band.wait > 0.0:
		band.wait -= RaidDirector.STEP
		return
	if band.has_dest and not band.arrived():
		return
	if band.has_dest:
		band.has_dest = false
		var next := band.road_at + band.road_step
		if next < 0 or next >= band.road.size():
			band.road_step = -band.road_step
			band.wait = dir.dice.range_f(END_WAIT.x, END_WAIT.y)
			return
		band.road_at = next
	band.send(band.road[band.road_at], Warband.WALK)
