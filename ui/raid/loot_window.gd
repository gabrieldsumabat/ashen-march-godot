class_name LootWindow
extends Control
## Searching a container (or checking your own kit with Tab). The container's grid on the left,
## your belt, pack and pouch on the right. Drag items across, double-click to send one across,
## "Take all" to empty it. Right-click your own food or medicine to use it.

signal closed(container: RaidContainer)
signal used(result: Dictionary)

var container: RaidContainer
var loadout: Loadout
var wanted := {}
var vitals: Vitals
var _box: HBoxContainer
var _title: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var p := UiKit.panel(Palette.PANEL, Palette.BORDER)
	center.add_child(p)
	var v := UiKit.vbox(10)
	p.add_child(v)
	_title = UiKit.label("", 20, Palette.EMBER)
	v.add_child(_title)
	_box = UiKit.hbox(24)
	v.add_child(_box)
	v.add_child(UiKit.label("Drag to move · Double-click: send across · Right-click your food or medicine: use it · E / Tab / Esc: close", 12, Palette.TEXT_FAINT))


func open(c: RaidContainer, l: Loadout, wanted_ids: Dictionary, raid_vitals: Vitals) -> void:
	container = c
	loadout = l
	wanted = wanted_ids
	vitals = raid_vitals
	visible = true
	_build()


func close() -> void:
	if not visible:
		return
	visible = false
	var c := container
	container = null
	closed.emit(c)


func _build() -> void:
	UiKit.clear(_box)
	_title.text = container.label if container else "Your kit"
	if container:
		var left := UiKit.vbox(6)
		var head := UiKit.hbox(8)
		head.add_child(UiKit.label(container.label, 16, Palette.CONTAINER.unsearched))
		head.add_child(UiKit.spacer())
		var all := UiKit.button("Take all", Palette.GOOD, 14)
		all.pressed.connect(_take_all)
		head.add_child(all)
		left.add_child(head)
		left.add_child(_view(container.grid))
		if container.grid.is_empty():
			left.add_child(UiKit.label("Nothing left.", 13, Palette.TEXT_FAINT))
		_box.add_child(left)
	var right := UiKit.vbox(8)
	var belt := loadout.item_in("belt")
	var pack := loadout.item_in("pack")
	if belt:
		right.add_child(UiKit.label("Belt", 13, Palette.TEXT_DIM))
		right.add_child(_view(belt.contents))
	if pack:
		right.add_child(UiKit.label("Pack", 13, Palette.TEXT_DIM))
		right.add_child(_view(pack.contents))
	if belt == null and pack == null:
		right.add_child(UiKit.label("You have nothing to carry things in.", 13, Palette.BAD))
	right.add_child(UiKit.label("Secure pouch: kept if you fall", 13, Palette.GOLD))
	right.add_child(_view(loadout.pouch))
	right.add_child(UiKit.label("Carrying %.1f kg" % loadout.total_weight(), 12, Palette.TEXT_DIM))
	_box.add_child(right)


func _view(g: ItemGrid) -> GridView:
	var gv := GridView.new().setup(g, 40)
	gv.wanted = wanted
	gv.changed.connect(_build)
	gv.item_activated.connect(_send_across)
	gv.item_context.connect(_use)
	return gv


func _send_across(it: Item, v: GridView) -> void:
	if container and v.grid == container.grid:
		if container.grid.remove(it) and not loadout.add_carried(it):
			container.grid.add(it)
	elif container:
		if v.grid.remove(it) and not container.grid.add(it):
			v.grid.add(it)
	_build()


func _take_all() -> void:
	for it in container.grid.items():
		if container.grid.remove(it) and not loadout.add_carried(it):
			container.grid.add(it)
	_build()


func _use(it: Item, v: GridView) -> void:
	if container and v.grid == container.grid:
		return
	if not ItemUse.can_use(it):
		return
	var res := ItemUse.use(it, vitals)
	if res.used_up:
		v.grid.remove(it)
	used.emit(res)
	_build()
