class_name LootObjective
extends Objective
## Goes from container to container taking only what its band came for (food, iron, silver or
## physic), then leaves the map with it. So what is missing from a place tells you who has been
## through it, and a looting band can beat you to the good loot.

const WORK_TIME := 8.0
const TAKE_PER_VISIT := 3
const MAX_HAUL := 3
const TELL_RANGE := 40.0


func _init() -> void:
	kind = "loot"


func step(band: Warband, dir: RaidDirector) -> void:
	if band.haul >= MAX_HAUL:
		band.set_objective("leave")
		return
	var target := dir.raid.container(band.target_container)
	if target and not _worth_it(target, band):
		band.target_container = ""
		target = null
	if target == null:
		if band.wait > 0.0:
			band.wait -= RaidDirector.STEP
			return
		target = _pick(band, dir)
		if target == null:
			band.set_objective("leave" if band.haul > 0 else "patrol")
			return
		band.target_container = target.id
		band.work = 0.0
		band.send(target.pos, Warband.WALK)
		return
	if not band.arrived():
		return
	if band.work == 0.0 and dir.near_player(band.pos, TELL_RANGE):
		dir.say("%s are after %s: one is going through the %s." % [band.display_name(), FactionDb.WANTS[band.want].label, target.label.to_lower()], "info", band.faction)
	band.work += RaidDirector.STEP
	if band.work < WORK_TIME:
		return
	var taken := take_wanted(target, band)
	band.searched.append(target.id)
	band.target_container = ""
	band.has_dest = false
	if taken > 0:
		band.haul += 1
		target.rifled = true
	band.wait = dir.dice.range_f(20.0, 50.0) if taken > 0 else dir.dice.range_f(4.0, 10.0)


## Moves up to TAKE_PER_VISIT wanted items from the container into the band's loot.
static func take_wanted(c: RaidContainer, band: Warband) -> int:
	var n := 0
	for it in c.grid.items():
		if n >= TAKE_PER_VISIT:
			break
		if FactionDb.item_wanted(band.want, it):
			c.grid.remove(it)
			band.loot.append(it)
			n += 1
	return n


func _worth_it(c: RaidContainer, band: Warband) -> bool:
	return not c.is_locked() and c.claimed_by == -1 and not c.id in band.searched


func _pick(band: Warband, dir: RaidDirector) -> RaidContainer:
	var best: RaidContainer = null
	var best_d := INF
	for c: RaidContainer in dir.raid.containers.values():
		if not _worth_it(c, band) or not _has_wanted(c, band):
			continue
		var d := band.pos.distance_to(c.pos) * dir.dice.range_f(0.6, 1.4)
		if d < best_d:
			best_d = d
			best = c
	return best


func _has_wanted(c: RaidContainer, band: Warband) -> bool:
	for it in c.grid.items():
		if FactionDb.item_wanted(band.want, it):
			return true
	return false
