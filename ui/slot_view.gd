class_name SlotView
extends Control
## One equipment slot (weapon, head, body...). Accepts only items of its kind: the drop
## highlight is green for a fit and red otherwise. An empty slot shows what belongs there.
## Double-click, Ctrl-click or Shift-click asks the owner to take it off and put it away.

signal changed
signal item_context(item: Item, view: SlotView)
signal item_activated(item: Item, view: SlotView)

const ICON := {"weapon": "sword", "shield": "shield", "head": "shield", "body": "shield", "legs": "shield", "belt": "pack", "pack": "pack"}

var loadout: Loadout
var slot := ""
var offer_for: Callable
var _drop := 0   # 0 none, 1 ok, -1 refused


func setup(l: Loadout, slot_id: String, px := Vector2(96, 96)) -> SlotView:
	loadout = l
	slot = slot_id
	custom_minimum_size = px
	tooltip_text = " "
	return self


func item() -> Item:
	return loadout.item_in(slot)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0, 0, 0, 0.35))
	var it := item()
	if it:
		ItemArt.draw_item(self, it, r, false, false, true)
	else:
		Icons.draw(self, ICON.get(slot, "dot"), size * 0.5 - Vector2(0, 6), 30.0, Palette.TEXT_FAINT)
		draw_string(ThemeDB.fallback_font, Vector2(0, size.y - 8), slot.capitalize(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Palette.TEXT_FAINT)
	var border := Palette.BORDER
	if _drop == 1:
		border = Palette.GOOD
	elif _drop == -1:
		border = Palette.BAD
	draw_rect(r, border, false, 2.0)


func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and item()):
		return
	if e.button_index == MOUSE_BUTTON_RIGHT:
		item_context.emit(item(), self)
		accept_event()
	elif e.button_index == MOUSE_BUTTON_LEFT and (e.double_click or e.shift_pressed or e.ctrl_pressed):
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
	if it == null:
		return null
	return ItemArt.tooltip(it, offer_for.call(it) if offer_for.is_valid() else "")


func _get_drag_data(_at: Vector2) -> Variant:
	var it := item()
	if it == null:
		return null
	set_drag_preview(GridView.ItemPreview.new(it, 38))
	return {"item": it, "source": self, "grab": Vector2i.ZERO}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	if not data is Dictionary or not data.get("item") is Item:
		return false
	var ok: bool = loadout.can_equip(data.item, slot) and data.source != self
	_drop = 1 if ok else -1
	queue_redraw()
	return ok


## Dropping onto a full slot swaps: the old item goes back where the new one came from.
func _drop_data(_at: Vector2, data: Variant) -> void:
	_drop = 0
	var it: Item = data.item
	if not data.source.take_out(it):
		return
	var old := loadout.equip(it, slot)
	if old:
		data.source.put_back(old)
	changed.emit()
	if data.source.has_signal("changed"):
		data.source.changed.emit()
	queue_redraw()


func take_out(it: Item) -> bool:
	if item() != it:
		return false
	loadout.unequip(slot)
	queue_redraw()
	return true


func put_back(it: Item) -> void:
	loadout.equip(it, slot)
	queue_redraw()
