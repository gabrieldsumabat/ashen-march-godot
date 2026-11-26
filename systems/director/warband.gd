class_name Warband
extends RefCounted
## One enemy party on the map (the code calls it a warband so it can't be confused with the
## co-op Party). The director moves it as a whole: pos is its leader, dest where it is going.

const WALK := 1.4
const HURRY := 2.6
const ARRIVE := 3.0

var id := 0
var faction := ""
var band_no := -1            # bandits only: two different bands fight each other
var template := ""
var units: Array[String] = []
var alive: Array[bool] = []
var boss_id := ""
var title := ""              # a boss's or notable's name
var strategy := ""
var tactic := ""
var objective: Objective
var pos := Vector2.ZERO
var dest := Vector2.ZERO
var has_dest := false
var speed := WALK
var aggression := 1
var engaged := false
var breaking := false        # morale gone: making for the nearest way out
var left := false            # walked off the map
var bodily := false          # the 3D scene moves it; otherwise the director does
var want := ""               # what a looting party came for (FactionDb.WANTS)
var haul := 0
var loot: Array[Item] = []
var wait := 0.0
var work := 0.0
var target_container := ""
var searched: Array[String] = []
var hunt_point := Vector2.ZERO
var post := Vector2.ZERO
var search_left := 0.0
var fever := false


func set_objective(kind: String) -> void:
	objective = Objective.make(kind)
	has_dest = false
	work = 0.0


func objective_kind() -> String:
	return objective.kind if objective else ""


func send(to: Vector2, pace: float) -> void:
	dest = to
	has_dest = true
	speed = pace


func arrived() -> bool:
	return has_dest and pos.distance_to(dest) <= ARRIVE


func alive_count() -> int:
	return alive.count(true)


func alive_units() -> Array[String]:
	var out: Array[String] = []
	for i in units.size():
		if alive[i]:
			out.append(units[i])
	return out


func is_gone() -> bool:
	return left or alive_count() == 0


func strength() -> float:
	return FactionDb.strength_of(alive_units())


func has_elite() -> bool:
	for u in alive_units():
		if FactionDb.is_elite(u):
			return true
	return false


func roles() -> Array[String]:
	return StrategyBook.roles_for(tactic, units, alive)


func engage_range() -> float:
	return StrategyBook.engage_range(tactic, aggression)


## How messages name the party: "Black Tom and his men", or the faction ("Hill Bandits").
func display_name() -> String:
	return "%s and his men" % title if title != "" else FactionDb.faction_name(faction)


## The party as named in the middle of a sentence: "Black Tom and his men", "the Hill Bandits".
func called() -> String:
	return "%s and his men" % title if title != "" else FactionDb.called(faction)


## Returns true if the member was alive.
func kill(index: int) -> bool:
	if index < 0 or index >= alive.size() or not alive[index]:
		return false
	alive[index] = false
	return true
