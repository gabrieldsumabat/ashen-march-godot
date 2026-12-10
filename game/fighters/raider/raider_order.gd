class_name RaiderOrder
extends RefCounted
## Where the director's bridge sends a man who is not fighting, and how fast (Raider.order): null
## when he has no order.

var pos := Vector3.ZERO        # where he is to go
var speed := 0.0               # m/s he goes there at


func _init(to: Vector3, at_speed: float) -> void:
	pos = to
	speed = at_speed
