class_name StoryPages
extends VBoxContainer
## The story told a page at a time, each a picture with a few words under it, turned left and
## right (the buttons, or the arrow keys; Enter goes on): the first day's intro in the camp
## (Prologue.PAGES), in place of a wall of text. A page with "colours" shows, instead of a
## picture, what each colour of the game means. The last page's button ends it (finished).

signal finished

const PICTURES := "res://assets/story/%s.png"
const PICTURE_SIZE := Vector2(688, 387)
const TEXT_HIGH := 96.0        # room for the longest page's words, so the buttons never move
const TURN_SIZE := Vector2(150, 44)
const SWATCH := Vector2(26, 26)
## What each colour says of a thing you might do (Palette), shown on the colours page.
const COLOURS := [
	[Palette.GOOD, "Green", "you can"],
	[Palette.WARN, "Amber", "you can, at a cost"],
	[Palette.BAD, "Red", "you can't"],
	[Palette.GOLD, "Gold", "the story wants it"],
	[Palette.COLD, "Blue", "not open to you yet"],
]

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
	_shown.add_child(_colours() if p.get("colours", false) else _picture(str(p.get("picture", ""))))
	_title.text = str(p.title)
	_text.text = str(p.text)
	_count.text = "%d of %d" % [page + 1, pages.size()]
	_back.disabled = page == 0
	_next.text = last_word if on_last() else "Next  ▶"


func _picture(name: String) -> Control:
	var frame := UiKit.panel(Palette.BG, Palette.BORDER)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var path := PICTURES % name
	if name == "" or not ResourceLoader.exists(path):
		return frame
	var pic := TextureRect.new()
	pic.texture = load(path)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(pic)
	return frame


## Each colour as a swatch, its name and what it says.
func _colours() -> Control:
	var frame := UiKit.panel(Palette.BG, Palette.BORDER)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	frame.add_child(center)
	var rows := UiKit.vbox(UiSpace.SPREAD)
	center.add_child(rows)
	for c: Array in COLOURS:
		var row := UiKit.hbox(UiSpace.APART)
		var swatch := ColorRect.new()
		swatch.color = c[0]
		swatch.custom_minimum_size = SWATCH
		row.add_child(swatch)
		var name := UiKit.label(str(c[1]), TextSize.TITLE, c[0])
		name.custom_minimum_size.x = 110
		row.add_child(name)
		row.add_child(UiKit.label(str(c[2]), TextSize.TITLE, Palette.TEXT))
		rows.add_child(row)
	return frame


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
