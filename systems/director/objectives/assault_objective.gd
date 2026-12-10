class_name AssaultObjective
extends Objective
## A party comes against a place (RaidWar.aim: the base of the side that has the casket, or the
## Duke's castle): it gathers at a rally point in sight of it, then goes in and falls on whoever
## stands in its way there, and the fight is fought out on the map (Brawls). A place with nobody
## left in it is RaidWar's to settle (empty).

const KIND := "assault"
const RALLY_FROM := 30.0       # metres from the place they gather
const RALLY_WAIT := 8.0        # seconds they take to form up
const CLOSE := 10.0            # this near the holders, it comes to blows
const TOLD_WITHIN := 60.0      # a player this near hears that they are forming up

var work := 0.0                # seconds it has been forming up at its rally point (0: not yet set out for it)


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	var church := dir.war.aim(band)
	if church == Vector2.INF:
		band.set_objective(LeaveObjective.KIND)
		return
	if work == 0.0:
		var from := band.pos - church
		band.post = dir.clamp_to_map(church + (from.normalized() if from.length() > 0.1 else Vector2.DOWN) * RALLY_FROM)
		band.send(band.post, Warband.WALK)
		work = 0.001
		return
	if band.has_dest and not band.arrived():
		return
	if work < RALLY_WAIT:
		work += RaidDirector.STEP
		if work >= RALLY_WAIT:
			if dir.near_player(band.pos, TOLD_WITHIN):
				dir.say("%s are forming up in sight of %s." % [band.called(), dir.war.aim_name(band)], "threat", band.faction)
			band.send(church, Warband.HURRY)
		return
	var holder := dir.war.defender(band)
	if holder == null:
		if band.arrived():
			dir.war.empty(band)
		return
	if not band.has_dest or band.dest.distance_to(holder.pos) > CLOSE * 0.5:
		band.send(holder.pos, Warband.HURRY)
