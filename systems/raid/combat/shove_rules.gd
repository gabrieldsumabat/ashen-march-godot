class_name ShoveRules
extends RefCounted
## A shove (RMB with LMB) weighs the shover against the man shoved, each his body and all he wears
## and carries (Burden.BODY_KG + kit): much lighter, he goes down; about as heavy, he is knocked
## back a few steps and staggered; heavier, a step at most; much heavier, he does not move. A raised
## guard takes it on the arms: it costs breath (heavier shovers cost more), braces him one step
## (down becomes knocked back), and if the breath is not there the guard is knocked aside. It is the
## way to wear down a man who will not stop guarding.

const SHOVE_DOWN := 1.08
const SHOVE_AWAY := 0.92
const SHOVE_STEP := 0.8
const SHOVE_BREATH := 25.0     # breath a raised guard loses to a shove from a man of its own weight
const BRACED := {"down": "away", "away": "step", "step": "step", "unmoved": "unmoved"}
const SHOVE_SPEED := {"down": 5.0, "away": 4.5, "step": 2.0, "unmoved": 0.0}   # m/s he is sent back
const SHOVE_POWER := 0.5       # the stagger power of a shove: a gold heavy shrugs it off
const SHOVE_STAGGER := {"down": 1.0, "away": 0.75, "step": 0.3}   # seconds he reels


## What a shove does: "down", "away", "step" or "unmoved". kg: what each wears and carries.
## guarded: he took it on a raised guard, which braces him one step.
static func shove(shover_kg: float, target_kg: float, guarded := false) -> String:
	var r := _heft(shover_kg, target_kg)
	var res := "unmoved"
	if r >= SHOVE_DOWN:
		res = "down"
	elif r >= SHOVE_AWAY:
		res = "away"
	elif r >= SHOVE_STEP:
		res = "step"
	return BRACED[res] if guarded else res


## Breath a shove takes from a raised guard.
static func shove_breath(shover_kg: float, target_kg: float) -> float:
	return SHOVE_BREATH * clampf(_heft(shover_kg, target_kg), 0.6, 1.6)


static func _heft(shover_kg: float, target_kg: float) -> float:
	return (Burden.BODY_KG + shover_kg) / (Burden.BODY_KG + target_kg)
