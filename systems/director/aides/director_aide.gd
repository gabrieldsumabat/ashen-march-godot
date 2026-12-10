class_name DirectorAide
extends RefCounted
## One job the RaidDirector hands off (PartyRoller, RaidArrivals, FightAftermath), and the base of
## each faction's part (RaidPart).

## The director this aide works for, held weakly: the director holds its aides, and an aide holding
## it back would keep both alive after the raid.
var d: RaidDirector:
	get:
		return _director.get_ref() as RaidDirector
var _director: WeakRef


func _init(director: RaidDirector) -> void:
	_director = weakref(director)
