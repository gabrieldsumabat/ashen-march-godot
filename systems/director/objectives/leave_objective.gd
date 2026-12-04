class_name LeaveObjective
extends Objective
## Makes for the nearest way out and leaves the map, taking whatever it carries.

const KIND := "leave"
const SEEN_LEAVING := 60.0   # metres from a player within which they see it go


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	if not band.has_dest:
		band.send(dir.nearest_way_out(band.pos, band), Warband.HURRY if band.breaking else Warband.WALK)
		return
	if band.arrived():
		band.left = true
		dir.note_left(band)
		if dir.near_player(band.pos, SEEN_LEAVING):
			dir.say("%s are away down the road%s." % [band.called(), " with what they took" if band.haul > 0 else ""], "info", band.faction)
