class_name InventoryScreen
extends Control
## Your kit and what you are searching, on one screen, in the Tarkov manner:
##   left    you: the body in its seven parts and what is wrong with it, your equipment slots,
##           what you carry and what it is worth
##   middle  your belt, pack and secure pouch
##   right   the chest or the body you are searching; a body shows all he wore, in his slots,
##           what is in his belt and pack, and his pockets
## Drag between any of them (R turns what you drag). Double-click sends a thing across.
## Right-click your own food or medicine to use it. R takes everything. Tab, Esc, E or F close.

signal closed(container: RaidContainer)
signal used(result: Dictionary)

const CELL := 40

var container: RaidContainer
var loadout: Loadout
var wanted := {}
var vitals: Vitals
var body: Body
var _cols: HBoxContainer
var _title: Label
var _you: VBoxContainer
var _figure: FigurePanel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.02, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var v := UiKit.vbox(12)
	margin.add_child(v)
	var head := UiKit.hbox(12)
	_title = UiKit.label("", 22, Palette.EMBER)
	head.add_child(_title)
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.label("Drag to move · R turns what you drag, or takes all · Double-click: send across · Right-click: use · Tab / Esc: close", 13, Palette.TEXT_FAINT))
	v.add_child(head)
	_cols = UiKit.hbox(22)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_cols)


func open(c: RaidContainer, l: Loadout, wanted_ids: Dictionary, raid_vitals: Vitals, raid_body: Body) -> void:
	container = c
	loadout = l
	wanted = wanted_ids
	vitals = raid_vitals
	body = raid_body
	visible = true
	_build()


func close() -> void:
	if not visible:
		return
	visible = false
	var c := container
	container = null
	closed.emit(c)


func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("take_all"):
		var data: Variant = get_viewport().gui_get_drag_data()
		if get_viewport().gui_is_dragging() and data is Dictionary:
			_turn_drag(data)
		elif container:
			take_all()
		get_viewport().set_input_as_handled()


func _turn_drag(data: Dictionary) -> void:
	var it: Item = data.item
	if it.is_square():
		return
	data.turn = not data.get("turn", false)
	var preview: Variant = data.get("preview")
	if preview is GridView.ItemPreview:
		(preview as GridView.ItemPreview).set_turned(data.turn)


# ------------------------------------------------------------------ building

func _build() -> void:
	UiKit.clear(_cols)
	_title.text = container.label if container else "Your kit"
	_cols.add_child(_column_you())
	_cols.add_child(_column_carried())
	if container:
		_cols.add_child(_column_target())


func _section(text: String, col := Palette.TEXT_DIM) -> Label:
	return UiKit.label(text, 14, col)


func _column_you() -> Control:
	var p := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var v := UiKit.vbox(10)
	p.add_child(v)
	v.add_child(_section("You", Palette.EMBER))
	_figure = FigurePanel.new()
	_figure.body = body
	v.add_child(_figure)
	v.add_child(_section("Equipment"))
	var slots := GridContainer.new()
	slots.columns = 3
	slots.add_theme_constant_override("h_separation", 6)
	slots.add_theme_constant_override("v_separation", 6)
	for slot in Loadout.SLOTS:
		var cell := UiKit.vbox(2)
		cell.add_child(UiKit.label(slot.capitalize(), 11, Palette.TEXT_FAINT))
		var sv := SlotView.new().setup(loadout, slot, Vector2(96, 86))
		sv.changed.connect(_build)
		cell.add_child(sv)
		slots.add_child(cell)
	v.add_child(slots)
	v.add_child(UiKit.label("Carrying %.1f kg · %d silver at risk" % [loadout.total_weight(), roundi(_at_risk())], 13, Palette.TEXT_DIM))
	return p


func _at_risk() -> float:
	var n := 0.0
	for slot in Loadout.SLOTS:
		var it := loadout.item_in(slot)
		if it:
			n += it.value()
	return n


func _column_carried() -> Control:
	var p := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var v := UiKit.vbox(8)
	p.add_child(v)
	v.add_child(_section("Carried", Palette.EMBER))
	var belt := loadout.item_in("belt")
	var pack := loadout.item_in("pack")
	if belt:
		v.add_child(_section(belt.display_name()))
		v.add_child(_view(belt.contents, true))
	if pack:
		v.add_child(_section(pack.display_name()))
		v.add_child(_view(pack.contents, true))
	if belt == null and pack == null:
		v.add_child(UiKit.label("You have nothing to carry things in.", 13, Palette.BAD))
	v.add_child(_section("Secure pouch: kept if you fall", Palette.GOLD))
	v.add_child(_view(loadout.pouch, true))
	return p


func _column_target() -> Control:
	var p := UiKit.panel(Palette.PANEL, Palette.CONTAINER.body if container.kind == "body" else Palette.BORDER)
	var v := UiKit.vbox(8)
	p.add_child(v)
	var head := UiKit.hbox(10)
	head.add_child(_section(container.label, Palette.CONTAINER.body if container.kind == "body" else Palette.CONTAINER.unsearched))
	head.add_child(UiKit.spacer())
	var all := UiKit.button("Take all (R)", Palette.GOOD, 14)
	all.pressed.connect(take_all)
	head.add_child(all)
	v.add_child(head)
	if container.kind == "body":
		v.add_child(_section("What he wore"))
		var slots := GridContainer.new()
		slots.columns = 3
		slots.add_theme_constant_override("h_separation", 6)
		slots.add_theme_constant_override("v_separation", 6)
		for slot in Loadout.SLOTS:
			var cell := UiKit.vbox(2)
			cell.add_child(UiKit.label(slot.capitalize(), 11, Palette.TEXT_FAINT))
			var gs := GearSlotView.new().setup(container, slot, Vector2(96, 86))
			gs.changed.connect(_build)
			gs.item_activated.connect(_take_gear)
			cell.add_child(gs)
			slots.add_child(cell)
		v.add_child(slots)
		for slot in ["belt", "pack"]:
			var worn: Item = container.gear.get(slot)
			if worn and worn.contents:
				v.add_child(_section("In his %s" % worn.display_name().to_lower()))
				v.add_child(_view(worn.contents, false))
		v.add_child(_section("His pockets"))
	v.add_child(_view(container.grid, false))
	if container.is_empty():
		v.add_child(UiKit.label("Nothing left.", 13, Palette.TEXT_FAINT))
	return p


## mine: one of your own grids (double-click sends to the target; right-click uses).
func _view(g: ItemGrid, mine: bool) -> GridView:
	var gv := GridView.new().setup(g, CELL)
	gv.wanted = wanted
	gv.changed.connect(_build)
	gv.item_activated.connect(_send_across.bind(mine))
	if mine:
		gv.item_context.connect(_use)
	return gv


# ------------------------------------------------------------------ moving and using

func _send_across(it: Item, v: GridView, mine: bool) -> void:
	if mine:
		if container and v.grid.remove(it) and not container.grid.add(it):
			v.grid.add(it)
	elif v.grid.remove(it) and not _take(it):
		v.grid.add(it)
	_build()


## Onto you if a slot is free for it, otherwise into what you carry.
func _take(it: Item) -> bool:
	var slot := Loadout.slot_for(it)
	if slot != "" and loadout.item_in(slot) == null and loadout.can_equip(it, slot):
		loadout.equip(it, slot)
		return true
	return loadout.add_carried(it)


func _take_gear(it: Item, view: GearSlotView) -> void:
	container.take_gear(view.slot)
	if not _take(it):
		container.put_gear(view.slot, it)
	_build()


func take_all() -> void:
	if container == null:
		return
	for slot in Loadout.SLOTS:
		var worn: Item = container.gear.get(slot)
		if worn == null:
			continue
		if worn.contents:
			for it in worn.contents.items():
				if worn.contents.remove(it) and not loadout.add_carried(it):
					worn.contents.add(it)
		container.take_gear(slot)
		if not _take(worn):
			container.put_gear(slot, worn)
	for it in container.grid.items():
		if container.grid.remove(it) and not loadout.add_carried(it):
			container.grid.add(it)
	_build()


func _use(it: Item, v: GridView) -> void:
	if not ItemUse.can_use(it):
		return
	var res := ItemUse.use(it, vitals, body, loadout.item_in("weapon"))
	if res.ok and res.used_up:
		v.grid.remove(it)
	used.emit(res)
	_build()


## The body, drawn large with each part's health and what is wrong.
class FigurePanel:
	extends Control
	var body: Body

	func _init() -> void:
		custom_minimum_size = Vector2(300, 196)

	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if body == null:
			return
		BodyFigure.draw_figure(self, body, Vector2(4, 0), 1.35, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
		BodyFigure.draw_numbers(self, body, Vector2(112, 14), 13)
		var y := 150.0
		for s in BodyFigure.states(body):
			draw_string(ThemeDB.fallback_font, Vector2(112, y), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, s[1])
			y += 18.0
