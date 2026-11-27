class_name Vitals
extends RefCounted
## Hunger and thirst over a raid. Running low on either slows breath recovery. Out of food, your
## breath and how fast it comes back are halved; out of water, every limb slowly wears away (and a
## ruined limb passes it on to the parts still whole, Body.hurt). A ruined belly burns through food
## and water faster.

const ENERGY_PER_MINUTE := 2.5
const WATER_PER_MINUTE := 4.0
const LOW := 25.0
const LOW_BREATH_MULT := 0.6
const STARVING_BREATH := 0.5      # out of food: your breath, and how fast it comes back
const THIRST_PER_SECOND := 0.2    # out of water: health each limb loses a second
const BELLY_DRAIN := 2.0          # a ruined belly: hunger and thirst come on this much faster

var energy := 100.0
var water := 100.0
var drain := 1.0     # Iron Gut: hunger and thirst come on this much as fast


## belly_lost: the belly is ruined (Body.ruined), and food and water go through it faster.
func tick(dt: float, belly_lost := false) -> void:
	var rate := drain * (BELLY_DRAIN if belly_lost else 1.0) * dt / 60.0
	energy = maxf(0.0, energy - ENERGY_PER_MINUTE * rate)
	water = maxf(0.0, water - WATER_PER_MINUTE * rate)


func breath_recovery_mult() -> float:
	if energy <= 0.0:
		return STARVING_BREATH
	return LOW_BREATH_MULT if energy < LOW or water < LOW else 1.0


## How much of your breath you have at its fullest: half of it, starving.
func breath_cap_mult() -> float:
	return STARVING_BREATH if energy <= 0.0 else 1.0


## Health each limb loses a second to thirst (none while there is water).
func thirst_per_second() -> float:
	return THIRST_PER_SECOND if water <= 0.0 else 0.0


## "fine", "low" or "empty" for one of "energy" / "water" (the HUD colours by this).
func level(which: String) -> String:
	var v := energy if which == "energy" else water
	if v <= 0.0:
		return "empty"
	return "low" if v < LOW else "fine"


func restore(energy_gain: float, water_gain: float) -> void:
	energy = clampf(energy + energy_gain, 0.0, 100.0)
	water = clampf(water + water_gain, 0.0, 100.0)
