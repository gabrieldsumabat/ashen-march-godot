class_name InventoryScreen
extends Control
## Your kit and what you are searching, on one screen, in the Tarkov manner:
##   left    you: the body in its seven parts and what is wrong with it, your equipment slots,
##           what you carry and what it is worth
##   middle  your belt, pack and secure pouch
##   right   the chest or the body you are searching; a body shows all he wore, in his slots,
##           what is in his belt and pack, and his pockets
## Drag between any of them (R turns what you drag). Double-click sends a thing across.
## Right-click anything for what you can do with it: eat, drink or use it (from what you search too),
## or move it across. R takes everything. Tab, Esc, E or F close.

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
var _changes_seen := -1   # the container's changes when last built: a party stripping it changes it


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
	var v := UiKit.vbox(UiSpace.WIDE)
	margin.add_child(v)
	var head := UiKit.hbox(UiSpace.WIDE)
	_title = UiKit.label("", TextSize.LARGE, Palette.GILT)
	head.add_child(_title)
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.label("Drag to move · R turns what you drag, or takes all · Double-click: send across · Right-click: eat, drink, use or move · Tab / Esc: close", TextSize.SMALL, Palette.TEXT_FAINT))
	v.add_child(head)
	_cols = UiKit.hbox(UiSpace.SPREAD)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_cols)


func open(c: RaidContainer, l: Loadout, wanted_ids: Dictionary, raid_vitals: Vitals, raid_body: Body) -> void:
	ItemArt.wearing = l
	ItemArt.works = null
	container = c
	loadout = l
	wanted = wanted_ids
	vitals = raid_vitals
	body = raid_body
	visible = true
	_changes_seen = c.changes if c else -1
	_build()


## Someone else is taking from what you have open (a party stripping a body): it is shown as it is.
func _process(_dt: float) -> void:
	if visible and container and container.changes != _changes_seen:
		_changes_seen = container.changes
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
	return UiKit.label(text, TextSize.COMPACT, col)


func _column_you() -> Control:
	var p := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var v := UiKit.vbox(UiSpace.ROOMY)
	p.add_child(v)
	v.add_child(UiKit.title("You", TextSize.LEAD))
	v.add_child(YouPanel.new(body, func(slot: String, px: Vector2) -> Control:
		var view := SlotView.new().setup(loadout, slot, px)
		view.changed.connect(_build)
		view.item_activated.connect(_slot_across)
		return view))
	v.add_child(UiKit.heading("How you stand", TextSize.LEAD))
	v.add_child(ReadyList.new(ReadyCheck.of(loadout, body)))
	return p


func _column_carried() -> Control:
	var p := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var v := UiKit.vbox(UiSpace.GAP)
	p.add_child(v)
	v.add_child(UiKit.title("Carried", TextSize.LEAD))
	var belt := loadout.item_in("belt")
	var pack := loadout.item_in("pack")
	if belt:
		v.add_child(_section(belt.display_name()))
		v.add_child(_view(belt.contents, true))
	if pack:
		v.add_child(_section(pack.display_name()))
		v.add_child(_view(pack.contents, true))
	for c in loadout.cases():
		v.add_child(_section(KitTab.case_title(c), Palette.COLD))
		v.add_child(_view(c.contents, true))
	if belt == null and pack == null:
		v.add_child(UiKit.label("You have nothing to carry things in.", TextSize.SMALL, Palette.BAD))
	v.add_child(_section("Secure pouch: kept if you fall", Palette.GOLD))
	v.add_child(_view(loadout.pouch, true))
	return p


func _column_target() -> Control:
	var p := UiKit.panel(Palette.PANEL, Palette.CONTAINER.body if container.kind == "body" else Palette.BORDER)
	var v := UiKit.vbox(UiSpace.GAP)
	p.add_child(v)
	var head := UiKit.hbox(UiSpace.ROOMY)
	head.add_child(_section(container.label, Palette.CONTAINER.body if container.kind == "body" else Palette.CONTAINER.unsearched))
	head.add_child(UiKit.spacer())
	var all := UiKit.button("Take what he carried (R)" if container.kind == "body" else "Take all (R)", Palette.GOOD, TextSize.COMPACT)
	all.tooltip_text = "Everything loose: what is in his belt, his pack and his pockets. What he wears stays on him: drag it off, or double-click it."
	all.pressed.connect(take_all)
	head.add_child(all)
	v.add_child(head)
	if container.kind == "body":
		v.add_child(_section("What he wore"))
		v.add_child(YouPanel.doll(func(slot: String, px: Vector2) -> Control:
			var view := GearSlotView.new().setup(container, slot, px)
			view.changed.connect(_build)
			view.item_activated.connect(_take_gear)
			return view))
		for slot in ["belt", "pack"]:
			var worn: Item = container.gear.get(slot)
			if worn and worn.contents:
				v.add_child(_section("In his %s" % worn.display_name().to_lower()))
				v.add_child(_view(worn.contents, false))
		v.add_child(_section("His pockets"))
	v.add_child(_view(container.grid, false))
	if container.is_empty():
		v.add_child(UiKit.label("Nothing left.", TextSize.SMALL, Palette.TEXT_FAINT))
	return p


## mine: one of your own grids (double-click sends across; right-click opens what you can do).
func _view(g: ItemGrid, mine: bool) -> GridView:
	var gv := GridView.new().setup(g, CELL)
	gv.wanted = wanted
	gv.changed.connect(_build)
	gv.item_activated.connect(_send_across.bind(mine))
	gv.item_context.connect(_menu.bind(mine))
	return gv


## Right-click: eat, drink or use it (greyed with why, if not now), or move it across.
func _menu(it: Item, v: GridView, mine: bool) -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	var actions: Array[Callable] = []
	var verb := ItemUse.verb(it)
	if verb != "":
		var why := ItemUse.problem(it, body, loadout.item_in("weapon"))
		menu.add_item(verb if why == "" else "%s: %s" % [verb, why])
		menu.set_item_disabled(actions.size(), why != "")
		actions.append(func() -> void: _use(it, v))
	if container:
		menu.add_item("Move it across" if mine else "Take it")
		actions.append(func() -> void: _send_across(it, v, mine))
	if actions.is_empty():
		menu.queue_free()
		return
	menu.id_pressed.connect(func(i: int) -> void: actions[i].call())
	menu.popup_hide.connect(menu.queue_free)
	menu.position = Vector2i(get_global_mouse_position())
	menu.popup()


# ------------------------------------------------------------------ moving and using

func _send_across(it: Item, v: GridView, mine: bool) -> void:
	if mine:
		if container and v.grid.remove(it) and not container.grid.add(it):
			v.grid.add(it)
	elif v.grid.remove(it) and not loadout.pick_up(it):
		v.grid.add(it)
	_build()


## Something you wear, into what you are searching (as in the browser version).
func _slot_across(it: Item, view: SlotView) -> void:
	if container == null or (it.contents and not it.contents.is_empty()):
		return
	if container.grid.add(it):
		loadout.unequip(view.slot)
	_build()


func _take_gear(it: Item, view: GearSlotView) -> void:
	container.take_gear(view.slot)
	if not loadout.pick_up(it):
		container.put_gear(view.slot, it)
	_build()


## Takes everything loose, as far as you have room for it: what is in a fallen man's belt and
## pack, and what is in his pockets or in the thing searched. What he wears and holds (his
## weapon, his armour, the belt and the pack themselves) stays on him to be taken piece by piece:
## "the grab all should not take equipment just belt and pack" (the user, 2026-12-01).
func take_all() -> void:
	if container == null:
		return
	for slot in ["belt", "pack"]:
		var worn: Item = container.gear.get(slot)
		if worn == null or worn.contents == null:
			continue
		for it in worn.contents.items():
			if worn.contents.remove(it) and not loadout.add_carried(it):
				worn.contents.add(it)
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

