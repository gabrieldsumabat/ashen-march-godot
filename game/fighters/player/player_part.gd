class_name PlayerPart
extends RefCounted
## A part of the player (PlayerSwing, PlayerMovement and the rest): it knows the player it is part of.

var you: Player


func _init(player: Player) -> void:
	you = player
