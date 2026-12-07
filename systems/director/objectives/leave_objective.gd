class_name LeaveObjective
extends Objective
## Makes for home (its hold, the castle) or, with none on the map, the nearest road off it, and is
## gone from the map there, taking whatever it carries. A party that cannot find its way (stuck at
## one thing after another, LOST_AFTER times running) gets there unseen once no player is near to
## watch: there is only the one way home, and a party standing lost for the rest of the raid would
## never be followed by another.

const KIND := "leave"
const SEEN_LEAVING := 60.0   # metres from a player within which they see it go
const LOST_AFTER := 4        # goals given up one after another before it slips home unseen


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	if band.gave_up >= LOST_AFTER and not dir.near_player(band.pos, SEEN_LEAVING):
		dir.record.note(dir.raid.elapsed, "left", "%s cannot find their way and slip home unseen" % RaidLog.name_of(band), band.id, band.pos)
		band.left = true
		dir.note_left(band)
		return
	if not band.has_dest:
		band.send(dir.way_home(band), Warband.HURRY if band.breaking else Warband.WALK)
		return
	if band.arrived():
		band.left = true
		dir.note_left(band)
		if dir.near_player(band.pos, SEEN_LEAVING):
			var gone := "are back in %s" % band.home_name if band.home_name != "" else "are away down the road"
			dir.say("%s %s%s." % [band.called(), gone, " with what they took" if band.haul > 0 else ""], "info", band.faction)
