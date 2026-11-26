class_name Dice
extends RefCounted
## Seeded randomness. Every roll in the systems goes through a Dice, so a raid rolled from the
## same seed comes out the same on every machine in a party, and in every test.

var seed_value: int
var _rng := RandomNumberGenerator.new()


func _init(seed_in: int = 1) -> void:
	seed_value = seed_in
	_rng.seed = seed_in


## A separate stream for one purpose (the loot, the director...), so adding rolls to one system
## never shifts the rolls of another.
func fork(salt: String) -> Dice:
	return Dice.new(hash([seed_value, salt]))


func chance(p: float) -> bool:
	return _rng.randf() < p


func range_f(lo: float, hi: float) -> float:
	return _rng.randf_range(lo, hi)


## Inclusive at both ends.
func range_i(lo: int, hi: int) -> int:
	return _rng.randi_range(lo, hi)


func pick(list: Array) -> Variant:
	if list.is_empty():
		return null
	return list[_rng.randi_range(0, list.size() - 1)]


## options and weights line up by index. Returns null when every weight is zero.
func pick_weighted(options: Array, weights: Array) -> Variant:
	var total := 0.0
	for w in weights:
		total += maxf(0.0, float(w))
	if total <= 0.0:
		return null
	var r := _rng.randf() * total
	for i in options.size():
		r -= maxf(0.0, float(weights[i]))
		if r <= 0.0:
			return options[i]
	return options[options.size() - 1]


func shuffled(list: Array) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out
