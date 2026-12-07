class_name LeaveObjective
extends Objective
## Makes for home (its hold, the castle) or, with none on the map, the nearest road off it, and is
## gone from the map there, taking whatever it carries.

const KIND := "leave"
const SEEN_LEAVING := 60.0   # metres from a player within which they see it go


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	if not band.has_dest:
		band.send(dir.way_home(band), Warband.HURRY if band.breaking else Warband.WALK)
		return
	if band.arrived():
		band.left = true
		dir.note_left(band)
		if dir.near_player(band.pos, SEEN_LEAVING):
			var gone := "are back in %s" % band.home_name if band.home_name != "" else "are away down the road"
			dir.say("%s %s%s." % [band.called(), gone, " with what they took" if band.haul > 0 else ""], "info", band.faction)
