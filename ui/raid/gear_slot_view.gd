class_name GearSlotView
extends ItemSlot
## One thing a fallen man wore (his weapon, helm, coat, leggings, belt or pack), shown like your own
## equipment slots. Drag it off him, or double-click to take it; an empty one takes what fits it.

var container: RaidContainer


func setup(c: RaidContainer, slot_id: String, px := Vector2(82, 82)) -> GearSlotView:
	container = c
	slot = slot_id
	custom_minimum_size = px
	tooltip_text = " "
	return self


func item() -> Item:
	return container.gear.get(slot)


func _accepts(it: Item) -> bool:
	return item() == null and Loadout.slot_for(it) == slot


func _receive(it: Item, source: Object) -> void:
	if source.take_out(it) and not container.put_gear(slot, it):
		source.put_back(it)


func take_out(it: Item) -> bool:
	if item() != it:
		return false
	container.take_gear(slot)
	queue_redraw()
	return true


func put_back(it: Item) -> void:
	container.put_gear(slot, it)
	queue_redraw()
