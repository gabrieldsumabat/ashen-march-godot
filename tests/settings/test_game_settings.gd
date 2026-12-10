extends TestCase

const SCRATCH := "user://test_settings_scratch.json"


func _clear_scratch() -> void:
	DirAccess.remove_absolute(SCRATCH)
	DirAccess.remove_absolute(SCRATCH + SaveFile.BACKUP)


func when_nothing_is_saved_then_the_settings_are_the_defaults() -> void:
	var s := GameSettings.load_from("user://no_such_settings_file.json")
	expect_eq(s.value("fov"), 80.0)
	expect_eq(s.value("master"), 1.0)
	expect_eq(s.window, "windowed")
	expect_eq(s.codes("move_forward"), [KEY_W])


func when_a_number_is_set_out_of_range_then_it_is_held_within_it() -> void:
	var s := GameSettings.defaults()
	s.set_number("master", 1.7)
	s.set_number("fov", 20.0)
	s.set_number("mouse", 99.0)
	expect_eq(s.value("master"), 1.0)
	expect_eq(s.value("fov"), 60.0)
	expect_eq(s.value("mouse"), 4.0)


func when_settings_are_saved_and_read_back_then_they_are_the_same() -> void:
	var s := GameSettings.defaults()
	s.set_number("music", 0.3)
	s.set_number("fov", 95.0)
	s.set_flag("invert_mouse", true)
	s.set_window("borderless")
	s.set_resolution(Vector2i(1920, 1080))
	s.bind("interact", KEY_G)
	expect(s.save_to(SCRATCH))
	var back := GameSettings.load_from(SCRATCH)
	_clear_scratch()
	expect_near(back.value("music"), 0.3, 0.0001)
	expect_eq(back.value("fov"), 95.0)
	expect(back.flag("invert_mouse"))
	expect_eq(back.window, "borderless")
	expect_eq(back.resolution, Vector2i(1920, 1080))
	expect_eq(back.codes("interact"), [KEY_G])


func when_the_file_is_not_settings_then_the_defaults_are_used() -> void:
	var f := FileAccess.open(SCRATCH, FileAccess.WRITE)
	f.store_string("not json at all {")
	f.close()
	var s := GameSettings.load_from(SCRATCH)
	_clear_scratch()
	expect_eq(s.value("fov"), 80.0)


func when_values_are_of_the_wrong_kind_then_each_falls_back_to_its_default() -> void:
	var s := GameSettings.from_dict({"numbers": {"fov": "wide", "master": 0.5}, "flags": {"vsync": "yes"},
		"window": "huge", "resolution": [123, 45], "keys": {"attack": "click", "launch_rockets": [KEY_X], "map": [KEY_ESCAPE]}})
	expect_eq(s.value("fov"), 80.0)
	expect_eq(s.value("master"), 0.5)
	expect(s.flag("vsync"))
	expect_eq(s.window, "windowed")
	expect_eq(s.resolution, GameSettings.DEFAULT_RESOLUTION)
	expect_eq(s.codes("attack"), [-MOUSE_BUTTON_LEFT])
	expect_false(s.keys.has("launch_rockets"))
	expect_eq(s.codes("map"), [KEY_M], "Esc is never bound")


func when_a_key_is_bound_then_the_action_has_that_key_alone() -> void:
	var s := GameSettings.defaults()
	expect_eq(s.bind("crouch", KEY_Z), "")
	expect_eq(s.codes("crouch"), [KEY_Z])


func when_a_key_another_action_had_is_bound_then_that_action_takes_the_old_key() -> void:
	var s := GameSettings.defaults()
	expect_eq(s.bind("take_all", KEY_M), "map")
	expect_eq(s.codes("take_all"), [KEY_M])
	expect_eq(s.codes("map"), [KEY_R], "the two swap")


func when_the_other_action_keeps_a_second_key_then_it_keeps_only_that() -> void:
	var s := GameSettings.defaults()
	s.bind("treat", KEY_F)
	expect_eq(s.codes("interact"), [KEY_E])
	expect_eq(s.codes("treat"), [KEY_F])


func when_escape_is_bound_then_nothing_changes() -> void:
	var s := GameSettings.defaults()
	expect_ne(GameSettings.why_not_bind(KEY_ESCAPE), "")
	s.bind("map", KEY_ESCAPE)
	expect_eq(s.codes("map"), [KEY_M])


func when_keys_are_reset_then_every_action_has_its_first_keys_again() -> void:
	var s := GameSettings.defaults()
	s.bind("move_forward", KEY_UP)
	s.reset_keys()
	expect_eq(s.codes("move_forward"), [KEY_W])
	expect_eq(s.codes("crouch"), [KEY_C, KEY_CTRL])


func when_every_action_starts_then_no_two_share_a_key() -> void:
	var seen := {}
	for b in GameSettings.BINDINGS:
		for c in b[2]:
			expect_false(seen.has(c), "%s and %s share a key" % [b[0], seen.get(c, "")])
			seen[c] = b[0]


func when_a_volume_is_nothing_then_it_is_silent_and_full_is_as_made() -> void:
	expect_eq(GameSettings.volume_db(0.0), GameSettings.SILENT_DB)
	expect_near(GameSettings.volume_db(1.0), 0.0, 0.0001)
	expect(GameSettings.volume_db(0.5) < -6.0, "half the slider sounds about half as loud")


func when_a_settings_file_was_written_by_hand_as_the_game_always_wrote_it_then_it_still_loads() -> void:
	var f := FileAccess.open(SCRATCH, FileAccess.WRITE)
	f.store_string('{\n\t"numbers": {"fov": 90.0, "master": 0.4},\n\t"flags": {"vsync": false},\n\t"window": "fullscreen",\n\t"resolution": [1920, 1080],\n\t"keys": {"map": [77, 9]}\n}')
	f.close()
	var s := GameSettings.load_from(SCRATCH)
	_clear_scratch()
	expect_eq(s.value("fov"), 90.0)
	expect_near(s.value("master"), 0.4, 0.0001)
	expect_false(s.flag("vsync"))
	expect_eq(s.window, "fullscreen")
	expect_eq(s.resolution, Vector2i(1920, 1080))
	expect_eq(s.codes("map"), [77, 9])


func when_settings_are_saved_over_old_ones_then_the_old_are_kept_beside_them() -> void:
	var s := GameSettings.defaults()
	s.set_number("fov", 70.0)
	expect(s.save_to(SCRATCH))
	s.set_number("fov", 100.0)
	expect(s.save_to(SCRATCH))
	var kept := GameSettings.load_from(SCRATCH + SaveFile.BACKUP)
	var now := GameSettings.load_from(SCRATCH)
	_clear_scratch()
	expect_eq(kept.value("fov"), 70.0)
	expect_eq(now.value("fov"), 100.0)
