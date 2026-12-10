class_name Objective
extends RefCounted
## What a warband does while it isn't fighting. The director calls step() once a second.
## Each kind is its own small class, so a new behaviour is a new file, not a new branch here.

var kind := ""


static func make(objective_kind: String) -> Objective:
	match objective_kind:
		PatrolObjective.KIND:
			return PatrolObjective.new()
		GuardObjective.KIND:
			return GuardObjective.new()
		LootObjective.KIND:
			return LootObjective.new()
		HuntObjective.KIND:
			return HuntObjective.new()
		LeaveObjective.KIND:
			return LeaveObjective.new()
		FeudObjective.KIND:
			return FeudObjective.new()
		AssaultObjective.KIND:
			return AssaultObjective.new()
		ProwlObjective.KIND:
			return ProwlObjective.new()
		RoadPatrolObjective.KIND:
			return RoadPatrolObjective.new()
		ShadowObjective.KIND:
			return ShadowObjective.new()
	push_error("unknown objective " + objective_kind)
	return PatrolObjective.new()


func step(_band: Warband, _dir: RaidDirector) -> void:
	pass


## On its way, or stopped a while (pause: seconds, least and most, drawn as it arrives) where it
## came to before its next errand. False once it may go on.
static func _paused(band: Warband, dir: RaidDirector, pause: Vector2) -> bool:
	if band.has_dest and not band.arrived():
		return true
	if band.has_dest:
		band.has_dest = false
		band.wait = dir.dice.range_f(pause.x, pause.y)
	if band.wait > 0.0:
		band.wait -= RaidDirector.STEP
		return true
	return false


## It searches round where it was sent (Warband.hunt_point): it walks to a point between `nearest`
## and `farthest` metres from it, any way.
static func _search_round(band: Warband, dir: RaidDirector, nearest: float, farthest: float) -> void:
	var offset := Vector2(dir.dice.range_f(-1, 1), dir.dice.range_f(-1, 1)).normalized() * dir.dice.range_f(nearest, farthest)
	band.send(dir.clamp_to_map(band.hunt_point + offset), Warband.WALK)
