class_name YouPanel
extends VBoxContainer
## Yourself, on two leaves you turn between: Equipment first, then Health. The user (2026-12-01):
## "the equipment icons to be like tarkov and represent where they would go on a person, make it
## a toggle between health and equipment with the equipment showing on the first tab and health
## on the second".
##
## Equipment is a man's outline with a slot where each thing is worn or held: his helm over his
## head, his coat on his chest, his belt at his waist, his hose on his legs, his weapon by his
## right hand and his shield by his left (as he faces you: your left and your right), his pack
## behind his shoulder. Health is the surgeon's figure with each part's health in numbers and
## what is wrong with him (BodyPanel), and anything given to stand under it.
##
## make: slot name, its size -> the slot's own control, already wired to whoever owns it.

const DOLL := Vector2(348, 398)
## Where each slot stands on the outline: its corner and its size.
const PLACES := {
	"head": Rect2(131, 0, 86, 86),
	"pack": Rect2(250, 0, 86, 86),
	"weapon": Rect2(12, 96, 86, 180),
	"body": Rect2(131, 94, 86, 112),
	"shield": Rect2(250, 96, 86, 120),
	"belt": Rect2(131, 214, 86, 62),
	"legs": Rect2(131, 284, 86, 112),
}
const LEAVES := [["equipment", "Equipment"], ["health", "Health"]]

## The leaf showing, kept from one redraw of a screen to the next.
static var showing := "equipment"

var _pages := {}
var _tabs := {}


func _init(body: Body, make: Callable, under_health: Control = null) -> void:
	add_theme_constant_override("separation", UiSpace.GAP)
	var tabs := UiKit.hbox(UiSpace.CLOSE)
	for leaf: Array in LEAVES:
		var tab := UiKit.button(str(leaf[1]), Palette.GILT, TextSize.COMPACT)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_turn_to.bind(str(leaf[0])))
		tabs.add_child(tab)
		_tabs[leaf[0]] = tab
	add_child(tabs)
	var doll := YouPanel.doll(make)
	add_child(doll)
	_pages["equipment"] = doll
	var health := UiKit.vbox(UiSpace.CLOSE)
	health.add_child(BodyPanel.new(body))
	if under_health:
		health.add_child(under_health)
	add_child(health)
	_pages["health"] = health
	_turn_to(showing)


## A man's outline with a slot where each thing is worn or held: yours, or a fallen man's.
## make: slot name, its size -> the slot's own control.
static func doll(make: Callable) -> Control:
	var outline := Doll.new()
	for slot: String in Loadout.SLOTS:
		var place: Rect2 = PLACES[slot]
		var view: Control = make.call(slot, place.size)
		view.position = place.position
		view.size = place.size
		outline.add_child(view)
	return outline


func _turn_to(leaf: String) -> void:
	showing = leaf if _pages.has(leaf) else "equipment"
	for name: String in _pages:
		(_pages[name] as Control).visible = name == showing
		var tab := _tabs[name] as Button
		tab.add_theme_color_override("font_color", Palette.GILT if name == showing else Palette.TEXT_DIM)
		tab.modulate = Color.WHITE if name == showing else Color(1, 1, 1, 0.7)


## The outline of a man the slots stand on.
class Doll:
	extends Control

	func _init() -> void:
		custom_minimum_size = YouPanel.DOLL
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var scale := size.y / BodyFigure.SIZE.y
		BodyFigure.draw_outline(self, Vector2((size.x - BodyFigure.SIZE.x * scale) * 0.5, 0.0), scale, Color(Palette.BORDER, 0.2), Color(Palette.GILT, 0.14))
