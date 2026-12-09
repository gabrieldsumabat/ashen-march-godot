class_name FightAftermath
extends DirectorAide
## What a party does once it has won a fight. Every fight is fought out on the map, in 3D (Brawls):
## nothing is settled on paper, wherever the players are.

const FIELD_PADDING := 10.0           # metres added to half the spread when the winner strips the field


## A fight is over and this party won it: before anything else it strips the dead of both sides
## where they fell (StripObjective), then leaves the map with what it carries, or goes back to the
## post it holds. at: where the dead lie; since: when the fight began; spread: how far apart the two
## sides fought (the field it strips).
func after_fight(winner: Warband, at: Vector2, since: float, spread := 0.0, foe_faction := "") -> void:
	if winner == null or winner.is_gone() or winner.breaking or winner.objective_kind() == LeaveObjective.KIND:
		return   # one on its way out keeps going
	if winner.faction == FactionDb.HOST:
		winner.has_dest = false   # the Duke's men loot nothing: they hold their ground and go on with their errand (RaidHost)
		return
	winner.strip_at = at
	winner.strip_since = since
	winner.strip_field = maxf(StripObjective.FIELD, spread * 0.5 + FIELD_PADDING)
	if winner.objective_kind() != StripObjective.KIND:   # a second fight won while it strips keeps where it goes after
		winner.after_strip = winner.objective_kind() if _holds_post(winner) or winner.in_hall else ""
	winner.has_dest = false
	winner.set_objective(StripObjective.KIND)


## Whether a party goes back to what it was at once it has stripped the dead: one that holds a post,
## and one that has come against a place or is after the casket (RaidWar), whose errand is not done.
func _holds_post(b: Warband) -> bool:
	return b.objective_kind() in [GuardObjective.KIND, HoldGateObjective.KIND, AssaultObjective.KIND, ShadowObjective.KIND]
