extends Node
## Autoload: registers the key layout at start (kept in code so it is easy to diff and change).
## The layout follows Vermintide's PC defaults: WASD, Space jump / dodge (with a sideways or
## backward direction), Ctrl crouch, Shift walk, LMB attack (hold: heavy), RMB block,
## RMB+LMB push, 1 melee, 2 ranged, 3 healing, 4 potion, 5 throwable, Q last weapon, E interact,
## R weapon special, F ability, T tag. F1-F4 pick a test melee weapon.

func _ready() -> void:
	_key("move_forward", KEY_W)
	_key("move_back", KEY_S)
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_key("dodge", KEY_SPACE)       # jump when standing or moving forward
	_key("crouch", KEY_CTRL)
	_key("walk", KEY_SHIFT)
	_mouse("attack", MOUSE_BUTTON_LEFT)
	_mouse("guard", MOUSE_BUTTON_RIGHT)
	_key("slot_melee", KEY_1)
	_key("slot_ranged", KEY_2)
	_key("slot_heal", KEY_3)
	_key("slot_potion", KEY_4)
	_key("slot_throw", KEY_5)
	_key("swap_last", KEY_Q)
	_key("interact", KEY_E)
	_key("inventory", KEY_TAB)
	_key("weapon_special", KEY_R)
	_key("ability", KEY_F)
	_key("tag", KEY_T)
	_key("weapon_1", KEY_F1)
	_key("weapon_2", KEY_F2)
	_key("weapon_3", KEY_F3)
	_key("weapon_4", KEY_F4)
	_key("restart", KEY_F9)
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
