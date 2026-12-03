class_name AvengeObjective
extends Objective
## Goes after whoever beat one of its side's parties: to the last place they were known to be
## (hunt_point), where it searches slowly round about for a while (search_left), and then leaves.

const KIND := "avenge"
const SEARCH_TIME := 70.0
const SEARCH_RADIUS := 18.0


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	if band.search_left <= 0.0 and band.pos.distance_to(band.hunt_point) > Warband.ARRIVE:
		if not band.has_dest or band.dest != band.hunt_point:
			band.send(band.hunt_point, Warband.HURRY)
		return
	if band.search_left <= 0.0:
		band.search_left = SEARCH_TIME
	band.search_left -= RaidDirector.STEP
	if band.search_left <= 0.0:
		band.set_objective(LeaveObjective.KIND)
		return
	if not band.has_dest or band.arrived():
		var offset := Vector2(dir.dice.range_f(-1, 1), dir.dice.range_f(-1, 1)).normalized() * dir.dice.range_f(4.0, SEARCH_RADIUS)
		band.send(dir.clamp_to_map(band.hunt_point + offset), Warband.WALK)
