class_name ItemUse
extends RefCounted
## Using an item in a raid, as in the browser version: eating and drinking, binding and setting
## wounds (Body.treat), and putting an edge back on a weapon. Spends one of a stack, or what was
## used from a pot's pool. Quick-use numbers find the right thing in what you carry:
##   1 bandage  2 ligature  3 salve or poultice  4 splint  5 surgeon's roll  6 willow or poppy
##   7 drink  8 eat  9 whetstone      and H treats whatever is worst.

const DRINK := 7
const EAT := 8
const WHET := 9
const SHARP := 0.97    # an edge better than this needs no whetstone
const HONE := 0.3      # what a whetstone puts back of an edge
const DULL_HARM := 0.7 # a blade worn right through still does this share of its harm


## A weapon that wears: the only thing a whetstone works on.
static func has_edge(item: Item) -> bool:
	return item != null and item.category() == "weapon" and item.def().get("cond", false)


## The share of its harm a blade does at this edge.
static func edge_share(condition: float) -> float:
	return DULL_HARM + (1.0 - DULL_HARM) * condition


## Why it can't be used now, or "" if it can.
static func problem(item: Item, body: Body, weapon: Item = null) -> String:
	var d := item.def()
	if d.get("raw", false):
		return "It needs cooking. Take it home."
	if d.has("energy") or d.has("water"):
		return ""
	if d.has("fx"):
		return Treatment.problem(body, d.fx)
	if item.id == "whetstone":
		if not has_edge(weapon):
			return "Nothing to sharpen."
		return "The edge is already good." if weapon.condition >= SHARP else ""
	return "You can't use that here."


## What using it is called, for a menu: "Eat", "Drink", "Sharpen your weapon" or "Use"; "" if it
## cannot be used at all.
static func verb(item: Item) -> String:
	var d := item.def()
	if float(d.get("water", 0)) > 10.0:
		return "Drink"
	if float(d.get("energy", 0)) > 0.0:
		return "Eat"
	if item.id == "whetstone":
		return "Sharpen your weapon"
	if d.has("fx"):
		return "Use"
	return ""


static func can_use(item: Item) -> bool:
	var d := item.def()
	return not d.get("raw", false) and (d.has("fx") or d.has("energy") or d.has("water") or item.id == "whetstone")


## How long it takes, in seconds.
static func seconds(item: Item) -> float:
	return float(item.def().get("use", 3.0 if item.category() == "food" else 2.0))


## Returns {"ok", "used_up", "text", "sound"} (the sound: what it sounds like to use: SoundBook).
static func use(item: Item, vitals: Vitals, body: Body, weapon: Item = null) -> Dictionary:
	var why := problem(item, body, weapon)
	if why != "":
		return {"ok": false, "used_up": false, "text": why}
	var d := item.def()
	var spent := 1
	var text := ""
	var sound := "cloth"
	if d.has("fx"):
		var r := Treatment.apply(body, d.fx, float(item.uses))
		spent = int(r.spent)
		text = str(r.text)
	elif item.id == "whetstone":
		weapon.condition = minf(1.0, weapon.condition + HONE)
		text = "The edge comes back."
		sound = "whet"
	else:
		vitals.restore(float(d.get("energy", 0)), float(d.get("water", 0)))
		text = "You drink." if float(d.get("water", 0)) > 10.0 else "You eat."
		sound = "drink" if float(d.get("water", 0)) > 10.0 else "eat"
	var used_up := false
	if d.has("pool"):
		item.uses -= spent
		used_up = item.uses <= 0
	else:
		item.count -= 1
		used_up = item.count <= 0
	return {"ok": true, "used_up": used_up, "text": text, "sound": sound}


## What a quick-use number would use from what you carry: {"item", "grid"} or {"why"}.
static func quick(key: int, grids: Array[ItemGrid], body: Body, weapon: Item = null) -> Dictionary:
	var why := ""
	for g in grids:
		for it in g.items():
			if not _answers(it, key):
				continue
			var p := problem(it, body, weapon)
			if p == "":
				return {"item": it, "grid": g}
			why = p
	return {"why": why if why != "" else "You carry nothing for that."}


## What H uses: the first thing you carry that treats the worst of what is wrong.
static func treat_worst(grids: Array[ItemGrid], body: Body) -> Dictionary:
	var needs := Treatment.needs(body)
	if needs.is_empty():
		return {"why": "You need no treating."}
	for need in needs:
		for g in grids:
			for it in g.items():
				var fx: Dictionary = it.def().get("fx", {})
				if fx.has(need) and Treatment.problem(body, fx) == "":
					return {"item": it, "grid": g}
	return {"why": "You carry nothing that will help."}


static func _answers(it: Item, key: int) -> bool:
	var d := it.def()
	if key == DRINK:
		return float(d.get("water", 0)) > 10.0
	if key == EAT:
		return float(d.get("energy", 0)) > 0.0 and not d.get("raw", false) and float(d.get("water", 0)) <= 10.0
	if key == WHET:
		return it.id == "whetstone"
	return int(d.get("key", 0)) == key
