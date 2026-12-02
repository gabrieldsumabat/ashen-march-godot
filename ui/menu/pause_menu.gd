class_name PauseMenu
extends Control
## What Esc brings up in the camp and in a raid: carry on, the settings, and in the camp the main
## menu and quitting. A raid alone stops while it is open (pauses); with a party it runs on.

signal resumed

var pauses := false
var in_raid := false
var _settings: SettingsScreen


## Opens over `parent`. pauses: the game stops meanwhile (a raid played alone).
static func open(parent: Node, raid: bool, stop_the_game: bool) -> PauseMenu:
	var m := PauseMenu.new()
	m.in_raid = raid
	m.pauses = stop_the_game
	parent.add_child(m)
	return m


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	if pauses and is_inside_tree():
		get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var p := UiKit.panel(Palette.PANEL, Palette.EMBER)
	p.custom_minimum_size = Vector2(380, 0)
	center.add_child(p)
	var v := UiKit.vbox(UiSpace.ROOMY)
	p.add_child(v)
	var title := UiKit.label("Paused" if pauses else "ASHEN MARCH", TextSize.OVERLAY, Palette.EMBER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var go_on := _button(v, "Carry on", Palette.GOOD, resume)
	_button(v, "Settings", Palette.EMBER, open_settings)
	if not in_raid:
		_button(v, "Main menu", Palette.TEXT_DIM, func() -> void:
			_unpause()
			Game.to_menu())
		_button(v, "Quit the game", Palette.BAD, func() -> void:
			Game.save()
			get_tree().quit())
	else:
		v.add_child(UiKit.label("To leave the ruins, get out by a green light.", TextSize.SMALL, Palette.TEXT_DIM, true))
	if is_inside_tree():
		go_on.grab_focus.call_deferred()


func _button(parent: Control, text: String, accent: Color, on_press: Callable) -> Button:
	var b := UiKit.button(text, accent, TextSize.SUBHEAD)
	b.custom_minimum_size = Vector2(340, 46)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func open_settings() -> void:
	if _settings:
		return
	_settings = SettingsScreen.new()
	_settings.closed.connect(func() -> void: _settings = null)
	add_child(_settings)


func resume() -> void:
	_unpause()
	resumed.emit()
	queue_free()


func _unpause() -> void:
	if pauses and is_inside_tree():
		get_tree().paused = false


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and _settings == null:
		get_viewport().set_input_as_handled()
		resume()
