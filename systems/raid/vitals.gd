class_name Vitals
extends RefCounted
## Hunger and thirst over a raid. Running low slows breath recovery first; running out costs
## health.

const ENERGY_PER_MINUTE := 2.5
const WATER_PER_MINUTE := 4.0
const LOW := 25.0
const LOW_BREATH_MULT := 0.6
const EMPTY_HEALTH_PER_SECOND := 0.5

var energy := 100.0
var water := 100.0
var drain := 1.0     # Iron Gut: hunger and thirst come on this much as fast


func tick(dt: float) -> void:
	energy = maxf(0.0, energy - ENERGY_PER_MINUTE * drain * dt / 60.0)
	water = maxf(0.0, water - WATER_PER_MINUTE * drain * dt / 60.0)


func breath_recovery_mult() -> float:
	return LOW_BREATH_MULT if energy < LOW or water < LOW else 1.0


func health_drain_per_second() -> float:
	return EMPTY_HEALTH_PER_SECOND if energy <= 0.0 or water <= 0.0 else 0.0


## "fine", "low" or "empty" for one of "energy" / "water" (the HUD colours by this).
func level(which: String) -> String:
	var v := energy if which == "energy" else water
	if v <= 0.0:
		return "empty"
	return "low" if v < LOW else "fine"


func restore(energy_gain: float, water_gain: float) -> void:
	energy = clampf(energy + energy_gain, 0.0, 100.0)
	water = clampf(water + water_gain, 0.0, 100.0)
