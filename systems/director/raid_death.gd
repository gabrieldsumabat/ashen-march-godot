class_name RaidDeath
extends RefCounted
## A man who died in a raid, as the campaign remembers him (RaidChronicle).

var faction: String
var who: String                # his band (Warband.who)
var unit: String
var rank: String               # LeaderRank, if he led his party; "" for any other
var name: String               # a leader's name, or ""
var by: String                 # whose hand struck him down: Warband.who(), "player", or "" if nobody knows
var share: float               # how much he weighs for the campaign (PartyScale.death_share)


func _init(side: String, band: String, kind: String, leader_rank: String, called: String, killer: String, weight := 1.0) -> void:
	faction = side
	who = band
	unit = kind
	rank = leader_rank
	name = called
	by = killer
	share = weight
