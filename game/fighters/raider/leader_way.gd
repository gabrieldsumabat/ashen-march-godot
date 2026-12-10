class_name LeaderWay
extends RefCounted
## A gang leader's way of fighting (GangLeaders), as far as it changes how he fights here: what makes
## him dangerous, and his weakness. A man who leads nobody fights an ordinary man's way, the defaults.

var never_blocks := false      # he never raises a guard: he dodges or springs back instead
var dodge_share := -1.0        # the share of the blows he would guard that he dodges; -1: his rank's
var recover_mult := 1.0        # times how long he stands open after a swing
var swing_breath := 1.0        # times the breath his swings take
var finisher := false          # he goes first for a man reeling or down
var keeps_reach := false       # he keeps his foe at the end of his weapon and will not swing close in
var hooks := false             # his heavy on a guard drags it aside, landing it trips (the foe reels)


## His way as GangLeaders.way_of gives it.
static func of(way: Dictionary) -> LeaderWay:
	var out := LeaderWay.new()
	out.never_blocks = bool(way.get("never_blocks", false))
	out.dodge_share = float(way.get("dodge", -1.0))
	out.recover_mult = float(way.get("recover", 1.0))
	out.swing_breath = float(way.get("swing_breath", 1.0))
	out.finisher = bool(way.get("finisher", false))
	out.keeps_reach = bool(way.get("keeps_reach", false))
	out.hooks = bool(way.get("hooks", false))
	return out
