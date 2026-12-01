class_name GameSettings
extends RefCounted
## The player's own settings, kept in a file of their own and never in a campaign's save: how loud
## the sound is, how the mouse turns you, how wide you see, the window, and the keys. Whatever is
## read back is checked: a number out of range is brought into it, and a value of the wrong kind,
## a window or size not offered, or an action nobody can bind falls back to its default.
## A key is its physical keycode; a mouse button is minus its button index.

## name -> [default, lowest, highest]
const NUMBERS := {
	"master": [1.0, 0.0, 1.0],
	"music": [1.0, 0.0, 1.0],
	"effects": [1.0, 0.0, 1.0],
	"mouse": [1.0, 0.25, 4.0],          # times the game's own turn for a move of the mouse
	"fov": [80.0, 60.0, 110.0],         # degrees, top to bottom
	"render_scale": [1.0, 0.5, 1.0],    # of the window's size, for the world in 3D
}
const FLAGS := {"vsync": true, "invert_mouse": false}
const WINDOWS := ["windowed", "borderless", "fullscreen"]
const WINDOW_NAMES := {"windowed": "Windowed", "borderless": "Borderless fullscreen", "fullscreen": "Fullscreen"}
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080),
	Vector2i(2560, 1440), Vector2i(3840, 2160)]
const DEFAULT_WINDOW := "windowed"
const DEFAULT_RESOLUTION := Vector2i(1600, 900)
## Kept for closing windows and menus: no action may take it.
const RESERVED := [KEY_ESCAPE]
const SILENT_DB := -80.0
## [action, what the settings call it, its keys at first], in the order the settings list them.
const BINDINGS := [
	["move_forward", "Forward", [KEY_W]],
	["move_back", "Back", [KEY_S]],
	["move_left", "Left", [KEY_A]],
	["move_right", "Right", [KEY_D]],
	["sprint", "Run", [KEY_SHIFT]],
	["crouch", "Crouch", [KEY_C, KEY_CTRL]],
	["dodge", "Dodge (with a direction) or jump", [KEY_SPACE]],
	["attack", "Strike (hold for a heavy)", [-MOUSE_BUTTON_LEFT]],
	["guard", "Guard", [-MOUSE_BUTTON_RIGHT]],
	["thrust", "Thrust", [KEY_T, -MOUSE_BUTTON_MIDDLE]],
	["interact", "Search, cut loose, close", [KEY_E, KEY_F]],
	["take_all", "Take everything", [KEY_R]],
	["inventory", "Your kit", [KEY_TAB]],
	["map", "Map", [KEY_M]],
	["ways_out", "Ways out", [KEY_O]],
	["treat", "Treat your worst hurt", [KEY_H]],
	["torch", "Torch out or away", [KEY_Q]],
	["quick_1", "Bandage", [KEY_1]],
	["quick_2", "Ligature", [KEY_2]],
	["quick_3", "Salve or poultice", [KEY_3]],
	["quick_4", "Splint", [KEY_4]],
	["quick_5", "Surgeon's roll", [KEY_5]],
	["quick_6", "Willow or poppy", [KEY_6]],
	["quick_7", "Drink", [KEY_7]],
	["quick_8", "Eat", [KEY_8]],
	["quick_9", "Whetstone", [KEY_9]],
]

var numbers := {}
var flags := {}
var window := DEFAULT_WINDOW
var resolution := DEFAULT_RESOLUTION
var keys := {}       # action -> Array of codes


static func defaults() -> GameSettings:
	var s := GameSettings.new()
	for n in NUMBERS:
		s.numbers[n] = float(NUMBERS[n][0])
	s.flags = FLAGS.duplicate()
	s.reset_keys()
	return s


func value(name: String) -> float:
	return float(numbers.get(name, NUMBERS[name][0]))


## Sets a number, held within its range.
func set_number(name: String, v: float) -> void:
	if NUMBERS.has(name):
		numbers[name] = clampf(v, float(NUMBERS[name][1]), float(NUMBERS[name][2]))


func flag(name: String) -> bool:
	return bool(flags.get(name, FLAGS.get(name, false)))


func set_flag(name: String, on: bool) -> void:
	if FLAGS.has(name):
		flags[name] = on


func set_window(mode: String) -> void:
	if mode in WINDOWS:
		window = mode


func set_resolution(size: Vector2i) -> void:
	if size in RESOLUTIONS:
		resolution = size


## How loud a bus plays for a slider's share: heard as about half as loud at half, silent at nothing.
static func volume_db(share: float) -> float:
	if share <= 0.001:
		return SILENT_DB
	return maxf(SILENT_DB, 40.0 * log(share) / log(10.0))


# ------------------------------------------------------------------ keys

static func label_of(action: String) -> String:
	for b in BINDINGS:
		if b[0] == action:
			return b[1]
	return action


static func first_keys(action: String) -> Array:
	for b in BINDINGS:
		if b[0] == action:
			return (b[2] as Array).duplicate()
	return []


static func bindable(action: String) -> bool:
	return BINDINGS.any(func(b: Array) -> bool: return b[0] == action)


func codes(action: String) -> Array:
	return keys.get(action, [])


## Why a code cannot be bound, or "" if it can.
static func why_not_bind(code: int) -> String:
	if code == 0:
		return "That key cannot be told apart"
	if code in RESERVED:
		return "Esc is kept for closing menus"
	return ""


## The action takes this code alone. If another action had it, that one loses it, and if that leaves
## it with no key it takes the one this action had first (the two swap). Returns the action that
## lost the code, or "" if none did (or the code cannot be bound).
func bind(action: String, code: int) -> String:
	if not bindable(action) or why_not_bind(code) != "":
		return ""
	var old: Array = codes(action)
	var lost := ""
	for other in keys:
		if other != action and code in keys[other]:
			lost = other
			(keys[other] as Array).erase(code)
			if (keys[other] as Array).is_empty() and not old.is_empty() and old[0] != code:
				keys[other] = [old[0]]
	keys[action] = [code]
	return lost


func reset_keys() -> void:
	keys = {}
	for b in BINDINGS:
		keys[b[0]] = (b[2] as Array).duplicate()


# ------------------------------------------------------------------ the file

func to_dict() -> Dictionary:
	return {"numbers": numbers.duplicate(), "flags": flags.duplicate(), "window": window,
		"resolution": [resolution.x, resolution.y], "keys": keys.duplicate(true)}


## Settings from what a file held, every value checked (see the class header).
static func from_dict(d: Dictionary) -> GameSettings:
	var s := defaults()
	var nums: Variant = d.get("numbers")
	if nums is Dictionary:
		for n in NUMBERS:
			var v: Variant = nums.get(n)
			if (v is float or v is int) and not is_nan(float(v)):
				s.set_number(n, float(v))
	var fl: Variant = d.get("flags")
	if fl is Dictionary:
		for n in FLAGS:
			if fl.get(n) is bool:
				s.flags[n] = fl[n]
	if d.get("window") is String:
		s.set_window(d.window)
	var res: Variant = d.get("resolution")
	if res is Array and (res as Array).size() == 2 and (res[0] is float or res[0] is int) and (res[1] is float or res[1] is int):
		s.set_resolution(Vector2i(int(res[0]), int(res[1])))
	var k: Variant = d.get("keys")
	if k is Dictionary:
		for action in k:
			if not bindable(str(action)) or not k[action] is Array:
				continue
			var got: Array = []
			for c in k[action]:
				if (c is float or c is int) and why_not_bind(int(c)) == "" and not int(c) in got:
					got.append(int(c))
			if not got.is_empty():
				s.keys[str(action)] = got
	return s


## The settings in a file, or the defaults if there is none or it cannot be read.
static func load_from(path: String) -> GameSettings:
	if not FileAccess.file_exists(path):
		return defaults()
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return defaults()
	return from_dict(json.data)


func save_to(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	return true
