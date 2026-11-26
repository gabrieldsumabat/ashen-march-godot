class_name GearSlotView
extends Control
## One thing a fallen man wore (his weapon, helm, coat, leggings, belt or pack), shown like your
## own equipment slots. Drag it off him, or double-click to take it.

signal changed
signal item_activated(item: Item, view: GearSlotView)

var container: RaidContainer
var slot := ""
var _drop := 0


func setup(c: RaidContainer, slot_id: String, px := Vector2(82, 82)) -> GearSlotView:
	container = c
	slot = slot_id
	custom_minimum_size = px
	tooltip_text = " "
	return self


func item() -> Item:
	return container.gear.get(slot)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0, 0, 0, 0.35))
	var it := item()
	if it:
		ItemArt.draw_item(self, it, r, false, false, true)
	else:
		draw_string(ThemeDB.fallback_font, Vector2(0, size.y * 0.5 + 4), slot.capitalize(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Palette.TEXT_FAINT)
	var border := Palette.BORDER
	if _drop == 1:
		border = Palette.GOOD
	elif _drop == -1:
		border = Palette.BAD
	draw_rect(r, border, false, 2.0)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and (e.double_click or e.shift_pressed or e.ctrl_pressed) and item():
		item_activated.emit(item(), self)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		_drop = 0
		queue_redraw()


## A new tooltip whenever what is in the slot changes (none when it is empty).
func _get_tooltip(_at: Vector2) -> String:
	var it := item()
	return "" if it == null else str(it.get_instance_id())


func _make_custom_tooltip(_for_text: String) -> Object:
	var it := item()
	return ItemArt.tooltip(it) if it else null


func _get_drag_data(_at: Vector2) -> Variant:
	var it := item()
	if it == null:
		return null
	var preview := GridView.ItemPreview.new(it, 38)
	set_drag_preview(preview)
	return {"item": it, "source": self, "grab": Vector2i.ZERO, "preview": preview}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	if not data is Dictionary or not data.get("item") is Item:
		return false
	var ok: bool = data.source != self and item() == null and Loadout.slot_for(data.item) == slot
	_drop = 1 if ok else -1
	queue_redraw()
	return ok


func _drop_data(_at: Vector2, data: Variant) -> void:
	_drop = 0
	var it: Item = data.item
	if data.source.take_out(it) and not container.put_gear(slot, it):
		data.source.put_back(it)
	changed.emit()
	if data.source.has_signal("changed"):
		data.source.changed.emit()
	queue_redraw()


func take_out(it: Item) -> bool:
	if item() != it:
		return false
	container.take_gear(slot)
	queue_redraw()
	return true


func put_back(it: Item) -> void:
	container.put_gear(slot, it)
	queue_redraw()
