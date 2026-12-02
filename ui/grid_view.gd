class_name GridView
extends Control
## Shows an ItemGrid and lets items be dragged between grids and equipment slots (R turns what
## you drag: the "turn" in the drag data). The drop
## highlight is green where the item fits and red where it doesn't. Double-click, Ctrl-click or
## Shift-click asks the owner to send the item somewhere sensible (as in the browser version);
## right-click asks for its actions.

signal item_activated(item: Item, view: GridView)
signal item_context(item: Item, view: GridView)
signal changed

const CELL := 38

var grid: ItemGrid
var cell := CELL
var wanted: Dictionary = {}          # item ids a quest wants: drawn with a star
var offer_for: Callable              # item -> String shown in the tooltip ("" for none)
var _hover: Item = null
var _drop := {}                      # {"rect": Rect2, "ok": bool} while dragging over us


func setup(g: ItemGrid, cell_px := CELL) -> GridView:
	grid = g
	cell = cell_px
	custom_minimum_size = Vector2(g.width * cell, g.height * cell)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN   # a tray is as wide as its cells, never stretched to its column:
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN     # stretched, it showed room where nothing can be put
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = " "
	return self


func _draw() -> void:
	# a tray lined with dark cloth: where the cells meet is a faint stitch, not a box round each
	var tray := Vector2(grid.width * cell, grid.height * cell)
	UiKit.rounded(self, Rect2(Vector2.ZERO, tray), Color(0.05, 0.04, 0.03, 0.55), UiKit.SMALL, Palette.BORDER.darkened(0.3), 1.0)
	var stitch := Color(Palette.BORDER, 0.4)
	for x in range(1, grid.width):
		draw_dashed_line(Vector2(x * cell, 4), Vector2(x * cell, tray.y - 4), stitch, 1.0, 3.0)
	for y in range(1, grid.height):
		draw_dashed_line(Vector2(4, y * cell), Vector2(tray.x - 4, y * cell), stitch, 1.0, 3.0)
	for e in grid.entries:
		var it: Item = e.item
		ItemArt.draw_item(self, it, _rect_of(it, e.x, e.y), wanted.has(it.id), it == _hover)
	if not _drop.is_empty():
		var col: Color = Palette.GOOD if _drop.ok else Palette.BAD
		UiKit.rounded(self, _drop.rect, Color(col, 0.25), UiKit.SMALL, col, 2.0)


func _rect_of(it: Item, x: int, y: int) -> Rect2:
	return Rect2(x * cell, y * cell, it.width() * cell, it.height() * cell)


func _cell_at(at: Vector2) -> Vector2i:
	return Vector2i(int(at.x / cell), int(at.y / cell))


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var c := _cell_at(e.position)
		var h := grid.item_at(c.x, c.y)
		if h != _hover:
			_hover = h
			queue_redraw()
	elif e is InputEventMouseButton and e.pressed:
		var c := _cell_at(e.position)
		var it := grid.item_at(c.x, c.y)
		if it == null:
			return
		if e.button_index == MOUSE_BUTTON_RIGHT:
			item_context.emit(it, self)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_LEFT and (e.double_click or e.shift_pressed or e.ctrl_pressed):
			item_activated.emit(it, self)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = null
		queue_redraw()
	elif what == NOTIFICATION_DRAG_END:
		_drop = {}
		queue_redraw()


## The tooltip follows the item under the mouse: Godot makes a new tooltip only when this text
## changes, so it names the item (none over an empty cell).
func _get_tooltip(at: Vector2) -> String:
	var c := _cell_at(at)
	var it := grid.item_at(c.x, c.y)
	return "" if it == null else str(it.get_instance_id())


func _make_custom_tooltip(for_text: String) -> Object:
	var it := instance_from_id(int(for_text)) as Item if for_text.is_valid_int() else null
	if it == null:
		return null
	return ItemArt.tooltip(it, offer_for.call(it) if offer_for.is_valid() else "")


# ------------------------------------------------------------------ drag and drop

func _get_drag_data(at: Vector2) -> Variant:
	var c := _cell_at(at)
	var it := grid.item_at(c.x, c.y)
	if it == null:
		return null
	var origin := grid.position_of(it)
	var preview := ItemPreview.new(it, cell)
	set_drag_preview(preview)
	return {"item": it, "source": self, "grab": c - origin, "preview": preview}


func _can_drop_data(at: Vector2, data: Variant) -> bool:
	if not data is Dictionary or not data.get("item") is Item:
		return false
	var it: Item = data.item
	var spot := _spot_for(at, data)
	_drop = {"rect": Rect2(spot.x * cell, spot.y * cell, (it.height() if spot.rotated != it.rotated else it.width()) * cell,
		(it.width() if spot.rotated != it.rotated else it.height()) * cell), "ok": spot.ok}
	queue_redraw()
	return spot.ok


func _drop_data(at: Vector2, data: Variant) -> void:
	var it: Item = data.item
	var spot := _spot_for(at, data)
	_drop = {}
	if not spot.ok:
		return
	var target := grid.item_at(spot.x, spot.y)
	if spot.merge and target:
		var moved := mini(target.room_in_stack(), it.count)
		if moved == it.count:
			data.source.take_out(it)
		else:
			it.count -= moved
		target.count += moved
	elif data.source == self:
		grid.move(it, spot.x, spot.y, spot.rotated)
	elif data.source.take_out(it):
		if not grid.place(it, spot.x, spot.y, spot.rotated):
			data.source.put_back(it)
	changed.emit()
	if data.source != self and data.source.has_signal("changed"):
		data.source.changed.emit()
	queue_redraw()


## Where a dragged item would land: its grabbed cell under the mouse; turned if only that fits;
## or onto a matching stack with room.
func _spot_for(at: Vector2, data: Dictionary) -> Dictionary:
	var it: Item = data.item
	var under := _cell_at(at)
	var target := grid.item_at(under.x, under.y)
	if target and target != it and target.can_stack_with(it) and target.room_in_stack() > 0:
		var p := grid.position_of(target)
		return {"x": p.x, "y": p.y, "rotated": target.rotated, "ok": true, "merge": true}
	var grab: Vector2i = data.get("grab", Vector2i.ZERO)
	var origin := under - grab
	var ignore: Item = it if data.source == self else null
	var preferred: bool = it.rotated != bool(data.get("turn", false))
	for rotated in [preferred, not preferred]:
		if rotated != it.rotated and it.is_square():
			continue
		if grid.fits(it, origin.x, origin.y, rotated, ignore):
			return {"x": origin.x, "y": origin.y, "rotated": rotated, "ok": true, "merge": false}
	return {"x": origin.x, "y": origin.y, "rotated": preferred, "ok": false, "merge": false}


## Drag sources implement take_out (remove the item, true if it was there) and put_back.
func take_out(it: Item) -> bool:
	var ok := grid.remove(it)
	queue_redraw()
	return ok


func put_back(it: Item) -> void:
	grid.add(it)
	queue_redraw()


func refresh() -> void:
	custom_minimum_size = Vector2(grid.width * cell, grid.height * cell)
	queue_redraw()


class ItemPreview:
	extends Control
	var item: Item
	var cell := 38
	var turned := false

	func _init(it: Item, cell_px: int) -> void:
		item = it
		cell = cell_px
		size = Vector2(it.width() * cell, it.height() * cell)
		modulate.a = 0.85

	## R while dragging: the thing turns in your hand before you set it down.
	func set_turned(t: bool) -> void:
		turned = t
		size = Vector2(item.height() * cell, item.width() * cell) if turned else Vector2(item.width() * cell, item.height() * cell)
		queue_redraw()

	func _draw() -> void:
		ItemArt.draw_item(self, item, Rect2(Vector2.ZERO, size), false, false, false, turned)
