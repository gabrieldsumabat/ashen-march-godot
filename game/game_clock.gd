class_name GameClock
extends Node
## Autoload "Clock": the game's own clock, in seconds of play. It moves with each physics step, so it
## slows with Engine.time_scale, stops while the tree is paused, and keeps pace with the world when
## the machine is busy or a check runs faster than real time (--fixed-fps). Fighters time their
## blows, guards and pauses by it (Fighter.now), never by the wall clock.

static var seconds := 0.0


func _physics_process(dt: float) -> void:
	seconds += dt
