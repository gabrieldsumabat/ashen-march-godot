class_name BlowResult
extends RefCounted
## What came of a blow on the man it was struck at (Fighter.receive_blow), and the groups of
## results that the fighters, the sparks and the network each treat alike.

const MISS := "miss"                 # it found nothing to hurt
const PARRY := "parry"               # the guard was raised just in time: the attacker reels
const BLOCK := "block"               # the guard held
const GUARD_DOWN := "guarddown"      # the guard gave way but stopped the blow
const GUARD_BREAK := "guardbreak"    # the guard gave way and part of the blow got through
const GLANCE := "glance"             # it bounced off armour
const HIT := "hit"                   # it landed


## The guard took it, whole.
static func is_guarded(result: String) -> bool:
	return result == BLOCK or result == PARRY or result == GUARD_DOWN


## Steel met steel or armour and was stopped: the blade bounces.
static func is_stopped(result: String) -> bool:
	return is_guarded(result) or result == GLANCE


## Some of it reached the man: blood.
static func is_through(result: String) -> bool:
	return result == HIT or result == GUARD_BREAK
