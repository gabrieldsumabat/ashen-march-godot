class_name SlotView
extends ItemSlot
## One of your equipment slots (weapon, shield, head, body...): it takes only items of its kind, and
## dropping onto a full slot swaps, the old item going back where the new one came from. An empty
## slot shows what belongs there.

var loadout: Loadout


func setup(l: Loadout, slot_id: String, px := Vector2(96, 96)) -> SlotView:
	loadout = l
	slot = slot_id
	custom_minimum_size = px
	tooltip_text = " "
	return self


func item() -> Item:
	return loadout.item_in(slot)


func _accepts(it: Item) -> bool:
	return loadout.can_equip(it, slot)


func _receive(it: Item, source: Object) -> void:
	if not source.take_out(it):
		return
	var old := loadout.equip(it, slot)
	if old:
		source.put_back(old)


func take_out(it: Item) -> bool:
	if item() != it:
		return false
	loadout.unequip(slot)
	queue_redraw()
	return true


func put_back(it: Item) -> void:
	loadout.equip(it, slot)
	queue_redraw()
