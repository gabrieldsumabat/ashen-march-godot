class_name Nearest
extends RefCounted
## The one of many things that stands nearest a place: the first of them, if two are as near.


## things: what to choose among. at: the place, a Vector3 (or a Vector2, measured on the ground).
## within: none further off than this counts. where: a thing's place, like at; a node's
## global_position if not given.
static func of(things: Array, at: Variant, within := INF, where := Callable()) -> Variant:
	var best: Variant = null
	var best_d := within
	for thing: Variant in things:
		var here: Variant = where.call(thing) if where.is_valid() else (thing as Node3D).global_position
		var d: float = here.distance_to(at)
		if d < best_d:
			best_d = d
			best = thing
	return best
