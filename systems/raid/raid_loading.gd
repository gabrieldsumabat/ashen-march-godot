class_name RaidLoading
extends RefCounted
## The steps a raid is built in before it begins, behind the loading screen (the user, 2026-12-07:
## "add a load screen into the game when going into raid so we can preload all of the resources
## required and sync the networked players"). Each step is named, says what it is doing, and takes
## a share of the whole (measured on Dunmere: reading what a raid reads from the disk 1.5 s, raising
## the village 2.5 s, drawing the walk grid 3.3 s, the rest under a second). The last is the wait
## for the rest of a party, which takes no share: the bar is full by then.

const SOUNDS := "sounds"
const ARMS := "arms"
const CLOTHES := "clothes"
const WORLD := "world"
const GRID := "grid"
const MEN := "men"
const PARTY := "party"

const STEPS := [
	[SOUNDS, "Listening for every sound of the March", 0.08],
	[ARMS, "Laying out arms and shields", 0.03],
	[CLOTHES, "Laying out what men wear", 0.10],
	[WORLD, "Raising %s", 0.34],
	[GRID, "Finding where a man can walk", 0.39],
	[MEN, "Mustering who is there", 0.06],
	[PARTY, "Waiting for your company", 0.0],
]


## The share of the whole that is done when a step begins, 0 to 1.
static func done_before(step: String) -> float:
	var done := 0.0
	for s: Array in STEPS:
		if s[0] == step:
			return done
		done += float(s[2])
	return 1.0


## What the screen says while a step is done. place: the map's name.
static func says(step: String, place: String) -> String:
	for s: Array in STEPS:
		if s[0] == step:
			return str(s[1]) % place if str(s[1]).contains("%s") else str(s[1])
	return ""
