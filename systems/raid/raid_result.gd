class_name RaidResult
extends RefCounted
## How one party member's raid ended, handed to their campaign afterwards.

var member_id := 0
var map_id := ""
var outcome := "died"            # "extracted", "died" or "left"
var exit_id := ""
var toll := 0                    # silver owed to whoever let you out (paid from your purse at home)
var key_used := ""               # the key left in the gate you went out by (a key opens once)
var kills: Array = []            # [{"unit", "faction", "boss"}]
var visited: Array = []          # zone ids
var freed: Array = []            # [{"id", "name"}] captives you brought out
var searched := 0                # containers this member opened (thins the map's loot)
var minutes := 0.0
var killed_by := ""               # who killed this member: a faction, "gang:<id>", or "" (Warband.who())
var chronicle: Array = []        # what the raid's director saw happen (RaidDirector.chronicle)
var gains := {}                   # skill id -> points you earned by use this raid (Progress.add_skill)


func survived() -> bool:
	return outcome != "died"
