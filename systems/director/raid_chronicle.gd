class_name RaidChronicle
extends RefCounted
## What happened in a raid that the campaign remembers (Gangs, CampaignDirector, HostNotice,
## Progress): who died and at whose hand, which parties got away, and how many of the Duke's men saw
## you and lived.

var entries: Array[RefCounted] = []   # each a RaidDeath or a RaidLeaving, in the order they came
var witnesses := 0


func add(entry: RefCounted) -> void:
	entries.append(entry)


func deaths() -> Array[RaidDeath]:
	var out: Array[RaidDeath] = []
	for e in entries:
		if e is RaidDeath:
			out.append(e)
	return out


func leavings() -> Array[RaidLeaving]:
	var out: Array[RaidLeaving] = []
	for e in entries:
		if e is RaidLeaving:
			out.append(e)
	return out


## A chronicle of its own with the same in it, for a raid's result to keep once the director is gone.
func copy() -> RaidChronicle:
	var out := RaidChronicle.new()
	out.entries = entries.duplicate()
	out.witnesses = witnesses
	return out
