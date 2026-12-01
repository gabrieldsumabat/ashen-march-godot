class_name EdgeForest
extends RefCounted
## The forest that stands beyond a map's edge, where no one walks: which forged tree stands
## where, how it is turned and how tall. The same for the same dice.

const FIRS := ["fir_a", "fir_b"]
const BROADLEAVES := ["oak_far", "oak_far_b", "ash_far"]   # forge/tree.py: the oaks and the ash with fewer limbs and larger sprays
const DEAD := ["dead_far", "dead_b"]
const PER_TREE := 9.0   # square metres of forest to a tree


## half: half the map's width; band: how deep the forest stands beyond it; weights: the share
## of firs, broadleaves and dead trees. Each tree is {piece, at, turn, scale}.
static func grow(half: float, band: float, weights: Vector3, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var reach := half + band
	for i in int(pow(2.0 * reach, 2.0) / PER_TREE):
		var at := Vector2(rng.randf_range(-reach, reach), rng.randf_range(-reach, reach))
		var kind := rng.randf() * (weights.x + weights.y + weights.z)
		var pick := rng.randi()
		var turn := rng.randf() * TAU
		var scale := rng.randf_range(0.85, 1.3)
		if absf(at.x) <= half and absf(at.y) <= half:
			continue
		var among: Array = FIRS if kind < weights.x else (BROADLEAVES if kind < weights.x + weights.y else DEAD)
		out.append({"piece": among[pick % among.size()], "at": at, "turn": turn, "scale": scale})
	return out
