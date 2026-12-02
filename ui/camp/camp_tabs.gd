class_name CampTabs
extends HBoxContainer
## The row of tabs along the top of the camp's right side, each with its picture (CampPictures) and
## name; green when something in it is waiting on you.

## [id, label, picture]
const TABS := [["today", "Today", "today"], ["market", "Market", "traders"], ["quests", "Quests", "quests"], ["build", "Build", "works"],
	["chronicle", "Chronicle", "chronicle"], ["you", "You", "you"], ["raid", "Go up", "raid"]]
const HEIGHT := 44.0
const PICTURE := 22

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", UiSpace.TIGHT)


func rebuild() -> void:
	UiKit.clear(self)
	var tab := screen.tab
	var ready_quests := 0
	for q in camp.quests.all_quests():
		if camp.quests.state(q, camp) == "ready":
			ready_quests += 1
	var ready_now := CampAgenda.ready_now(camp).size()
	var points := camp.progress.points_free()
	for t in TABS:
		var id: String = t[0]
		var label: String = t[1]
		var waiting := false
		if id == "today" and ready_now > 0:
			label += " (%d)" % ready_now
			waiting = true
		if id == "quests" and ready_quests > 0:
			label += " (%d)" % ready_quests
			waiting = true
		if id == "you":
			label = "Level %d" % camp.progress.level + (" (+%d)" % points if points > 0 else "")
			waiting = points > 0
		var accent: Color = Palette.EMBER if tab == id else (Palette.GOOD if waiting else Palette.BORDER)
		add_child(_tab_button(id, label, str(t[2]), accent, tab == id))


func _tab_button(id: String, label: String, picture: String, accent: Color, shown: bool) -> Button:
	var b := UiKit.button("", accent, TextSize.BODY)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = HEIGHT
	var inner := UiKit.hbox(UiSpace.TIGHT)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := CampPictures.Picture.new(picture, PICTURE)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inner.add_child(pic)
	var name_label := UiKit.label(label, TextSize.SMALL, Palette.TEXT if shown else Palette.TEXT_DIM)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(name_label)
	b.add_child(inner)
	b.pressed.connect(func() -> void:
		screen.tab = id
		screen.toast("")
		screen.refresh())
	return b
