class_name MainMenu
extends Control
## Where the game opens, before the camp: the name over the cellar's embers, and Continue (when
## there is a campaign to go back to), New game, Settings and Quit.
## For captures: --settings=<page> opens the settings on that page (sound, view, keys, display).

const BUTTON_SIZE := Vector2(340, 54)

var _overlay: Control


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Palette.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	add_child(Embers.new())
	_cellar_sound()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := UiKit.vbox(12)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)
	var title := UiKit.label("ASHEN MARCH", 72, Palette.EMBER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var sub := UiKit.label("A broken company, a cellar of villagers, and the long road south.", 17, Palette.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size.y = 28
	column.add_child(gap)
	var buttons := UiKit.vbox(10)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(buttons)
	if Game.campaign:
		var go_on := _button(buttons, "Continue", Palette.GOOD, Game.continue_campaign)
		go_on.tooltip_text = "Back to the cellar."
		var where := UiKit.label(_campaign_line(Game.campaign), 14, Palette.TEXT_DIM)
		where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		buttons.add_child(where)
	_button(buttons, "New game", Palette.EMBER, _ask_new_game)
	_button(buttons, "Settings", Palette.TEXT_DIM, open_settings)
	_button(buttons, "Quit", Palette.TEXT_FAINT, _quit)
	_focus(buttons.get_child(0))
	if Args.given("--settings"):
		open_settings()
		(_overlay as SettingsScreen)._show(Args.text("--settings"))


func open_settings() -> void:
	_close_overlay()
	_overlay = SettingsScreen.new()
	(_overlay as SettingsScreen).closed.connect(func() -> void: _overlay = null)
	add_child(_overlay)


## What the campaign waiting for you is: its day, its silver, its mouths.
static func _campaign_line(c: Campaign) -> String:
	return "Day %d · %d silver · %d mouths" % [c.day, c.coin, c.mouths()]


## Keys and pads start on this button (once the menu stands in the scene).
func _focus(c: Control) -> void:
	if is_inside_tree():
		c.grab_focus.call_deferred()


func _quit() -> void:
	Game.save()
	get_tree().quit()


func _button(parent: Control, text: String, accent: Color, on_press: Callable) -> Button:
	var b := UiKit.button(text, accent, 20)
	b.custom_minimum_size = BUTTON_SIZE
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


## A new campaign at once, or, with one already under way, after saying what is lost.
func _ask_new_game() -> void:
	if Game.campaign == null:
		Game.start_new_game()
		return
	var v := _open_overlay("Start a new campaign?", Palette.BAD)
	v.add_child(UiKit.label("The campaign you have now (%s) will be lost." % _campaign_line(Game.campaign), 15, Palette.TEXT, true))
	var row := UiKit.hbox(10)
	var yes := UiKit.button("Start over", Palette.BAD, 16)
	yes.pressed.connect(Game.start_new_game)
	row.add_child(yes)
	var no := UiKit.button("Keep it", Palette.GOOD, 16)
	no.pressed.connect(_close_overlay)
	row.add_child(no)
	v.add_child(row)
	_focus(no)


func _open_overlay(title: String, title_col: Color) -> VBoxContainer:
	_close_overlay()
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(0, 0, 0, 0.72)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var p := UiKit.panel(Palette.PANEL, title_col)
	p.custom_minimum_size = Vector2(620, 0)
	center.add_child(p)
	var v := UiKit.vbox(10)
	p.add_child(v)
	v.add_child(UiKit.label(title, 24, title_col))
	return v


func _close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and _overlay and not _overlay is SettingsScreen:
		_close_overlay()
		get_viewport().set_input_as_handled()


## The cellar under the menu too: the hearth, the wind kept out, a lute now and then.
func _cellar_sound() -> void:
	var amb := Ambience.new()
	amb.state_of = func() -> Dictionary: return {"hollow": 1.0, "shelter": 1.0, "fire": 0.8, "wind": 0.25}
	add_child(amb)


## Sparks going up from the hearth, slowly, behind the menu.
class Embers:
	extends Control
	const COUNT := 70
	var _sparks: Array[Vector4] = []   # x, y (0..1 of the screen), speed, size

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in COUNT:
			_sparks.append(_spark(randf()))

	func _spark(y: float) -> Vector4:
		return Vector4(randf(), y, randf_range(0.012, 0.045), randf_range(1.0, 3.2))

	func _process(dt: float) -> void:
		for i in _sparks.size():
			var s := _sparks[i]
			s.y -= s.z * dt
			s.x += sin(s.y * 9.0 + i) * 0.0006
			_sparks[i] = _spark(1.05) if s.y < -0.05 else s
		queue_redraw()

	func _draw() -> void:
		var glow := Palette.EMBER
		var hearth := Color(glow.r, glow.g * 0.6, glow.b * 0.3, 0.16)
		draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.5), Vector2(size.x, size.y * 0.5), size, Vector2(0, size.y)]),
			PackedColorArray([Color(hearth, 0.0), Color(hearth, 0.0), hearth, hearth]))
		for s in _sparks:
			var fade := clampf(s.y, 0.0, 1.0)
			draw_circle(Vector2(s.x, s.y) * size, s.w, Color(glow.r, glow.g * (0.7 + 0.3 * fade), glow.b * 0.6, 0.15 + 0.5 * fade))
