class_name SettingsScreen
extends Control
## The settings (Options, GameSettings) over whatever screen opened them: Sound, Mouse and view, Keys
## and Display, each a page. Every change takes effect at once; closing (Done, or Esc) saves them.
## A key is bound by pressing its button and then the key or mouse button wanted (Esc gives up).

signal closed

const PAGES := [["sound", "Sound"], ["view", "Mouse and view"], ["keys", "Keys"], ["display", "Display"]]
const WIDTH := 880.0
const ROW_LABEL := 260.0

var page := "sound"
var _tabs: HBoxContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _note: Label
var _listening := ""        # the action waiting for its new key, or ""


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var p := UiKit.panel(Palette.PANEL, Palette.EMBER)
	p.custom_minimum_size = Vector2(WIDTH, 640)
	center.add_child(p)
	var v := UiKit.vbox(UiSpace.ROOMY)
	p.add_child(v)
	v.add_child(UiKit.label("Settings", TextSize.DISPLAY, Palette.EMBER))
	_tabs = UiKit.hbox(UiSpace.TIGHT)
	v.add_child(_tabs)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_scroll)
	_body = UiKit.vbox(UiSpace.WIDE)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	var foot := UiKit.hbox(UiSpace.ROOMY)
	_note = UiKit.label("", TextSize.COMPACT, Palette.TEXT_DIM, true)
	foot.add_child(_note)
	var done := UiKit.button("Done", Palette.GOOD, TextSize.LEAD)
	done.custom_minimum_size.x = 140
	done.pressed.connect(close)
	foot.add_child(done)
	v.add_child(foot)
	_show(page)


func close() -> void:
	Options.save()
	closed.emit()
	queue_free()


func _show(which: String) -> void:
	page = which
	_listening = ""
	UiKit.clear(_tabs)
	for pg in PAGES:
		var id: String = pg[0]
		var b := UiKit.button(pg[1], Palette.EMBER if id == page else Palette.BORDER, TextSize.BODY)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 40
		b.pressed.connect(func() -> void: _show(id))
		_tabs.add_child(b)
	UiKit.clear(_body)
	match page:
		"sound":
			_sound()
		"view":
			_view()
		"keys":
			_keys()
		_:
			_display()


func _sound() -> void:
	_slider("Everything", "master", func(v: float) -> String: return "%d%%" % roundi(v * 100.0))
	_slider("Music: the lute, the fight's drum, the stings", "music", func(v: float) -> String: return "%d%%" % roundi(v * 100.0))
	_slider("Effects: the world, blows, voices, the interface", "effects", func(v: float) -> String: return "%d%%" % roundi(v * 100.0))


func _view() -> void:
	_slider("Mouse sensitivity", "mouse", func(v: float) -> String: return "×%.2f" % v)
	_toggle("Invert the mouse (up looks down)", "invert_mouse")
	_slider("Field of view", "fov", func(v: float) -> String: return "%d°" % roundi(v))


func _display() -> void:
	var s := Options.settings
	var names: Array = []
	for w in GameSettings.WINDOWS:
		names.append([w, GameSettings.WINDOW_NAMES[w]])
	_choices("Window", names, s.window, func(w: Variant) -> void:
		s.set_window(str(w))
		_changed())
	var sizes: Array = []
	for r: Vector2i in GameSettings.RESOLUTIONS:
		sizes.append([r, "%d × %d" % [r.x, r.y]])
	var res := _choices("Window size", sizes, s.resolution, func(r: Variant) -> void:
		s.set_resolution(r)
		_changed())
	if s.window != "windowed":
		for b in res.find_children("*", "Button", true, false):
			(b as Button).disabled = true
			(b as Button).tooltip_text = "Fullscreen takes the screen's own size; the 3D resolution below still applies."
	_slider("3D resolution", "render_scale", func(v: float) -> String: return "%d%% of the window" % roundi(v * 100.0))
	_toggle("Vertical sync (no tearing)", "vsync")


func _keys() -> void:
	var s := Options.settings
	var head := UiKit.hbox(UiSpace.ROOMY)
	head.add_child(UiKit.label("Press a button, then the key or mouse button you want. Esc gives up.", TextSize.COMPACT, Palette.TEXT_DIM, true))
	var reset := UiKit.button("Reset every key", Palette.WARN, TextSize.COMPACT)
	reset.pressed.connect(func() -> void:
		s.reset_keys()
		_changed()
		_show("keys"))
	head.add_child(reset)
	_body.add_child(head)
	for b in GameSettings.BINDINGS:
		var action: String = b[0]
		var row := UiKit.hbox(UiSpace.ROOMY)
		var name_label := UiKit.label(b[1], TextSize.BODY, Palette.TEXT)
		name_label.custom_minimum_size.x = ROW_LABEL + 60.0
		row.add_child(name_label)
		var waiting := _listening == action
		var codes := s.codes(action)
		var key := UiKit.button("Press a key..." if waiting else Controls.keys_named(codes), Palette.GOLD if waiting else (Palette.BAD if codes.is_empty() else Palette.BORDER), TextSize.BODY)
		key.custom_minimum_size = Vector2(260, 36)
		key.pressed.connect(func() -> void:
			_listening = action
			_note.text = "Press the key or mouse button for %s." % str(b[1]).to_lower()
			_redraw_keys())
		row.add_child(key)
		_body.add_child(row)


## The key list again, kept where it was scrolled to.
func _redraw_keys() -> void:
	var at := _scroll.scroll_vertical
	UiKit.clear(_body)
	_keys()
	UiKit.restore_scroll(_scroll, at)


func _input(e: InputEvent) -> void:
	if _listening == "":
		return
	var code := Controls.code_of(e)
	if code == 0:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()
	var action := _listening
	_listening = ""
	if code == KEY_ESCAPE:
		_note.text = ""
	else:
		var why := GameSettings.why_not_bind(code)
		if why != "":
			_note.text = why + "."
		else:
			var lost := Options.settings.bind(action, code)
			_changed()
			_note.text = "%s: %s." % [GameSettings.label_of(action), Controls.code_name(code)]
			if lost != "":
				_note.text += " %s had it, and now has %s." % [GameSettings.label_of(lost), Controls.keys_named(Options.settings.codes(lost))]
	_redraw_keys()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _changed() -> void:
	Options.apply()


# ------------------------------------------------------------------ rows

func _row(text: String) -> HBoxContainer:
	var row := UiKit.hbox(UiSpace.WIDE)
	var l := UiKit.label(text, TextSize.BODY, Palette.TEXT, true)
	l.custom_minimum_size.x = ROW_LABEL
	l.size_flags_horizontal = Control.SIZE_FILL
	row.add_child(l)
	_body.add_child(row)
	return row


func _slider(text: String, name: String, shown: Callable) -> void:
	var s := Options.settings
	var row := _row(text)
	var range_of: Array = GameSettings.NUMBERS[name]
	var slider := HSlider.new()
	slider.min_value = float(range_of[1])
	slider.max_value = float(range_of[2])
	slider.step = 1.0 if name == "fov" else 0.01
	slider.value = s.value(name)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size.y = 24
	_style_slider(slider)
	row.add_child(slider)
	var value := UiKit.label(shown.call(s.value(name)), TextSize.BODY, Palette.GOLD)
	value.custom_minimum_size.x = 170
	row.add_child(value)
	slider.value_changed.connect(func(v: float) -> void:
		s.set_number(name, v)
		value.text = shown.call(s.value(name))
		_changed())


func _toggle(text: String, name: String) -> void:
	var s := Options.settings
	var row := _row(text)
	var b := UiKit.button("On" if s.flag(name) else "Off", Palette.GOOD if s.flag(name) else Palette.BORDER, TextSize.BODY)
	b.custom_minimum_size = Vector2(110, 36)
	b.pressed.connect(func() -> void:
		s.set_flag(name, not s.flag(name))
		_changed()
		_show(page))
	row.add_child(b)


## A row of buttons, one for each [value, name], the one chosen lit. Returns the row of buttons.
func _choices(text: String, options: Array, current: Variant, pick: Callable) -> Control:
	var row := _row(text)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", UiSpace.CLOSE)
	flow.add_theme_constant_override("v_separation", UiSpace.CLOSE)
	row.add_child(flow)
	for o in options:
		var chosen: bool = o[0] == current
		var b := UiKit.button(str(o[1]), Palette.EMBER if chosen else Palette.BORDER, TextSize.COMPACT)
		var val: Variant = o[0]
		b.pressed.connect(func() -> void:
			pick.call(val)
			_show(page))
		flow.add_child(b)
	return flow


static func _style_slider(s: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Palette.PANEL_HI
	track.border_color = Palette.BORDER
	track.set_border_width_all(1)
	track.set_corner_radius_all(3)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var filled := track.duplicate() as StyleBoxFlat
	filled.bg_color = Palette.EMBER.darkened(0.25)
	filled.border_color = Palette.EMBER
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", filled)
	s.add_theme_stylebox_override("grabber_area_highlight", filled)
