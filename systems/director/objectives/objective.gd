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
		HoldGateObjective.KIND:
			return HoldGateObjective.new()
		StripObjective.KIND:
			return StripObjective.new()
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
