class_name RoadPatrolObjective
extends Objective
## Follows the roads (Warband.road): along the one it is on to its end, then on along a road that
## meets it there (RaidHost.take_the_next_road); where none does it stops a while and turns back.
## Called to a horn or to looters, it hurries there, searches round a while (search_left), then
## takes up its road again.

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
			if not dir.host.take_the_next_road(band):
				band.road_step = -band.road_step
				band.wait = dir.dice.range_f(END_WAIT.x, END_WAIT.y)
				return
		else:
			band.road_at = next
	band.send(band.road[band.road_at], Warband.WALK)
