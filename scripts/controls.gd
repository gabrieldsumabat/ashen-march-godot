extends Node
## Autoload: registers the key layout at start (kept in code so it is easy to diff and change).
## The browser version's keys (decided 2026-11-26: keep them, except that a dodge is a direction
## held with Space):
##   WASD move · Shift sprint · C or Ctrl crouch · Space jump, or dodge with a direction
##   LMB strike (hold: heavy) · RMB guard (RMB+LMB push) · T or middle button thrust · V kick
##   E or F search, cut loose, open · R take everything (or turn what you drag) · Tab pack
##   M map · O ways out · H treat your worst hurt · 1-9 quick use · Esc free the mouse, close
##   F1-F4, Q and F9: the combat arena's test keys

func _ready() -> void:
	_key("move_forward", KEY_W)
	_key("move_back", KEY_S)
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_key("dodge", KEY_SPACE)
	_key("crouch", KEY_C)
	_key("crouch", KEY_CTRL)
	_key("sprint", KEY_SHIFT)
	_mouse("attack", MOUSE_BUTTON_LEFT)
	_mouse("guard", MOUSE_BUTTON_RIGHT)
	_key("thrust", KEY_T)
	_mouse("thrust", MOUSE_BUTTON_MIDDLE)
	_key("kick", KEY_V)
	_key("interact", KEY_E)
	_key("interact", KEY_F)
	_key("take_all", KEY_R)
	_key("inventory", KEY_TAB)
	_key("map", KEY_M)
	_key("ways_out", KEY_O)
	_key("treat", KEY_H)
	for i in 9:
		_key("quick_%d" % (i + 1), KEY_1 + i)
	_key("swap_last", KEY_Q)
	_key("weapon_1", KEY_F1)
	_key("weapon_2", KEY_F2)
	_key("weapon_3", KEY_F3)
	_key("weapon_4", KEY_F4)
	_key("restart", KEY_F9)
	_key("weapon_special", KEY_F9)
	_key("release_mouse", KEY_ESCAPE)


func _key(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventKey.new()
	e.physical_keycode = key
	InputMap.action_add_event(action, e)


func _mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventMouseButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)
