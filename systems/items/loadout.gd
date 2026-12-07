class_name Loadout
extends RefCounted
## What you wear and carry into a raid. The secure pouch is the one thing a death doesn't take.

const SLOTS := ["weapon", "shield", "head", "body", "legs", "belt", "pack"]
const POUCH_W := 2
const POUCH_H := 2

var slots := {}
var pouch := ItemGrid.new(POUCH_W, POUCH_H)


func _init() -> void:
	pouch.holds_gear = false   # no packs or belts in the pouch
	for s in SLOTS:
		slots[s] = null


static func slot_for(item: Item) -> String:
	var cat := item.category()
	return cat if cat in SLOTS else ""


func can_equip(item: Item, slot: String) -> bool:
	return why_not_equip(item, slot) == ""


## Why an item cannot go in a slot now, or "" if it can. A two-handed weapon takes both hands, so
## it and a shield never go together: take the shield off first.
func why_not_equip(item: Item, slot: String) -> String:
	if not slot in SLOTS or slot_for(item) != slot:
		return "That does not go there"
	if slot == "shield" and two_handed(slots.weapon):
		return "Your %s takes both hands: no shield with it" % slots.weapon.display_name().to_lower()
	if slot == "weapon" and two_handed(item) and slots.shield != null:
		return "Take off your shield first: the %s takes both hands" % item.display_name().to_lower()
	return ""


static func two_handed(weapon: Item) -> bool:
	return weapon != null and weapon.def().get("two_hand", false)


## A kit from before two-handers and shields were kept apart: the shield comes off. Returns it, or
## null if the hands were free.
func free_hands() -> Item:
	if two_handed(slots.weapon) and slots.shield != null:
		return unequip("shield")
	return null


## Returns whatever was in the slot before (or null). Refuses a wrong slot by returning the
## item itself, so nothing is ever lost.
func equip(item: Item, slot: String) -> Item:
	if not can_equip(item, slot):
		return item
	var before: Item = slots[slot]
	slots[slot] = item
	return before


func unequip(slot: String) -> Item:
	var it: Item = slots.get(slot)
	slots[slot] = null
	return it


func item_in(slot: String) -> Item:
	return slots.get(slot)


## Belt first (quick to reach), then the pack. The pouch is filled by hand, or by taking
## everything at once when these are full (take_in).
func carry_grids() -> Array[ItemGrid]:
	var out: Array[ItemGrid] = []
	for s in ["belt", "pack"]:
		var it: Item = slots[s]
		if it and it.contents:
			out.append(it.contents)
	return out


func all_grids() -> Array[ItemGrid]:
	var out := carry_grids()
	out.append(pouch)
	return out


## Cases you carry in your belt, pack or pouch (a key ring): each opens as storage of its own
## while it is on you.
func cases() -> Array[Item]:
	var out: Array[Item] = []
	for g in all_grids():
		for it in g.items():
			if it.category() == "case" and it.contents:
				out.append(it)
	return out


## Into what you carry: a case made for it first (a key into the key ring), then onto matching
## stacks in your belt or pack, then wherever there is room, belt first.
## Onto you if its slot is free, otherwise into what you carry (as in the browser version). False if
## it fits nowhere.
func pick_up(item: Item) -> bool:
	var slot := slot_for(item)
	if slot != "" and item_in(slot) == null and can_equip(item, slot):
		equip(item, slot)
		return true
	return add_carried(item)


func add_carried(item: Item) -> bool:
	for c in cases():
		if c.contents.only != "" and c.contents.accepts(item) and c.contents.add(item):
			return true
	for g in carry_grids():
		g.top_up(item)
		if item.count <= 0:
			return true
	for g in carry_grids():
		if g.add(item):
			return true
	return false


## Into what you carry, and what your belt and pack have no room for into your secure pouch: for
## taking everything from what you search at once (the user, 2026-12-07: "Take all should go into
## my secure pouch as well"). A thing picked up on its own still goes into the pouch only by hand.
## False if it fits nowhere; what did not fit is still the item's count.
func take_in(item: Item) -> bool:
	if add_carried(item):
		return true
	pouch.top_up(item)
	return item.count <= 0 or pouch.add(item)


func count_carried(item_id: String) -> int:
	var n := 0
	for it in all_items():
		if it.id == item_id:
			n += it.count
	return n


## Takes one of a key from what you carry, a key ring included: a key opens its lock once and
## stays in it. False if you carry none.
func use_key(key_id: String) -> bool:
	var grids := all_grids()
	var i := 0
	while i < grids.size():
		if grids[i].take(key_id, 1):
			return true
		for it in grids[i].items():
			if it.contents:
				grids.append(it.contents)
		i += 1
	return false


func keys_carried() -> Array[String]:
	var out: Array[String] = []
	for it in all_items():
		if it.category() == "key" and not it.id in out:
			out.append(it.id)
	return out


func coin_carried() -> int:
	return count_carried("coin")


func wears_heavy() -> bool:
	for s in ["head", "body", "legs"]:
		var it: Item = slots[s]
		if it and it.def().get("heavy", false):
			return true
	return false


## Going up with no weapon, you take the cellar's old hatchet: a real one in your hand, yours to
## bring home or lose with the rest, that no trader buys. Returns it, or null if you were armed.
func arm_if_bare() -> Item:
	if slots.weapon != null:
		return null
	var hatchet := Item.make("rough_hatchet")
	slots.weapon = hatchet
	return hatchet


func weapon_rig() -> String:
	var w: Item = slots.weapon
	return w.def().get("rig", "") if w else ""


## The weapon you see in your hand (ItemDb "model"); "" for the moveset's own.
func weapon_model() -> String:
	var w: Item = slots.weapon
	return str(w.def().get("model", "")) if w else ""


## The shield on your arm, if the weapon in hand leaves a hand free for it (a two-handed weapon
## never does: why_not_equip keeps them apart). null without one.
func shield_in_use() -> Item:
	return Loadout.shield_with(slots.shield, slots.weapon)


static func shield_with(shield: Item, weapon: Item) -> Item:
	if shield == null or two_handed(weapon):
		return null
	return shield


## Everything worn or carried, including what is inside packs, belts and key rings.
func all_items() -> Array[Item]:
	var out: Array[Item] = []
	for s in SLOTS:
		if slots[s]:
			_collect(slots[s], out)
	for it in pouch.items():
		_collect(it, out)
	return out


func _collect(it: Item, out: Array[Item]) -> void:
	out.append(it)
	if it.contents:
		for inner in it.contents.items():
			_collect(inner, out)


func total_weight() -> float:
	var w := pouch.total_weight()
	for s in SLOTS:
		if slots[s]:
			w += (slots[s] as Item).weight()
	return w


func total_value() -> float:
	var v := pouch.total_value()
	for s in SLOTS:
		if slots[s]:
			v += (slots[s] as Item).value()
	return v


## What the context for exit rules needs to know about you.
func carrier_view(purse := 0) -> Dictionary:
	return {"coin": coin_carried() + purse, "keys": keys_carried(), "heavy": wears_heavy()}


## A death: everything but the pouch is gone. Returns what was lost.
func lose_all_but_pouch() -> Array[Item]:
	var lost: Array[Item] = []
	for s in SLOTS:
		if slots[s]:
			lost.append(slots[s])
			slots[s] = null
	return lost


func to_dict() -> Dictionary:
	var d := {"pouch": pouch.to_dict(), "slots": {}}
	for s in SLOTS:
		if slots[s]:
			d.slots[s] = (slots[s] as Item).to_dict()
	return d


func load_from(d: Dictionary) -> void:
	for s in SLOTS:
		slots[s] = null
		var raw: Variant = SaveRead.dict_at(d, "slots").get(s)
		if raw is Dictionary:
			var it := Item.from_dict(raw)
			if it and slot_for(it) == s:   # where it goes, whatever is in the other hand: free_hands sorts that
				slots[s] = it
	if d.get("pouch") is Dictionary:
		pouch.load_from(d.pouch)
