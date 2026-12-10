class_name WorldPart
extends RefCounted
## A part of the raid's built world (game/raid/world/).

var world: TileWorld


func _init(owner_world: TileWorld) -> void:
	world = owner_world
