class_name StuckWatch
extends RefCounted
## Notices a man who is going nowhere: he means to walk, and for a while he has hardly moved (a
## bench in his way, a corner he is pressed into, another man). Fed every frame with how fast he
## means to go and where he is; it judges him a stretch at a time, and counts the stretches in a
## row he stood stuck, for what he does about it (way_out).

const STRETCH := 0.6           # seconds judged at a time
const MEANT := 0.6             # he meant to walk for this share of the stretch...
const MEANS_TO := 1.25         # ...at this pace or more, m/s (slower, he is only drifting or shuffling into his place)
const MOVED := 0.25            # ...and came less than this share of the way he meant to
const SIDESTEP_FOR := 0.45     # seconds a sidestep or a step back lasts
const GIVE_UP := 5             # stuck this many stretches in a row, he is not getting out by walking

var in_a_row := 0              # stretches he has now stood stuck, one after another
var stretches := 0             # stretches in which he meant to walk
var stuck := 0                 # and of those, the ones he stood stuck
var _t := 0.0
var _meant_t := 0.0
var _meant_m := 0.0
var _from := Vector2.INF


## One frame: dt seconds, the pace he means to go at (m/s) and where he stands. True at the end of
## a stretch he stood stuck through.
func feed(dt: float, means: float, at: Vector2) -> bool:
	if _from == Vector2.INF:
		_from = at
	_t += dt
	if means >= MEANS_TO:
		_meant_t += dt
		_meant_m += means * dt
	if _t < STRETCH:
		return false
	var meant := _meant_t >= MEANT * _t
	var held := meant and at.distance_to(_from) < MOVED * _meant_m
	if meant:
		stretches += 1
	if held:
		stuck += 1
		in_a_row += 1
	else:
		in_a_row = 0
	_t = 0.0
	_meant_t = 0.0
	_meant_m = 0.0
	_from = at
	return held


## What a stuck man does, by how long he has been stuck: "repath" (find the way afresh from
## where he really stands) with a step to one side, then to the other, then a step back and round;
## and so on over again.
static func way_out(stuck_in_a_row: int) -> String:
	match posmod(stuck_in_a_row - 1, 3):
		0:
			return "left"
		1:
			return "right"
	return "back"


## The way he steps to get clear, given the way he was going (flat, any length).
static func step(way: String, going: Vector2) -> Vector2:
	if going.length() < 0.01:
		return Vector2.ZERO
	var g := going.normalized()
	match way:
		"left":
			return (g.orthogonal() + g * 0.3).normalized()
		"right":
			return (-g.orthogonal() + g * 0.3).normalized()
	return (-g + g.orthogonal() * 0.5).normalized()
