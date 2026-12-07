extends TestCase
## The settings screen and the pause menu, built by hand (smoke tests), on settings of their own so
## the player's are never touched.


func _with_own_settings(body: Callable) -> void:
	var saved: GameSettings = Options.settings
	Options.settings = GameSettings.defaults()
	body.call()
	Options.settings = saved
	Options.apply()


func when_each_page_is_shown_then_it_builds() -> void:
	_with_own_settings(func() -> void:
		var s := SettingsScreen.new()
		s._ready()
		for pg in SettingsScreen.PAGES:
			s._show(pg[0])
			expect(s._body.get_child_count() > 0, "the %s page is empty" % pg[0])
		s.free())


func when_a_key_is_pressed_while_one_is_wanted_then_it_is_bound() -> void:
	_with_own_settings(func() -> void:
		var s := SettingsScreen.new()
		s._ready()
		s._show("keys")
		s._listening = "map"
		var e := InputEventKey.new()
		e.physical_keycode = KEY_J
		e.pressed = true
		s._input(e)
		expect_eq(Options.settings.codes("map"), [KEY_J])
		expect_eq(s._listening, "")
		s.free())


func when_escape_is_pressed_while_a_key_is_wanted_then_nothing_is_bound() -> void:
	_with_own_settings(func() -> void:
		var s := SettingsScreen.new()
		s._ready()
		s._show("keys")
		s._listening = "map"
		var e := InputEventKey.new()
		e.physical_keycode = KEY_ESCAPE
		e.pressed = true
		s._input(e)
		expect_eq(Options.settings.codes("map"), [KEY_M])
		s.free())


func when_the_pause_menu_opens_in_the_camp_then_it_offers_the_main_menu() -> void:
	var m := PauseMenu.new()
	m._ready()
	var texts: Array[String] = []
	for b in m.find_children("*", "Button", true, false):
		texts.append((b as Button).text)
	expect_has(texts, "Settings")
	expect_has(texts, "Main menu")
	m.free()


func when_the_pause_menu_opens_in_a_raid_then_it_offers_no_way_out_but_the_exits() -> void:
	var m := PauseMenu.new()
	m.in_raid = true
	m._ready()
	var texts: Array[String] = []
	for b in m.find_children("*", "Button", true, false):
		texts.append((b as Button).text)
	expect_lacks(texts, "Main menu")
	expect_lacks(texts, "Quit the game")
	m.free()


func when_the_pause_menu_opens_in_the_tutorial_played_on_its_own_then_it_can_only_be_left() -> void:
	Game.tutorial = true
	var m := PauseMenu.new()
	m.in_raid = true
	m._ready()
	Game.tutorial = false
	var texts: Array[String] = []
	for b in m.find_children("*", "Button", true, false):
		texts.append((b as Button).text)
	expect_lacks(texts, "Skip the tutorial")
	expect_has(texts, "Main menu")
	m.free()


func when_the_pause_menu_opens_in_the_tutorial_then_it_can_be_skipped_or_left() -> void:
	Game.tutorial = true
	Game.tutorial_begins = true
	var m := PauseMenu.new()
	m.in_raid = true
	m._ready()
	Game.tutorial = false
	Game.tutorial_begins = false
	var texts: Array[String] = []
	for b in m.find_children("*", "Button", true, false):
		texts.append((b as Button).text)
	expect_has(texts, "Skip the tutorial")
	expect_has(texts, "Main menu")
	expect_lacks(texts, "Quit the game")
	m.free()
