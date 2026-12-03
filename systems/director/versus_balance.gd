class_name VersusBalance
extends RefCounted
## Whether two parties are a fair match, by the arena's versus rounds (the user, 2026-12-03): how many
## men the winning side still has standing at the end, on average over the rounds someone won. Below
## BALANCED_BELOW the fights are close enough to call balanced; above it, one side wins too easily.

const BALANCED_BELOW := 2.0

var _left: Array[int] = []   # men the winners had standing, a round each
var undecided := 0           # rounds nobody won (out of time)


## A round is over. winner_left: men the winning side still had standing; -1 if nobody won.
func add(winner_left: int) -> void:
	if winner_left < 0:
		undecided += 1
	else:
		_left.append(winner_left)


## The men the winners kept standing, on average; 0 with no round won.
func average() -> float:
	if _left.is_empty():
		return 0.0
	var n := 0
	for m in _left:
		n += m
	return float(n) / _left.size()


func balanced() -> bool:
	return not _left.is_empty() and average() < BALANCED_BELOW


## The verdict, for the arena's VERSUS lines.
func verdict() -> String:
	if _left.is_empty():
		return "no round was won"
	return "winners kept %.2f men standing on average over %d rounds%s: %s (balanced below %.0f)" % [
		average(), _left.size(), ", %d out of time" % undecided if undecided > 0 else "", "balanced" if balanced() else "one-sided", BALANCED_BELOW]
