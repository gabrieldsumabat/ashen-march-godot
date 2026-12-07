extends TestCase
## The main menu the game opens on. Built by hand, as the camp's tests build their screens.


func _menu_with(camp: Campaign) -> MainMenu:
	var saved: Campaign = Game.campaign
	Game.campaign = camp
	var m := MainMenu.new()
	m._ready()
	Game.campaign = saved
	return m


func _buttons(m: MainMenu) -> Array[String]:
	var out: Array[String] = []
	for b in m.find_children("*", "Button", true, false):
		out.append((b as Button).text)
	return out


func when_there_is_no_campaign_then_the_menu_offers_a_new_game_but_no_continue() -> void:
	var m := _menu_with(null)
	expect_lacks(_buttons(m), "Continue")
	expect_has(_buttons(m), "New game")
	expect_has(_buttons(m), "Quit")
	m.free()


func when_a_campaign_is_loaded_then_continue_comes_first() -> void:
	var m := _menu_with(Campaign.new_game(3))
	expect_eq(_buttons(m)[0], "Continue")
	m.free()


func when_a_campaign_is_waiting_then_the_menu_says_its_day_silver_mouths_and_mode() -> void:
	var c := Campaign.new_game(3, RunMode.HARDCORE)
	c.day = 6
	c.coin = 42
	expect_eq(MainMenu._campaign_line(c), "Day 6 · 42 silver · %d mouths · Hardcore" % c.mouths())


func when_a_hardcore_run_has_fallen_then_it_is_remembered_not_continued() -> void:
	var c := Campaign.new_game(3, RunMode.HARDCORE)
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.outcome = RaidOutcome.DIED
	c.apply_raid_result(r)
	var m := _menu_with(c)
	expect_lacks(_buttons(m), "Continue")
	var texts: Array[String] = []
	for l in m.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	expect_has(texts, RunMode.epitaph(c))
	m.free()


func when_a_new_game_is_asked_then_both_ways_to_play_are_offered_and_softcore_is_first_chosen() -> void:
	var m := _menu_with(null)
	m._ask_new_game()
	var cards := m._overlay.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.custom_minimum_size == MainMenu.CARD_SIZE)
	expect_eq(cards.size(), 2)
	expect_eq(m._mode, RunMode.SOFTCORE)
	(cards[1] as Button).pressed.emit()
	expect_eq(m._mode, RunMode.HARDCORE)
	m.free()


func when_a_hardcore_run_has_just_fallen_then_the_menu_tells_how_it_ended() -> void:
	var c := Campaign.new_game(3, RunMode.HARDCORE)
	var r := RaidResult.new()
	r.outcome = RaidOutcome.DIED
	c.apply_raid_result(r)
	var saved: Campaign = Game.campaign
	Game.campaign = c
	var m := MainMenu.new()
	m._ready()
	m.show_the_end({"lines": ["You fell in the ruins."]})
	expect(m._overlay != null)
	Game.campaign = saved
	m.free()


func when_new_game_is_asked_over_a_campaign_then_it_asks_first() -> void:
	var m := _menu_with(Campaign.new_game(3))
	var saved: Campaign = Game.campaign
	Game.campaign = Campaign.new_game(4)
	m._ask_new_game()
	expect(m._overlay != null, "an overlay asks before the campaign is lost")
	expect_has(_buttons(m), "Start over")
	Game.campaign = saved
	m.free()


func when_the_menu_opens_then_the_arena_is_offered_beside_a_new_game() -> void:
	for camp in [null, Campaign.new_game(3)]:
		var m := _menu_with(camp)
		var names := _buttons(m)
		expect_has(names, "Arena")
		expect_eq(names.find("Arena"), names.find("New game") + 1, "just after New game")
		m.free()


func when_a_new_game_is_asked_then_the_tutorial_is_offered_and_ticked_and_can_be_unticked() -> void:
	var m := _menu_with(null)
	m._ask_new_game()
	var ticks := m._overlay.find_children("*", "CheckBox", true, false)
	expect_eq(ticks.size(), 1)
	var tick := ticks[0] as CheckBox
	expect_eq(tick.text, MainMenu.TUTORIAL_CHOICE)
	expect(tick.button_pressed, "the tutorial is played unless it is unticked")
	tick.button_pressed = false
	expect_false(m._with_tutorial)
	m.free()


func when_a_way_to_play_is_picked_then_the_tutorial_stays_as_it_was_chosen() -> void:
	var m := _menu_with(null)
	m._ask_new_game()
	m._with_tutorial = false
	var cards := m._overlay.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.custom_minimum_size == MainMenu.CARD_SIZE)
	(cards[1] as Button).pressed.emit()
	var tick := m._overlay.find_children("*", "CheckBox", true, false)[0] as CheckBox
	expect_false(tick.button_pressed)
	m.free()


func when_the_menu_opens_then_the_tutorial_is_offered_on_its_own_after_the_arena() -> void:
	for camp in [null, Campaign.new_game(3)]:
		var m := _menu_with(camp)
		var names := _buttons(m)
		expect_eq(names.find("Tutorial"), names.find("Arena") + 1)
		m.free()
