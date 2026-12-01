class_name ManLook
extends RefCounted
## How one fighting man differs from the next: the shade of his hair and whether he wears a beard.
## The same man (the same number) looks the same every time, on every machine of a party.

const HAIR: Array[Color] = [Color(1.0, 1.0, 1.0), Color(0.6, 0.56, 0.52), Color(1.3, 1.1, 0.82), Color(0.82, 0.55, 0.4), Color(0.4, 0.38, 0.36)]
const BEARDED := 0.4   # of all men


## who: a number that is his alone (Raider.speaker). Returns {"hair": Color, "beard": bool}.
static func of(who: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(who)
	var hair := HAIR[rng.randi() % HAIR.size()]
	return {"hair": hair, "beard": rng.randf() < BEARDED}
