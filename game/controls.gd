extends Node
## Autoload: registers the key layout at start (kept in code so it is easy to diff and change).
## The keys a player may bind start as GameSettings.BINDINGS says, and the player's own
## (Options) are put over them. The browser version's keys (decided 2026-11-26: keep them, except
## that a dodge is a direction held with Space):
##   WASD move · Shift sprint · C or Ctrl crouch · Space jump, or dodge with a direction
##   LMB strike (hold: heavy) · RMB guard (RMB+LMB push) · T or middle button thrust
##   E or F search, cut loose, open · R take everything (or turn what you drag) · Tab pack
##   M map · O ways out · H treat your worst hurt · 1-9 quick use · Esc free the mouse, close
##   Q torch out or away
##   F1-F5 and F9: the combat arena's test keys, never bound by the player

const MOUSE_NAMES := {MOUSE_BUTTON_LEFT: "Left mouse", MOUSE_BUTTON_RIGHT: "Right mouse", MOUSE_BUTTON_MIDDLE: "Middle mouse",
	MOUSE_BUTTON_WHEEL_UP: "Wheel up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel down", MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5"}


func _ready() -> void:
	var first := {}
	for b in GameSettings.BINDINGS:
		first[b[0]] = b[2]
	use_keys(first)
	_key("swap_last", KEY_F5)
	_key("weapon_1", KEY_F1)
	_key("weapon_2", KEY_F2)
	_key("weapon_3", KEY_F3)
	_key("weapon_4", KEY_F4)
	_key("restart", KEY_F9)
	_key("weapon_special", KEY_F9)
	_key("release_mouse", KEY_ESCAPE)


## The player's keys (GameSettings.keys: action -> codes) on their actions, in place of whatever
## those actions had.
func use_keys(keys: Dictionary) -> void:
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		for code in keys[action]:
			InputMap.action_add_event(action, event_for(int(code)))


## A key's or mouse button's code (GameSettings) as the event that presses it.
static func event_for(code: int) -> InputEvent:
	if code < 0:
		var m := InputEventMouseButton.new()
		m.button_index = -code as MouseButton
		return m
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	return e


## The code a pressed key or mouse button would be bound as, or 0 for anything else.
static func code_of(e: InputEvent) -> int:
	if e is InputEventKey and e.pressed and not e.echo:
		var k := e as InputEventKey
		return int(k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)
	if e is InputEventMouseButton and e.pressed:
		return -int((e as InputEventMouseButton).button_index)
	return 0


## What a code is called on this keyboard: the key's own label, or the mouse button's name.
static func code_name(code: int) -> String:
	if code < 0:
		return MOUSE_NAMES.get(-code, "Mouse %d" % -code)
	var shown := KEY_NONE if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_label_from_physical(code as Key)
	return OS.get_keycode_string(shown if shown != KEY_NONE else code as Key)


## Every key an action has, named ("C / Ctrl"), or "none".
static func keys_named(codes: Array) -> String:
	var names := PackedStringArray()
	for c in codes:
		names.append(code_name(int(c)))
	return " / ".join(names) if not names.is_empty() else "none"


func _key(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventKey.new()
	e.physical_keycode = key
	InputMap.action_add_event(action, e)
