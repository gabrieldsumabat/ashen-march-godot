class_name RaidAlarm
extends DirectorAide
## The horn a faction sounds when a player kills one of its men: its nearest free party goes hunting.

const DELAY := [12.0, 26.0]

var _alarm := {}


## Sounds a horn after a delay, unless one is already on its way.
func raise(at: Vector2, faction: String) -> void:
	if _alarm.is_empty():
		_alarm = {"at": at, "faction": faction, "t": d.dice.range_f(DELAY[0], DELAY[1])}


func step() -> void:
	if _alarm.is_empty():
		return
	_alarm.t -= RaidDirector.STEP
	if _alarm.t > 0.0:
		return
	var at: Vector2 = _alarm.at
	var faction: String = _alarm.faction
	_alarm = {}
	var best: Warband = null
	for b in d.bands:
		if b.is_gone() or b.faction != faction or b.engaged or b.objective_kind() == GuardObjective.KIND or b.boss_id != "":
			continue
		if best == null or b.pos.distance_to(at) < best.pos.distance_to(at):
			best = b
	if best == null:
		return
	best.set_objective(HuntObjective.KIND)
	best.hunt_point = at
	best.aggression = 3
	d.say("A horn, short and angry: %s know one of theirs is down, and where." % FactionDb.called(faction), "threat", faction)
