extends TestCase
## Builds every camp tab in different campaign states. These are smoke tests: they catch errors
## in building the UI, not how it looks (captures with tools/shot.gd do that). The runner works
## before the scene tree is running, so each screen's _ready is called by hand.

const TABS := ["kit", "today", "market", "quests", "build", "chronicle", "you", "raid"]


func _show(camp: Campaign, tab := "kit") -> CampScreen:
	camp.flags.intro_seen = true   # the intro saves the game; tests must never touch the real save
	Game.campaign = camp
	var s := CampScreen.new()
	s.tab = tab
	s._ready()
	return s


func _build_all(camp: Campaign) -> int:
	var saved: Campaign = Game.campaign
	var built := 0
	for t in TABS:
		var s := _show(camp, t)
		built += s.get_child_count()
		s.free()
	Game.campaign = saved
	return built


func when_a_new_campaign_is_shown_then_every_tab_builds() -> void:
	expect(_build_all(Campaign.new_game(3)) > 0)


func when_every_trader_is_open_and_quests_are_ready_then_every_tab_builds() -> void:
	var c := Campaign.new_game(4)
	c.day = 12
	for q in ["m_free_osric", "m_ransom_anselm", "m_black_tom", "m_teeth", "m_mouths"]:
		c.quests.done[q] = true
	c.stash.add(Item.found("tally", 6))
	c.coin = 5000
	expect(_build_all(c) > 0)


func when_the_journey_is_ready_then_every_tab_builds() -> void:
	var c := Campaign.new_game(5)
	c.larder = 500.0
	c.journey.cart_stage = Journey.CART_STAGES.size()
	c.flags.route_known = true
	c.departed = true
	expect(_build_all(c) > 0)


func when_the_kit_is_empty_and_the_stash_overflows_then_the_kit_tab_builds() -> void:
	var c := Campaign.new_game(6)
	c.loadout.lose_all_but_pouch()
	c.overflow.append(Item.make("goblet"))
	expect(_build_all(c) > 0)


func when_a_raid_summary_is_waiting_then_the_camp_shows_it_once() -> void:
	var saved: Campaign = Game.campaign
	Game.summary = {"outcome": RaidOutcome.DIED, "map": "Dunmere", "exit": "", "minutes": 4.0, "kills": 2, "freed": 0,
		"lines": ["Teeth: 2 of 3"], "morning": ["Everyone ate."]}
	var s := _show(Campaign.new_game(7))
	expect(Game.summary.is_empty())
	s.free()
	Game.campaign = saved


func when_every_trader_is_home_then_the_market_shows_all_their_services() -> void:
	var c := Campaign.new_game(4)
	c.day = 12
	for q in ["m_free_osric", "m_ransom_anselm", "m_black_tom"]:
		c.quests.done[q] = true
	c.works.levels["bench"] = Mending.BENCH_LEVEL
	c.progress.level = 3
	c.progress.take("deep_lungs")
	c.stash.add(Item.make("gilded_casket"))
	var saved: Campaign = Game.campaign
	var s := _show(c, "market")
	var panels := s.find_children("*", "TraderService", true, false)
	var services := 0
	for tid in TraderDb.ORDER:
		services += TraderDb.services(tid).size()
	expect_eq(panels.size(), services)
	s.free()
	Game.campaign = saved


func when_a_quest_is_talked_over_then_its_giver_says_every_line_and_it_closes() -> void:
	var c := Campaign.new_game(4)
	var saved: Campaign = Game.campaign
	var s := _show(c, "quests")
	s.talks.talk_quest(QuestDb.find("m_first_light"))
	var talks := s.find_children("*", "Conversation", true, false)
	expect_eq(talks.size(), 1)
	var conv: Conversation = talks[0]
	conv._ready()   # the runner works before the scene tree: _ready by hand
	expect_eq(conv.trader_id, "maud")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	for i in conv.lines.size() * 2:
		conv._input(click)   # a left click, wherever it lands
	expect(conv._i >= conv.lines.size(), "every line said")
	expect(conv.ending != null and conv.ending.get_parent() != null, "the objectives follow the last line")
	s.free()
	Game.campaign = saved


func when_a_line_has_had_time_to_come_then_it_shows_whole_to_its_last_mark() -> void:
	var c := Campaign.new_game(4)
	var saved: Campaign = Game.campaign
	var s := _show(c, "today")
	var conv := s.talks.talk("maud", [["plain", "Mind the third step. Everyone does."]])
	conv._ready()
	conv._process(30.0)
	expect_eq(conv._text.text, "“Mind the third step. Everyone does.”")
	expect(conv._text.visible_characters == -1 or conv._text.visible_characters >= conv._text.text.length(),
		"shows %d of %d" % [conv._text.visible_characters, conv._text.text.length()])
	s.free()
	Game.campaign = saved


func when_wounds_cost_more_silver_than_you_have_then_the_tend_button_is_greyed_with_why() -> void:
	var c := Campaign.new_game(4)
	c.take_wounds({"chest": 0.5}, false)
	c.coin = c.tending_cost() - 1
	var saved: Campaign = Game.campaign
	var s := _show(c)
	var b := TendingService.button(s)
	expect(b.disabled, "short of silver")
	expect_eq(b.tooltip_text, "Needs %d silver" % c.tending_cost())
	c.coin = c.tending_cost()
	expect_false(TendingService.button(s).disabled, "silver enough")
	s.free()
	Game.campaign = saved


func when_you_are_whole_then_the_tend_button_says_so_and_is_greyed() -> void:
	var c := Campaign.new_game(4)
	var saved: Campaign = Game.campaign
	var s := _show(c)
	var b := TendingService.button(s)
	expect(b.disabled, "nothing to tend")
	expect_eq(b.text, "You are whole")
	s.free()
	Game.campaign = saved


func when_the_story_is_turned_page_by_page_then_it_ends_only_after_the_last() -> void:
	var pages := StoryPages.new(Prologue.PAGES)
	var ended := [false]
	pages.finished.connect(func() -> void: ended[0] = true)
	expect(pages._back.disabled, "nothing before the first page")
	pages.turn(-1)
	expect_eq(pages.page, 0)
	for i in Prologue.PAGES.size() - 1:
		expect_eq(pages._next.text, "Next  ▶")
		pages.turn(1)
	expect(pages.on_last())
	expect_eq(pages._next.text, "Begin")
	expect_false(ended[0], "the last page is still to read")
	pages.turn(1)
	expect(ended[0])
	pages.free()
