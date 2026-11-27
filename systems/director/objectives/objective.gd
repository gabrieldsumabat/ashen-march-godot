class_name Objective
extends RefCounted
## What a warband does while it isn't fighting. The director calls step() once a second.
## Each kind is its own small class, so a new behaviour is a new file, not a new branch here.

var kind := ""


static func make(objective_kind: String) -> Objective:
	match objective_kind:
		"patrol":
			return PatrolObjective.new()
		"guard":
			return GuardObjective.new()
		"loot":
			return LootObjective.new()
		"hunt":
			return HuntObjective.new()
		"leave":
			return LeaveObjective.new()
		"prowl":
			return ProwlObjective.new()
		"feud":
			return FeudObjective.new()
		"gate":
			return HoldGateObjective.new()
		"feed":
			return FeedObjective.new()
		"strip":
			return StripObjective.new()
		"assault":
			return AssaultObjective.new()
		"track":
			return TrackObjective.new()
	push_error("unknown objective " + objective_kind)
	return PatrolObjective.new()


func step(_band: Warband, _dir: RaidDirector) -> void:
	pass
