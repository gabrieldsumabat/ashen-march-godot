class_name ItemUse
extends RefCounted
## Using an item in a raid: eating, drinking, dressing a wound. Spends one of a stack or one use
## of a pot. Returns {"ok", "heal", "used_up", "text"}; the caller heals the fighter and removes
## a used-up item from its grid.


static func can_use(item: Item) -> bool:
	var d := item.def()
	if d.get("raw", false):
		return false
	return d.has("heal") or d.has("energy") or d.has("water")


static func use(item: Item, vitals: Vitals) -> Dictionary:
	if not can_use(item):
		return {"ok": false, "heal": 0.0, "used_up": false, "text": "%s can't be used here" % item.display_name()}
	var d := item.def()
	vitals.restore(float(d.get("energy", 0)), float(d.get("water", 0)))
	var used_up := false
	if d.has("pool"):
		item.uses -= 1
		used_up = item.uses <= 0
	else:
		item.count -= 1
		used_up = item.count <= 0
	return {"ok": true, "heal": float(d.get("heal", 0)), "used_up": used_up, "text": item.display_name()}
