class_name FeudObjective
extends Objective
## Goes after a party it has chosen to fall on (Warband.prey: GangNerve.weigh), or else the nearest
## party of a gang it holds a grudge against (GangNerve.nearest_rival); when that is gone or out of
## reach, goes back to its errand.

const KIND := "feud"


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	var rival := _prey(band, dir)
	if rival == null:
		rival = dir.bandits.nerve.nearest_rival(band)
	if rival == null:
		band.feud = -1
		band.prey = -1
		band.set_objective(StrategyBook.objective_of(band.strategy))
		return
	band.feud = rival.gang_id
	band.send(rival.pos, Warband.HURRY)


static func _prey(band: Warband, dir: RaidDirector) -> Warband:
	if band.prey < 0:
		return null
	var other := dir.band(band.prey)
	if other == null or other.is_gone() or other.left or other.pos.distance_to(band.pos) > GangNerve.FEUD_SEEK:
		band.prey = -1
		return null
	return other
