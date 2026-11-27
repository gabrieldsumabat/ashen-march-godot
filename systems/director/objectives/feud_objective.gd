class_name FeudObjective
extends Objective
## Goes after the nearest party of a gang it holds a grudge against (RaidDirector.nearest_rival);
## when none is left within reach, goes back to its errand.


func _init() -> void:
	kind = "feud"


func step(band: Warband, dir: RaidDirector) -> void:
	var rival := dir.bandits.nearest_rival(band)
	if rival == null:
		band.feud = -1
		band.set_objective(StrategyBook.objective_of(band.strategy))
		return
	band.feud = rival.gang_id
	band.send(rival.pos, Warband.HURRY)
