class_name RaidLeaving
extends RefCounted
## A party that walked off the map in a raid, with what it took (RaidChronicle).

var faction: String
var who: String                # its band (Warband.who)
var haul: int                  # what it looted (Warband.haul)
var breaking: bool             # it was running


func _init(side: String, band: String, took: int, running: bool) -> void:
	faction = side
	who = band
	haul = took
	breaking = running
