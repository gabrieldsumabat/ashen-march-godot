class_name DoorSwing
extends RefCounted
## A door on its hinges: shut, open, or on its way between. The forge names each hung part by how
## far it opens and which way ("door0_m95": 95 degrees to the right as you look down on it,
## "gate1_p100": 100 to the left), and the swing is read from that name. Whoever opens a shut door
## throws it away from himself, whichever way it was hung to open: a door that opened inward onto
## the men inside a house held them there.

const PACE := deg_to_rad(170.0)   # a door thrown open takes about half a second

var opens := 0.0     # the turn it stands at when open, radians: left is more, right is less
var open := false
var turn := 0.0      # where it stands now


func _init(opens_to := 0.0) -> void:
	opens = opens_to


## How far the part of this name opens, radians, or 0 if its name says nothing of it.
static func opens_by_name(part: String) -> float:
	var last := part.get_slice("_", part.get_slice_count("_") - 1)
	if last.length() < 2 or not last.substr(1).is_valid_int() or not (last[0] in "mp"):
		return 0.0
	return deg_to_rad(float(last.substr(1))) * (1.0 if last[0] == "p" else -1.0)


## Pushed or pulled: an open door starts to shut, a shut one to open. away: the way it is thrown
## open, for whoever stands at it (1 to the left as you look down on it, -1 to the right); 0 leaves
## it to open the way it was hung.
func use(away := 0.0) -> void:
	open = not open
	if open and away != 0.0:
		opens = absf(opens) * signf(away)


## Set open or shut at once, as a door is found (not seen moving).
func stand(now_open: bool) -> void:
	open = now_open
	turn = opens if open else 0.0


## Moves it on by a moment and gives the turn it now stands at.
func step(delta: float) -> float:
	turn = move_toward(turn, opens if open else 0.0, PACE * delta)
	return turn


func moving() -> bool:
	return not is_equal_approx(turn, opens if open else 0.0)
