class_name SlotView
extends ItemSlot
## One of your equipment slots (weapon, shield, head, body...): it takes only items of its kind, and
## dropping onto a full slot swaps, the old item going back where the new one came from. An empty
## slot shows what belongs there.

const ICON := {"weapon": "sword", "shield": "shield", "head": "shield", "body": "shield", "legs": "shield", "belt": "pack", "pack": "pack"}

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


func _draw_empty() -> void:
	Icons.draw(self, ICON.get(slot, "dot"), size * 0.5 - Vector2(0, 6), 30.0, Palette.TEXT_FAINT)
	draw_string(ThemeDB.fallback_font, Vector2(0, size.y - 8), slot.capitalize(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Palette.TEXT_FAINT)
