extends Node
## Autoload "Options": the player's settings (GameSettings), read at start from their own file and
## put into effect: the three volumes on the sound's buses, the window (never drawn faster than
## MOST_FPS), the 3D resolution and the keys. The player reads the mouse and the field of view from
## here (look, fov) and hears of any change (changed). Captures (--shot) leave the window as the project
## sets it.

signal changed

const PATH := "user://settings.json"
const MOST_FPS := 144           # the game never draws faster than this (the user, 2026-12-03: it held the GPU at its limit)

var settings := GameSettings.defaults()   # the file's, once loaded (_ready)
var saving := true     # the test runner turns this off: tests never write the player's settings


func _ready() -> void:
	settings = GameSettings.load_from(PATH)
	apply()


## Puts every setting into effect and tells whoever listens.
func apply() -> void:
	_apply_sound()
	_apply_window()
	Controls.use_keys(settings.keys)
	changed.emit()


func save() -> void:
	if saving:
		settings.save_to(PATH)


## How far the mouse turns you, against the game's own turn (1 is as made).
func look() -> float:
	return settings.value("mouse")


func fov() -> float:
	return settings.value("fov")


func invert_mouse() -> bool:
	return settings.flag("invert_mouse")


func _apply_sound() -> void:
	Sounds.setup()
	_bus_volume("Master", settings.value("master"))
	_bus_volume(Sounds.MUSIC, settings.value("music"))
	for bus in Sounds.EFFECTS:
		_bus_volume(bus, settings.value("effects"))


func _bus_volume(bus: String, share: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, GameSettings.volume_db(share))
	AudioServer.set_bus_mute(i, share <= 0.001)


func _apply_window() -> void:
	var root := get_tree().root if is_inside_tree() else null
	if root:
		root.scaling_3d_scale = settings.value("render_scale")
	if DisplayServer.get_name() == "headless" or Args.given("--shot"):
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.flag("vsync") else DisplayServer.VSYNC_DISABLED)
	if Engine.max_fps == 0 or Engine.max_fps > MOST_FPS:
		Engine.max_fps = MOST_FPS   # a lower cap given at launch (--max-fps) stands
	var mode := DisplayServer.WINDOW_MODE_WINDOWED
	match settings.window:
		"borderless":
			mode = DisplayServer.WINDOW_MODE_FULLSCREEN
		"fullscreen":
			mode = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	if mode != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var screen := DisplayServer.window_get_current_screen()
	var room := DisplayServer.screen_get_usable_rect(screen)
	var want := Vector2i(mini(settings.resolution.x, room.size.x), mini(settings.resolution.y, room.size.y))
	if DisplayServer.window_get_size() != want:
		DisplayServer.window_set_size(want)
		DisplayServer.window_set_position(room.position + (room.size - want) / 2)
