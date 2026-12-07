class_name StoryPages
extends VBoxContainer
## The story told a page at a time, each a picture drawn on parchment (StoryPictures) with a few
## words under it, turned left and right (the buttons, or the arrow keys; Enter goes on): the first
## day's intro in the camp (Prologue.PAGES), in place of a wall of text. The last page's button
## ends it (finished).

signal finished

const PICTURE_SIZE := Vector2(688, 387)
const TEXT_HIGH := 96.0        # room for the longest page's words, so the buttons never move
const TURN_SIZE := Vector2(150, 44)

var pages: Array = []
var page := 0
var last_word := "Begin"
var _shown: Control
var _title: Label
var _text: Label
var _count: Label
var _back: Button
var _next: Button


func _init(story: Array, end_word := "Begin") -> void:
	pages = story
	last_word = end_word
	add_theme_constant_override("separation", UiSpace.ROOMY)
	_shown = Control.new()
	_shown.custom_minimum_size = PICTURE_SIZE
	add_child(_shown)
	_title = UiKit.label("", TextSize.TITLE, Palette.GILT)
	add_child(_title)
	_text = UiKit.label("", TextSize.LEAD, Palette.TEXT, true)
	_text.custom_minimum_size = Vector2(PICTURE_SIZE.x, TEXT_HIGH)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	add_child(_text)
	var row := UiKit.hbox(UiSpace.ROOMY)
	_back = _turn_button("◀  Back", Palette.BORDER, -1)
	row.add_child(_back)
	_count = UiKit.label("", TextSize.BODY, Palette.TEXT_DIM)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_count)
	_next = _turn_button("", Palette.EMBER, 1)
	row.add_child(_next)
	add_child(row)
	_show()


func _turn_button(text: String, accent: Color, by: int) -> Button:
	var b := UiKit.button(text, accent, TextSize.LEAD)
	b.custom_minimum_size = TURN_SIZE
	b.focus_mode = Control.FOCUS_NONE   # the arrow keys turn the pages; they do not walk between the buttons
	b.pressed.connect(turn.bind(by))
	return b


func on_last() -> bool:
	return page >= pages.size() - 1


## A page on (1) or back (-1); on from the last page ends the telling.
func turn(by: int) -> void:
	if by > 0 and on_last():
		finished.emit()
		return
	page = clampi(page + by, 0, pages.size() - 1)
	_show()


func _show() -> void:
	var p: Dictionary = pages[page]
	UiKit.clear(_shown)
	_shown.add_child(Leaf.new(str(p.get("picture", ""))))
	_title.text = str(p.title)
	_text.text = str(p.text)
	_count.text = "%d of %d" % [page + 1, pages.size()]
	_back.disabled = page == 0
	_next.text = last_word if on_last() else "Next  ▶"


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var by := 0
	if e.is_action_pressed("ui_right") or e.is_action_pressed("ui_accept"):
		by = 1
	elif e.is_action_pressed("ui_left"):
		by = -1
	if by != 0:
		get_viewport().set_input_as_handled()
		turn(by)


## One page's picture: a leaf of parchment with its scene drawn on it.
class Leaf:
	extends Control
	var kind := ""

	func _init(picture: String) -> void:
		kind = picture
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _draw() -> void:
		StoryPictures.draw(self, kind, Rect2(Vector2.ZERO, size))
