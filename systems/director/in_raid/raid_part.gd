class_name RaidPart
extends RefCounted
## One faction's own rules in a raid, beside what the director does for every party (RaidChurch,
## RaidHost, RaidGangs, RaidWolves). The director calls each part at the same moments, in the same
## order: begin and setup while it populates the map, step and after_moves each second, on_death
## when a man falls, closing when the raid ends.

## The director this part belongs to, held weakly: the director holds its parts, and a part holding
## it back would keep both alive after the raid.
var d: RaidDirector:
	get:
		return _director.get_ref() as RaidDirector
var _director: WeakRef


func _init(director: RaidDirector) -> void:
	_director = weakref(director)


## Before the parties already on the map are rolled.
func begin() -> void:
	pass


## After they are rolled.
func setup() -> void:
	pass


## Once a second, before the parties move.
func step() -> void:
	pass


## Once a second, after they have moved.
func after_moves() -> void:
	pass


## A man of a party has fallen (already marked dead and in the chronicle).
func on_death(_b: Warband, _index: int, _by_player: bool, _at: Vector2) -> void:
	pass


## The raid is over: what this part leaves in the chronicle for the campaign.
func closing(_exit_id: String, _outcome: String) -> void:
	pass
