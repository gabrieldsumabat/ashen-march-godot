class_name Every
extends RefCounted
## What is done every so many seconds: the seconds are counted, and once the time has come round it
## is said, and the count starts again from nothing.

var period: float   # seconds
var _t := 0.0


func _init(seconds: float) -> void:
	period = seconds


## Counts dt; true when the period has come round.
func passed(dt: float) -> bool:
	_t += dt
	if _t < period:
		return false
	_t = 0.0
	return true
