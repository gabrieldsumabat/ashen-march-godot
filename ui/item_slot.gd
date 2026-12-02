class_name ItemSlot
extends Control
## A slot that holds one thing (your equipment, or what a fallen man wore): it draws what is in it,
## or what belongs there; it drags it out and takes a drop, the highlight green for a fit and red
## otherwise. Double-click, Ctrl-click or Shift-click asks the owner to move it across; right-click
## asks for the item's menu. What it holds and what fits it are the slot kind's own (SlotView,
## GearSlotView).

## What an empty slot shows the shape of: a thing whose icon it borrows (ItemPictures.icon), or
## failing that a mark of Icons.
const BELONGS := {"head": "kettle_helm", "body": "mail_hauberk", "legs": "plate_greaves", "belt": "leather_belt", "pack": "rucksack"}
const MARK := {"weapon": "sword", "shield": "shield"}

signal changed
signal item_context(item: Item, view: ItemSlot)
signal item_activated(item: Item, view: ItemSlot)

var slot := ""
var offer_for: Callable   # item -> String shown in the tooltip ("" for none)
var _drop := 0            # 0 none, 1 it fits, -1 it does not


func item() -> Item:
	return null


## Whether a dragged item may come into this slot.
func _accepts(_it: Item) -> bool:
	return false


## Puts a dragged item here, taken from source (which takes back whatever cannot stay).
func _receive(_it: Item, _source: Object) -> void:
	pass


## Takes the item out of the slot. False if it is not the one in it.
func take_out(_it: Item) -> bool:
	return false


func put_back(_it: Item) -> void:
	pass


## What an empty slot shows: the faint shape of what belongs in it, and its name under that. The
## same for your own slots and for a fallen man's.
func _draw_empty() -> void:
	var across := minf(size.x, size.y - 16.0) * 0.6
	var middle := Vector2(size.x * 0.5, (size.y - 14.0) * 0.5)
	var shape := ItemPictures.icon(str(BELONGS.get(slot, "")))
	if shape:
		draw_texture_rect(shape, Rect2(middle - Vector2.ONE * across * 0.5, Vector2.ONE * across), false, Color(Palette.TEXT_FAINT, 0.5))
	else:
		Icons.draw(self, str(MARK.get(slot, "dot")), middle, across * 0.8, Color(Palette.TEXT_FAINT, 0.6))
	draw_string(ThemeDB.fallback_font, Vector2(0, size.y - 7), slot.capitalize(), HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.FINE, Palette.TEXT_FAINT)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	UiKit.rounded(self, r, Color(0.05, 0.04, 0.03, 0.55), UiKit.SMALL + 2.0)
	var it := item()
	if it:
		ItemArt.draw_item(self, it, r, false, false, true)
	else:
		_draw_empty()
	UiKit.rounded(self, r, Color.TRANSPARENT, UiKit.SMALL + 2.0, Palette.GOOD if _drop == 1 else (Palette.BAD if _drop == -1 else Palette.BORDER), 2.0)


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
	var preview := GridView.ItemPreview.new(it, 38)
	set_drag_preview(preview)
	return {"item": it, "source": self, "grab": Vector2i.ZERO, "preview": preview}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	if not data is Dictionary or not data.get("item") is Item:
		return false
	var ok: bool = data.source != self and _accepts(data.item)
	_drop = 1 if ok else -1
	queue_redraw()
	return ok


func _drop_data(_at: Vector2, data: Variant) -> void:
	_drop = 0
	_receive(data.item, data.source)
	changed.emit()
	if data.source.has_signal("changed"):
		data.source.changed.emit()
	queue_redraw()
