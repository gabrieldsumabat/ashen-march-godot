class_name TrackObjective
extends Objective
## The Host's hunting party, or a captain come for you: it makes for the last place the Host knew you
## were (its horns and runners), and if it has hounds they follow your trail from wherever they cross
## it, freshest first (RaidDirector.trail: kept longer while you bleed). With nothing to go on it
## sweeps the village from one end to the other.

const SCENT := 25.0            # metres off your trail a hound picks it up


func _init() -> void:
	kind = "track"


func step(band: Warband, dir: RaidDirector) -> void:
	var scent := dir.host.fresh_trail_near(band.pos, SCENT) if band.has_hounds() else Vector2.INF
	if scent != Vector2.INF:
		band.send(scent, Warband.HURRY)
		return
	if band.hunt_point != Vector2.ZERO and band.pos.distance_to(band.hunt_point) > Warband.ARRIVE:
		band.send(band.hunt_point, Warband.HURRY)
		return
	band.hunt_point = Vector2.ZERO
	if not band.has_dest or band.arrived():
		band.send(dir.clamp_to_map(dir.dice.pick(dir.patrol_points())), Warband.WALK)
