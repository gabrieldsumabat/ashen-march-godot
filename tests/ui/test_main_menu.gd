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


func when_a_campaign_is_waiting_then_the_menu_says_its_day_silver_and_mouths() -> void:
	var c := Campaign.new_game(3)
	c.day = 6
	c.coin = 42
	expect_eq(MainMenu._campaign_line(c), "Day 6 · 42 silver · %d mouths" % c.mouths())


func when_new_game_is_asked_over_a_campaign_then_it_asks_first() -> void:
	var m := _menu_with(Campaign.new_game(3))
	var saved: Campaign = Game.campaign
	Game.campaign = Campaign.new_game(4)
	m._ask_new_game()
	expect(m._overlay != null, "an overlay asks before the campaign is lost")
	expect_has(_buttons(m), "Start over")
	Game.campaign = saved
	m.free()
