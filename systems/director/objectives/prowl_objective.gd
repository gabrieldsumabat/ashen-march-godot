class_name ProwlObjective
extends Objective
## Beasts circle the map's heart, closing in as the light goes.

const FAR := 55.0
const NEAR := 15.0

var angle := 0.0


func _init() -> void:
	kind = "prowl"


func step(band: Warband, dir: RaidDirector) -> void:
	if band.has_dest and not band.arrived():
		return
	var k := clampf(dir.raid.elapsed / maxf(1.0, dir.raid.duration), 0.0, 1.0)
	var radius := lerpf(FAR, NEAR, k)
	angle += dir.dice.range_f(0.5, 1.1)
	band.send(dir.clamp_to_map(dir.hub() + Vector2(cos(angle), sin(angle)) * radius), Warband.WALK * 0.8)


func current_radius(dir: RaidDirector) -> float:
	return lerpf(FAR, NEAR, clampf(dir.raid.elapsed / maxf(1.0, dir.raid.duration), 0.0, 1.0))
