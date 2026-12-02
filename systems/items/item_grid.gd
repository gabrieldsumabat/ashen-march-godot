class_name ItemGrid
extends RefCounted
## A Tarkov-style grid: items take up w × h cells and never overlap.

var width: int
var height: int
var only := ""                     # a category this grid accepts exclusively ("" = anything)
## False for a grid inside something you carry (a belt, a pack, the secure pouch): no packs or
## belts go in there.
var holds_gear := true
const GEAR := ["pack", "belt"]
var entries: Array[Dictionary] = [] # {"item": Item, "x": int, "y": int}


func _init(w := 1, h := 1, only_category := "") -> void:
	width = w
	height = h
	only = only_category


func accepts(item: Item) -> bool:
	if only != "" and item.category() != only:
		return false
	if not holds_gear and GEAR.has(item.category()):
		return false
	return item.contents != self


func fits(item: Item, x: int, y: int, rotated: bool, ignore: Item = null) -> bool:
	if not accepts(item):
		return false
	var w := int(item.def().h) if rotated else int(item.def().w)
	var h := int(item.def().w) if rotated else int(item.def().h)
	if x < 0 or y < 0 or x + w > width or y + h > height:
		return false
	for e in entries:
		var other: Item = e.item
		if other == ignore:
			continue
		if x < e.x + other.width() and x + w > e.x and y < e.y + other.height() and y + h > e.y:
			return false
	return true


## The first free place, scanning rows top to bottom; tries the item turned too. {} when full.
func find_spot(item: Item) -> Dictionary:
	var turns: Array[bool] = [item.rotated]
	if not item.is_square():
		turns.append(not item.rotated)
	for rotated in turns:
		for y in height:
			for x in width:
				if fits(item, x, y, rotated):
					return {"x": x, "y": y, "rotated": rotated}
	return {}


## Tops up matching stacks here with as much of the item as they take (its count goes down by
## what went in; 0 if it all did).
func top_up(item: Item) -> void:
	if not ItemDb.is_stackable(item.id) or not accepts(item):
		return
	for e in entries:
		var other: Item = e.item
		if other.can_stack_with(item) and other.room_in_stack() > 0:
			var moved := mini(other.room_in_stack(), item.count)
			other.count += moved
			item.count -= moved
			if item.count <= 0:
				return


## Merges into matching stacks first, then places what is left. Returns false when it did not
## all fit; the item then keeps only the count that did not fit.
func add(item: Item) -> bool:
	if not accepts(item):
		return false
	top_up(item)
	if item.count <= 0:
		return true
	var spot := find_spot(item)
	if spot.is_empty():
		return false
	return place(item, spot.x, spot.y, spot.rotated)


func place(item: Item, x: int, y: int, rotated: bool) -> bool:
	if has_item(item) or not fits(item, x, y, rotated):
		return false
	item.rotated = rotated
	entries.append({"item": item, "x": x, "y": y})
	return true


## Moves an item already in this grid to another cell, keeping it where it was if it won't fit.
func move(item: Item, x: int, y: int, rotated: bool) -> bool:
	if not has_item(item) or not fits(item, x, y, rotated, item):
		return false
	for e in entries:
		if e.item == item:
			e.x = x
			e.y = y
	item.rotated = rotated
	return true


func remove(item: Item) -> bool:
	for i in entries.size():
		if entries[i].item == item:
			entries.remove_at(i)
			return true
	return false


func has_item(item: Item) -> bool:
	for e in entries:
		if e.item == item:
			return true
	return false


func position_of(item: Item) -> Vector2i:
	for e in entries:
		if e.item == item:
			return Vector2i(e.x, e.y)
	return Vector2i(-1, -1)


func item_at(x: int, y: int) -> Item:
	for e in entries:
		var it: Item = e.item
		if x >= e.x and x < e.x + it.width() and y >= e.y and y < e.y + it.height():
			return it
	return null


func items() -> Array[Item]:
	var out: Array[Item] = []
	for e in entries:
		out.append(e.item)
	return out


func is_empty() -> bool:
	return entries.is_empty()


func clear() -> void:
	entries.clear()


func count(item_id: String, found_only := false) -> int:
	var n := 0
	for e in entries:
		var it: Item = e.item
		if it.id == item_id and (it.found_in_raid or not found_only):
			n += it.count
	return n


## Removes n of an item, from the last-placed stacks first. Takes nothing unless all n are there.
func take(item_id: String, n: int, found_only := false) -> bool:
	if count(item_id, found_only) < n:
		return false
	for i in range(entries.size() - 1, -1, -1):
		if n <= 0:
			break
		var it: Item = entries[i].item
		if it.id != item_id or (found_only and not it.found_in_raid):
			continue
		if it.count > n:
			it.count -= n
			n = 0
		else:
			n -= it.count
			entries.remove_at(i)
	return true


func total_value() -> float:
	var v := 0.0
	for e in entries:
		v += (e.item as Item).value()
	return v


func total_weight() -> float:
	var w := 0.0
	for e in entries:
		w += (e.item as Item).weight()
	return w


## Sorts big items to the top-left, the way you would pack a chest by hand. Never loses an item:
## anything that can't be re-placed goes back where it was.
func tidy() -> void:
	var before := entries.duplicate(true)
	var all := items()
	all.sort_custom(func(a: Item, b: Item) -> bool:
		var area_a := a.width() * a.height()
		var area_b := b.width() * b.height()
		if area_a != area_b:
			return area_a > area_b
		return a.id < b.id)
	entries.clear()
	for it in all:
		it.rotated = false
		if not add(it):
			entries = before
			return


func to_dict() -> Dictionary:
	var list := []
	for e in entries:
		list.append({"item": (e.item as Item).to_dict(), "x": e.x, "y": e.y})
	return {"w": width, "h": height, "only": only, "entries": list}


## Fills this grid from saved data, keeping its own size. Anything unknown or that no longer
## fits is dropped; returns how many were dropped.
func load_from(d: Dictionary) -> int:
	entries.clear()
	var lost := 0
	var strict := holds_gear
	holds_gear = true   # what a save already holds stays where it was put, rules or no
	for raw in SaveRead.array_at(d, "entries"):
		if not raw is Dictionary or not raw.get("item") is Dictionary:
			lost += 1
			continue
		var it := Item.from_dict(raw.item)
		if it == null:
			lost += 1
			continue
		if not place(it, SaveRead.whole_at(raw, "x"), SaveRead.whole_at(raw, "y"), it.rotated) and not add(it):
			lost += 1
	holds_gear = strict
	return lost
