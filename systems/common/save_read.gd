class_name SaveRead
extends RefCounted
## Reads values out of a loaded save without trusting their type: a value of the wrong type is
## read as its default, so one bad value never costs the rest of the save.


static func dict_at(d: Dictionary, key: Variant) -> Dictionary:
	var v: Variant = d.get(key)
	return v if v is Dictionary else {}


static func array_at(d: Dictionary, key: Variant) -> Array:
	var v: Variant = d.get(key)
	return v if v is Array else []


static func whole_at(d: Dictionary, key: Variant, fallback := 0) -> int:
	return whole(d.get(key), fallback)


static func number_at(d: Dictionary, key: Variant, fallback := 0.0) -> float:
	return number(d.get(key), fallback)


static func whole(v: Variant, fallback := 0) -> int:
	return int(v) if is_number(v) else fallback


static func number(v: Variant, fallback := 0.0) -> float:
	return float(v) if is_number(v) else fallback


## Whether a value read is a number of either kind: JSON gives every number as a float.
static func is_number(v: Variant) -> bool:
	return v is int or v is float


static func flag_at(d: Dictionary, key: Variant) -> bool:
	return d.get(key) is bool and d[key]
