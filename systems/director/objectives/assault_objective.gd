class_name AssaultObjective
extends Objective
## The other side comes against the church: it gathers at a rally point in sight of it, then goes in
## and falls on whoever holds it. Near you the fight is fought out in front of you (Brawls); far off,
## it is settled on paper (RaidDirector.resolve_fight). Either way, once one side is beaten both pull
## back (RaidDirector.after_fight). An empty church is simply looked over, and they go.

const KIND := "assault"
const RALLY_FROM := 30.0       # metres from the church they gather
const RALLY_WAIT := 8.0        # seconds they take to form up
const CLOSE := 10.0            # this near the holders, it comes to blows


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	var church := dir.church.pos()
	if band.work == 0.0:
		var from := band.pos - church
		band.post = dir.clamp_to_map(church + (from.normalized() if from.length() > 0.1 else Vector2.DOWN) * RALLY_FROM)
		band.send(band.post, Warband.WALK)
		band.work = 0.001
		return
	if band.has_dest and not band.arrived():
		return
	if band.work < RALLY_WAIT:
		band.work += RaidDirector.STEP
		if band.work >= RALLY_WAIT:
			if dir.near_player(band.pos, 60.0):
				dir.say("%s are forming up in sight of the church." % band.called(), "threat", band.faction)
			band.send(church, Warband.HURRY)
		return
	var holder := dir.church.defender(band)
	if holder == null:
		if band.arrived():
			dir.church.empty(band)
		return
	if band.pos.distance_to(holder.pos) <= CLOSE and not dir.near_player(band.pos, RaidDirector.FAR_FROM_PLAYERS):
		dir.resolve_fight(band, holder)
