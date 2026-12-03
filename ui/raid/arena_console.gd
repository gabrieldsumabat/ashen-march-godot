class_name ArenaConsole
extends Control
## The arena's console, opened and closed with the ` key (raid.tscn -- --arena): call up a party, or two
## to fight each other, ahead of you; clear the field; and the switches: whether a blow can touch you,
## whether the parties let you be, whether the gangs weigh the odds before they fight. Beside it, the
## parties on the field and what befell them (RaidSandbox). While it is open you stand still and the
## mouse is free.

const WIDE := 460.0
const AT := Vector2(24, 24)
const REFRESH_EVERY := 0.5
const AHEAD_RANGE := Vector2(6.0, 40.0)

var sandbox: RaidSandbox
var _party: OptionButton
var _against: OptionButton
var _ahead: SpinBox
var _field: Label
var _refresh_t := 0.0


func setup(owner_sandbox: RaidSandbox) -> void:
	sandbox = owner_sandbox
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = AT
	var panel := UiKit.panel()
	panel.custom_minimum_size = Vector2(WIDE, 0)
	add_child(panel)
	var box := UiKit.vbox(UiSpace.ROOMY)
	panel.add_child(box)
	box.add_child(UiKit.title("Arena"))
	box.add_child(UiKit.label("` to close. Parties come out ahead of you and fight whoever comes near.", TextSize.SMALL, Palette.TEXT_FAINT, true))
	_party = _choices(false)
	_against = _choices(true)
	box.add_child(_row("Party", _party))
	box.add_child(_row("Against", _against))
	_ahead = SpinBox.new()
	_ahead.min_value = AHEAD_RANGE.x
	_ahead.max_value = AHEAD_RANGE.y
	_ahead.value = sandbox.ahead
	_ahead.suffix = "m ahead"
	_ahead.value_changed.connect(func(v: float) -> void: sandbox.ahead = v)
	box.add_child(_row("Where", _ahead))
	var buttons := UiKit.hbox()
	var call := UiKit.button("Call them up")
	call.pressed.connect(_call)
	buttons.add_child(call)
	var clear := UiKit.button("Clear the field", Palette.BAD)
	clear.pressed.connect(func() -> void: sandbox.clear())
	buttons.add_child(clear)
	box.add_child(buttons)
	box.add_child(_switch("No blow touches me", sandbox.invincible, sandbox.set_invincible))
	box.add_child(_switch("The parties let me be", sandbox.let_be, sandbox.set_let_be))
	box.add_child(_switch("Gangs weigh the odds before they fight", sandbox.scene.director.weigh_odds, sandbox.set_weigh_odds))
	_field = UiKit.label("", TextSize.SMALL, Palette.TEXT, true)
	box.add_child(_field)


func _choices(with_none: bool) -> OptionButton:
	var o := OptionButton.new()
	if with_none:
		o.add_item("nobody: just the one party")
		o.set_item_metadata(0, "")
	for c: Dictionary in SandboxParties.CHOICES:
		o.add_item(str(c.label))
		o.set_item_metadata(o.item_count - 1, str(c.id))
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return o


func _row(name: String, control: Control) -> Control:
	var row := UiKit.hbox()
	var l := UiKit.label(name, TextSize.BODY)
	l.custom_minimum_size = Vector2(80, 0)
	row.add_child(l)
	row.add_child(control)
	return row


func _switch(text: String, on: bool, set_it: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = on
	c.toggled.connect(func(v: bool) -> void: set_it.call(v))
	return c


func _call() -> void:
	var a := str(_party.get_item_metadata(_party.selected))
	var b := str(_against.get_item_metadata(_against.selected))
	if b == "":
		sandbox.call_up(a)
	else:
		sandbox.call_fight(a, b)


## ` opens and closes it: open, you stand still and the mouse is free.
func toggle() -> void:
	visible = not visible
	var player := sandbox.scene.player
	player.frozen = visible
	if visible:
		player.raise_guard(false)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_show_field()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(dt: float) -> void:
	_refresh_t += dt
	if visible and _refresh_t >= REFRESH_EVERY:
		_refresh_t = 0.0
		_show_field()


func _show_field() -> void:
	_field.text = "\n".join(sandbox.lines())
