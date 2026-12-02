class_name Conversation
extends ColorRect
## A trader talking to you, over the camp: their face large, their name, and their lines coming a
## letter at a time with a soft murmur in their own pitch (PeopleDb "voice"); the men open a line
## with a laugh, a sigh or a grunt from the voice pack when their mood turns. Their face takes each
## line's mood. Click, Space or Enter finishes a line or goes to the next; Esc closes. After the
## last line comes whatever the caller ends it with (a quest's objectives and its button).

signal finished

const LETTERS_A_SECOND := 48.0
const MURMUR_EVERY := 3            # letters between murmurs
const MEN := ["osric", "anselm", "brand"]
const REACTIONS := {"glad": "laugh", "sad": "sigh", "stern": "hmph", "angry": "hmph", "sly": "mutter"}

var trader_id := ""
var lines: Array = []
var ending: Control = null
var _i := -1
var _shown := 0.0
var _text: Label
var _hint: Label
var _end_box: VBoxContainer
var _mood := ""
var _letters := 0


## Opens over a parent (the camp screen): who speaks, their lines ([mood, words] each), and what
## follows the last line (or null).
static func open(parent: Control, who: String, said: Array, after: Control = null) -> Conversation:
	var c := Conversation.new()
	c.trader_id = who
	c.lines = said
	c.ending = after
	parent.add_child(c)
	return c


func _ready() -> void:
	color = Color(0, 0, 0, 0.74)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var col := Palette.trader(trader_id)
	var p := UiKit.panel(Palette.PANEL, col.darkened(0.2), col)
	p.custom_minimum_size = Vector2(860, 300)
	center.add_child(p)
	var h := UiKit.hbox(UiSpace.SPREAD)
	p.add_child(h)
	h.add_child(TraderFace.make(trader_id, 240))
	var v := UiKit.vbox(UiSpace.ROOMY)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var t := TraderDb.get_trader(trader_id)
	var top := UiKit.hbox(UiSpace.ROOMY)
	top.add_child(UiKit.label(str(t.name), TextSize.OVERLAY, col))
	top.add_child(UiKit.label(str(t.title), TextSize.BODY, Palette.TEXT_DIM))
	v.add_child(top)
	_text = UiKit.label("", TextSize.HEADING, Palette.TEXT, true)
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING   # laid out whole, so words never jump lines as they come
	_text.custom_minimum_size = Vector2(540, 120)
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_text)
	_end_box = UiKit.vbox(UiSpace.GAP)
	v.add_child(_end_box)
	_hint = UiKit.label("Click to go on · Esc to close", TextSize.FINE, Palette.TEXT_FAINT)
	v.add_child(_hint)
	_next()


func _process(dt: float) -> void:
	if _i < 0 or _i >= lines.size():
		return
	var said := _text.text   # the line as it shows, quotes and all
	if _shown >= said.length():
		return
	_shown = minf(said.length(), _shown + dt * LETTERS_A_SECOND)
	_text.visible_characters = int(_shown)
	var at := int(_shown)
	if at > _letters:
		for k in range(_letters, at):
			if k % MURMUR_EVERY == 0 and said[k] != " ":
				_murmur()
		_letters = at
	if _shown >= said.length():
		_text.visible_characters = -1
		TraderFace.set_talking(trader_id, false)


## A left click anywhere goes on while there are lines left: the panel, the face and the words would
## otherwise take the click for themselves. Once the lines are said, clicks go to the buttons.
func _input(e: InputEvent) -> void:
	if _i < lines.size() and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("ui_accept"):
		_advance()
		get_viewport().set_input_as_handled()


## Finishes the line coming, or goes to the next.
func _advance() -> void:
	if _i < lines.size() and _shown < _text.text.length():
		_shown = _text.text.length()
		_text.visible_characters = -1
		TraderFace.set_talking(trader_id, false)
		return
	_next()


func _next() -> void:
	_i += 1
	if _i >= lines.size():
		_end()
		return
	var mood := str(lines[_i][0])
	_text.text = "“%s”" % str(lines[_i][1])
	_text.visible_characters = 0
	_shown = 0.0
	_letters = 0
	TraderFace.set_mood(trader_id, mood)
	TraderFace.set_talking(trader_id, true)
	if mood != _mood and trader_id in MEN and REACTIONS.has(mood):
		var said := SoundBook.voice_line(MEN.find(trader_id), str(REACTIONS[mood]))
		Sounds.flat(self, str(said.name), -12.0, float(said.pitch) * _pitch())
	_mood = mood


## The last line said: what the caller ends with, or nothing more to do but close.
func _end() -> void:
	_i = lines.size()
	if ending:
		_end_box.add_child(ending)
		_hint.text = "Esc to close"
	else:
		close()


func close() -> void:
	TraderFace.set_talking(trader_id, false)
	TraderFace.set_mood(trader_id, "plain")
	finished.emit()
	queue_free()


func _murmur() -> void:
	Sounds.flat(self, "murmur", -16.0, _pitch() * randf_range(0.92, 1.08))


func _pitch() -> float:
	return float(PeopleDb.person(trader_id).voice.pitch)
