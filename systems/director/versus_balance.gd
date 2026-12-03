class_name VersusBalance
extends RefCounted
## How a match of two parties goes over the arena's versus rounds (the user, 2026-12-03): which side
## wins more of them, and by how many. Rounds nobody won (out of time) are counted apart.

var wins := {}       # side -> rounds it won
var undecided := 0   # rounds nobody won


## A round is over. winner: the side that won it, "" if nobody did.
func add(winner: String) -> void:
	if winner == "":
		undecided += 1
	else:
		wins[winner] = int(wins.get(winner, 0)) + 1


## The side that won more rounds, "" when they are even (or none was won).
func leader() -> String:
	var best := ""
	var tied := false
	for side: String in wins:
		if best == "" or int(wins[side]) > int(wins[best]):
			best = side
			tied = false
		elif int(wins[side]) == int(wins[best]):
			tied = true
	return "" if tied else best


## The verdict, for the arena's VERSUS lines.
func verdict() -> String:
	if wins.is_empty():
		return "no round was won"
	var parts := PackedStringArray()
	for side: String in wins:
		parts.append("%s %d" % [side, wins[side]])
	var who := leader()
	return "%s%s (%s%s)" % [who if who != "" else "even", " wins more" if who != "" else "", ", ".join(parts), ", %d out of time" % undecided if undecided > 0 else ""]
