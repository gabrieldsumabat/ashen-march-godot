class_name WarChain
extends RefCounted
## Where you are in one side's quests in the holy war (WarQuests, HolyWar): which of them its man
## offers next, whether it is in your hand, and how far it has got: its kills, and its other deeds
## done (a boss killed, a thing burnt).

var at := 0                       # the quest its man offers next, or the one in your hand
var in_hand := false
var kills := 0
var deeds: Array[String] = []


## The quest is taken from his hand: it counts from nothing.
func take() -> void:
	in_hand = true
	kills = 0
	deeds = []


## The quest is handed in: the next is offered.
func hand_in() -> void:
	at += 1
	in_hand = false
	kills = 0
	deeds = []


func did(deed: String) -> void:
	if not deed in deeds:
		deeds.append(deed)


## A named man killed, as a deed.
static func killing(boss: String) -> String:
	return "boss:" + boss


## A thing burnt, as a deed.
static func burning(place: String) -> String:
	return "burn:" + place
