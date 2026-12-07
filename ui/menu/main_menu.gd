class_name MainMenu
extends Control
## Where the game opens, before the camp: the name over the cellar's embers, and Continue (when
## there is a campaign to go back to), New game (softcore or hardcore, RunMode, by way of the
## tutorial or straight to the cellar), the Arena and the Tutorial on its own (to try
## fighting, nothing kept: Game.start_arena), Settings and Quit.
## A hardcore run that has fallen is remembered here instead of continued, and the menu tells how
## it ended when it has just fallen.
## For captures: --settings=<page> opens the settings on that page (sound, view, keys, display);
## --show=new opens the new game's choice; --show=arena goes into the arena; --show=tutorial into the tutorial; --show=end shows a hardcore
## run just fallen (made up, in memory only).

const BUTTON_SIZE := Vector2(340, 54)
const CARD_SIZE := Vector2(300, 160)
const OVERLAY_WIDTH := 620.0
const TUTORIAL_CHOICE := "Begin with the tutorial"
const TUTORIAL_WHAT := "The day the Duke came: the captain's ring, where every move is shown one at a time, then the fight that lost the town. Untick it to go straight to the cellar. It can be skipped from its pause menu too."

var _overlay: Control
var _mode := RunMode.SOFTCORE    # the run a new game would be
var _with_tutorial := true       # and whether it begins with the tutorial
var _join_note: Label
var _gone := false               # on the way to the camp


func _ready() -> void:
	if Args.text("--show") == "end" and not Game.saving:
		_fall_for_the_capture()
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
	var column := UiKit.vbox(UiSpace.WIDE)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)
	var title := UiKit.label("ASHEN MARCH", TextSize.MASTHEAD, Palette.EMBER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var sub := UiKit.label("A broken company, a cellar of villagers, and the long road south.", TextSize.SUBHEAD, Palette.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size.y = 28
	column.add_child(gap)
	var buttons := UiKit.vbox(UiSpace.ROOMY)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(buttons)
	if Game.campaign and Game.campaign.is_over():
		buttons.add_child(_memorial(Game.campaign))
	elif Game.campaign:
		var go_on := _button(buttons, "Continue", Palette.GOOD, Game.continue_campaign)
		go_on.tooltip_text = "Back to the cellar."
		var where := UiKit.label(_campaign_line(Game.campaign), TextSize.COMPACT, Palette.TEXT_DIM)
		where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		buttons.add_child(where)
	_button(buttons, "New game", Palette.EMBER, _ask_new_game)
	var arena := _button(buttons, "Arena", Palette.TEXT_DIM, Game.start_arena)
	arena.tooltip_text = "Try fighting: call up parties of any side from its console (`), and watch them or join in. Nothing there is kept."
	var tutorial := _button(buttons, "Tutorial", Palette.TEXT_DIM, Game.play_tutorial)
	tutorial.tooltip_text = "The day the Duke came: the captain's ring, where every move is shown one at a time, and the fight that lost the town. Played from here it begins nothing and touches no campaign."
	buttons.add_child(_coop_row())
	_button(buttons, "Settings", Palette.TEXT_DIM, open_settings)
	_button(buttons, "Quit", Palette.TEXT_FAINT, _quit)
	_focus(buttons.get_child(0))
	Net.changed.connect(_on_net_changed)
	if Args.has("--host") or Args.given("--host"):
		_host.call_deferred(Args.text("--name", "Host"), Args.whole("--host", Net.PORT))
	elif Args.given("--join"):
		var at := Args.text("--join").split(":")
		_join.call_deferred(Args.text("--name", "Guest"), at[0], int(at[1]) if at.size() > 1 else Net.PORT)
	if Args.given("--settings"):
		open_settings()
		(_overlay as SettingsScreen)._show(Args.text("--settings"))
	if Game.summary.get("fallen", false):
		show_the_end(Game.summary)
		Game.summary = {}
	if Args.text("--show") == "arena":
		Game.start_arena.call_deferred()
	if Args.text("--show") == "tutorial":
		Game.play_tutorial.call_deferred()
	if Args.text("--show") == "new":
		_ask_new_game()


# ------------------------------------------------------------------ co-op (Net)

## Host co-op and Join co-op, side by side; each needs a campaign of your own to bring your kit from.
func _coop_row() -> Control:
	var row := UiKit.hbox(UiSpace.ROOMY)
	var why := _why_no_coop()
	for pair in [["Host co-op", _ask_host], ["Join co-op", _ask_join]]:
		var b := UiKit.act(str(pair[0]), why, Palette.COLD, TextSize.HEADING)
		b.custom_minimum_size = Vector2((BUTTON_SIZE.x - 10.0) / 2.0, BUTTON_SIZE.y)
		b.pressed.connect(pair[1])
		row.add_child(b)
	return row


static func _why_no_coop() -> String:
	if Game.campaign == null:
		return "Begin a campaign first (New game): you bring your own kit from it."
	if Game.campaign.is_over():
		return "Your last march has ended. Begin a new one first."
	return ""


func _ask_host() -> void:
	var v := _open_overlay("Host co-op", Palette.COLD)
	v.add_child(UiKit.label("Your friends join your raids, bringing their own kit. The days, quests and factions that move on are yours.", TextSize.COMPACT, Palette.TEXT_DIM, true))
	var who := _field_row(v, "Your name", UiKit.field(Net.my_name if Net.my_name != "You" else "", "A name the others see"))
	var port := _field_row(v, "Port", UiKit.field(str(Net.PORT)))
	var note := UiKit.label("", TextSize.COMPACT, Palette.BAD, true)
	v.add_child(note)
	var row := UiKit.hbox(UiSpace.ROOMY)
	var go := UiKit.button("Host", Palette.GOOD, TextSize.LEAD)
	go.pressed.connect(func() -> void: note.text = _host(who.text, int(port.text) if port.text.is_valid_int() else Net.PORT))
	row.add_child(go)
	var back := UiKit.button("Back", Palette.BORDER, TextSize.LEAD)
	back.pressed.connect(_close_overlay)
	row.add_child(back)
	v.add_child(row)


func _ask_join() -> void:
	var v := _open_overlay("Join co-op", Palette.COLD)
	v.add_child(UiKit.label("You join your host's raids with your own kit, and keep what you carry out. No night passes for you: the days are your host's.", TextSize.COMPACT, Palette.TEXT_DIM, true))
	var who := _field_row(v, "Your name", UiKit.field(Net.my_name if Net.my_name != "You" else "", "A name the others see"))
	var where := _field_row(v, "Host's address", UiKit.field("127.0.0.1", "An address on your network, or the internet"))
	var port := _field_row(v, "Port", UiKit.field(str(Net.PORT)))
	_join_note = UiKit.label(Net.note if Net.guesting() else "", TextSize.COMPACT, Palette.TEXT_DIM, true)
	v.add_child(_join_note)
	var row := UiKit.hbox(UiSpace.ROOMY)
	var go := UiKit.button("Join", Palette.GOOD, TextSize.LEAD)
	go.pressed.connect(func() -> void:
		var why := _join(who.text, where.text.strip_edges(), int(port.text) if port.text.is_valid_int() else Net.PORT)
		if why != "":
			_join_note.text = why)
	row.add_child(go)
	var back := UiKit.button("Back", Palette.BORDER, TextSize.LEAD)
	back.pressed.connect(func() -> void:
		if Net.guesting():
			Net.leave()
		_close_overlay())
	row.add_child(back)
	v.add_child(row)



func _field_row(v: VBoxContainer, label_text: String, f: LineEdit) -> LineEdit:
	var row := UiKit.hbox(UiSpace.ROOMY)
	var l := UiKit.label(label_text, TextSize.BODY, Palette.TEXT)
	l.custom_minimum_size.x = 150
	row.add_child(l)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(f)
	v.add_child(row)
	return f


## Hosts, and goes down to the cellar to wait for the others there. Returns why not, or "".
func _host(player_name: String, port: int) -> String:
	if _why_no_coop() != "":
		return _why_no_coop()
	var why := Net.host(clampi(port, 1024, 65535), player_name)
	if why == "":
		Game.continue_campaign()
	return why


## Reaches the host; once welcomed, down to your own cellar (_on_net_changed). Returns why not, or "".
func _join(player_name: String, address: String, port: int) -> String:
	if _why_no_coop() != "":
		return _why_no_coop()
	return Net.join(address if address != "" else "127.0.0.1", clampi(port, 1024, 65535), player_name)


func _on_net_changed() -> void:
	if _join_note and is_instance_valid(_join_note):
		_join_note.text = Net.note
	if Net.guesting() and Net.me >= 0 and is_inside_tree() and not _gone:
		_gone = true
		Game.continue_campaign()


## --show=end (with --no-save): a hardcore run fallen to the Host in Dunmere on day 7, in memory.
func _fall_for_the_capture() -> void:
	var c := Campaign.new_game(5, RunMode.HARDCORE)
	c.day = 7
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.outcome = "died"
	r.killed_by = "host"
	Game.campaign = c
	Game.summary = {"fallen": true, "lines": c.apply_raid_result(r)}


## A hardcore run that fell: where, when and to whom, and what it came to.
static func _memorial(c: Campaign) -> Control:
	var p := UiKit.panel(Palette.PANEL, Palette.BAD.darkened(0.3))
	p.custom_minimum_size.x = BUTTON_SIZE.x
	var v := UiKit.vbox(UiSpace.TIGHT)
	p.add_child(v)
	var head := UiKit.hbox(UiSpace.CLOSE)
	head.add_child(Icons.Glyph.new("skull", Palette.BAD, 18))
	head.add_child(UiKit.label("Your last march (hardcore)", TextSize.BODY, Palette.BAD))
	v.add_child(head)
	var l := UiKit.label(RunMode.epitaph(c), TextSize.COMPACT, Palette.TEXT_DIM, true)
	l.custom_minimum_size.x = BUTTON_SIZE.x - 20.0
	v.add_child(l)
	return p


## How the march ended, just after a hardcore run falls.
func show_the_end(s: Dictionary) -> void:
	var v := _open_overlay("Your march ends", Palette.BAD)
	v.add_child(UiKit.label(RunMode.epitaph(Game.campaign), TextSize.LEAD, Palette.TEXT, true))
	for line in s.get("lines", []):
		v.add_child(UiKit.label(str(line), TextSize.COMPACT, Palette.TEXT_DIM, true))
	v.add_child(UiKit.label("Maud and the others wait in the cellar a few days more. Then they take what is left and go south without you.", TextSize.BODY, Palette.TEXT_DIM, true))
	var done := UiKit.button("So it ends", Palette.BAD, TextSize.LEAD)
	done.pressed.connect(_close_overlay)
	v.add_child(done)
	_focus(done)


func open_settings() -> void:
	_close_overlay()
	_overlay = SettingsScreen.new()
	(_overlay as SettingsScreen).closed.connect(func() -> void: _overlay = null)
	add_child(_overlay)


## What the campaign waiting for you is: its day, its silver, its mouths, how hard it is.
static func _campaign_line(c: Campaign) -> String:
	return "Day %d · %d silver · %d mouths · %s" % [c.day, c.coin, c.mouths(), RunMode.NAMES[c.mode]]


## Keys and pads start on this button (once the menu stands in the scene).
func _focus(c: Control) -> void:
	if is_inside_tree():
		c.grab_focus.call_deferred()


func _quit() -> void:
	Game.save()
	get_tree().quit()


func _button(parent: Control, text: String, accent: Color, on_press: Callable) -> Button:
	var b := UiKit.button(text, accent, TextSize.TITLE)
	b.custom_minimum_size = BUTTON_SIZE
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


## A new campaign: softcore or hardcore (RunMode), and what is lost if one is under way.
func _ask_new_game() -> void:
	var v := _open_overlay("A new campaign", Palette.EMBER)
	v.add_child(UiKit.label("How hard is the march?", TextSize.LEAD, Palette.TEXT))
	var cards := UiKit.hbox(UiSpace.ROOMY)
	for m in RunMode.MODES:
		cards.add_child(_mode_card(m))
	v.add_child(cards)
	v.add_child(_tutorial_choice())
	var going := Game.campaign != null and not Game.campaign.is_over()
	if going:
		v.add_child(UiKit.label("The campaign you have now (%s) will be lost." % _campaign_line(Game.campaign), TextSize.BODY, Palette.BAD, true))
	elif Game.campaign != null:
		v.add_child(UiKit.label("The memorial of your last march will be cleared.", TextSize.BODY, Palette.TEXT_DIM, true))
	var row := UiKit.hbox(UiSpace.ROOMY)
	var yes := UiKit.button("Start over" if going else "Begin", Palette.BAD if going else Palette.GOOD, TextSize.LEAD)
	yes.pressed.connect(_begin)
	row.add_child(yes)
	var no := UiKit.button("Back", Palette.BORDER, TextSize.LEAD)
	no.pressed.connect(_close_overlay)
	row.add_child(no)
	v.add_child(row)
	_focus(no if going else yes)


## Whether the new game begins with the tutorial: ticked unless the player unticks it.
func _tutorial_choice() -> Control:
	var box := UiKit.vbox(UiSpace.HAIR)
	var tick := CheckBox.new()
	tick.text = TUTORIAL_CHOICE
	tick.button_pressed = _with_tutorial
	tick.add_theme_font_size_override("font_size", TextSize.BODY)
	tick.toggled.connect(func(on: bool) -> void: _with_tutorial = on)
	box.add_child(tick)
	box.add_child(UiKit.label(TUTORIAL_WHAT, TextSize.SMALL, Palette.TEXT_DIM, true))
	return box


## The new game begun: by way of the tutorial, or straight to the cellar.
func _begin() -> void:
	if _with_tutorial:
		Game.start_tutorial(_mode)
	else:
		Game.start_new_game(_mode)


## One way to play, as a card to pick: its name and its rules, lit when chosen.
func _mode_card(m: String) -> Button:
	var chosen := m == _mode
	var accent: Color = (Palette.BAD if m == RunMode.HARDCORE else Palette.GOOD) if chosen else Palette.BORDER
	var b := UiKit.button("", accent, TextSize.BODY)
	b.custom_minimum_size = CARD_SIZE
	var inner := MarginContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, 12)
	var v := UiKit.vbox(UiSpace.CLOSE)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(v)
	var name_label := UiKit.label(str(RunMode.BADGES[m]), TextSize.SECTION, accent if chosen else Palette.TEXT)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_label)
	var rules := UiKit.label(str(RunMode.RULES[m]), TextSize.SMALL, Palette.TEXT if chosen else Palette.TEXT_DIM, true)
	rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(rules)
	b.add_child(inner)
	b.pressed.connect(func() -> void:
		_mode = m
		_ask_new_game())
	return b


func _open_overlay(title: String, title_col: Color) -> VBoxContainer:
	_close_overlay()
	var modal := UiKit.Modal.new(Palette.DIM_MODAL, title_col, OVERLAY_WIDTH)
	_overlay = modal
	add_child(modal)
	var v := UiKit.vbox(UiSpace.ROOMY)
	modal.panel.add_child(v)
	v.add_child(UiKit.label(title, TextSize.OVERLAY, title_col))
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
