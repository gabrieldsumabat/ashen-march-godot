extends TestCase
## Builds every camp tab in different campaign states. These are smoke tests: they catch errors
## in building the UI, not how it looks (captures with tools/shot.gd do that). The runner works
## before the scene tree is running, so each screen's _ready is called by hand.

const TABS := ["kit", "traders", "quests", "journey", "works", "raid"]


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
	c.medicine = 100.0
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
	Game.summary = {"outcome": "died", "map": "Dunmere", "exit": "", "minutes": 4.0, "kills": 2, "freed": 0,
		"lines": ["Teeth: 2 of 3"], "morning": ["Everyone ate."]}
	var s := _show(Campaign.new_game(7))
	expect(Game.summary.is_empty())
	s.free()
	Game.campaign = saved


func when_each_trader_is_chosen_then_their_page_builds_with_their_services() -> void:
	var c := Campaign.new_game(4)
	c.day = 12
	for q in ["m_free_osric", "m_ransom_anselm", "m_black_tom"]:
		c.quests.done[q] = true
	c.works.levels["bench"] = Mending.BENCH_LEVEL
	c.progress.level = 3
	c.progress.take("deep_lungs")
	c.stash.add(Item.make("gilded_casket"))
	var saved: Campaign = Game.campaign
	var was: String = TradersTab.chosen
	for tid in TraderDb.ORDER:
		TradersTab.chosen = tid
		var s := _show(c, "traders")
		var panels := s.find_children("*", "TraderService", true, false)
		expect_eq(panels.size(), TraderDb.services(tid).size(), tid)
		s.free()
	TradersTab.chosen = was
	Game.campaign = saved
