class_name RaiderPart
extends RefCounted
## A part of a man (RaiderSenses, RaiderBlows and the rest): it knows the man it is part of.

var man: Raider


func _init(raider: Raider) -> void:
	man = raider
