extends TestCase
## The tutorial's day (Prologue): the ring, the scouts, the warning, the rout, and getting away.

const STANDING := {"scouts": 3}


func _drilled() -> Prologue:
	var p := Prologue.new()
	p.drill.skip_to("")
	return p


func _at_the_rout() -> Prologue:
	var p := Prologue.new()
	p.begin_fight()
	p.advance(0.1, {"scouts": 0})
	p.advance(0.1, {"warned": true})
	return p


func when_the_day_begins_then_it_is_in_the_ring_and_stays_there_while_the_drill_goes_on() -> void:
	var p := Prologue.new()
	expect_eq(p.stage, Prologue.RING)
	expect_eq(p.advance(60.0, STANDING), "")
	expect_eq(p.stage, Prologue.RING)


func when_the_drill_is_done_then_the_scouts_come_after_a_moment() -> void:
	var p := _drilled()
	expect_eq(p.advance(Prologue.HORN_AFTER - 1.0, STANDING), "", "not at once")
	expect_eq(p.advance(1.5, STANDING), Prologue.SKIRMISH)


func when_scouts_still_stand_then_the_skirmish_goes_on() -> void:
	var p := Prologue.new()
	p.begin_fight()
	expect_eq(p.advance(30.0, {"scouts": 1}), "")
	expect_eq(p.stage, Prologue.SKIRMISH)


func when_the_last_scout_is_down_then_your_own_scout_comes_running() -> void:
	var p := Prologue.new()
	p.begin_fight()
	expect_eq(p.advance(0.1, {"scouts": 0}), Prologue.WARNING)


func when_your_scout_reaches_you_then_the_host_comes() -> void:
	var p := Prologue.new()
	p.begin_fight()
	p.advance(0.1, {"scouts": 0})
	expect_eq(p.advance(1.0, {}), "", "he has not reached you yet")
	expect_eq(p.advance(0.1, {"warned": true}), Prologue.ROUT)


func when_your_scout_never_reaches_you_then_the_host_comes_all_the_same() -> void:
	var p := Prologue.new()
	p.begin_fight()
	p.advance(0.1, {"scouts": 0})
	expect_eq(p.advance(Prologue.WARNING_MOST + 0.1, {}), Prologue.ROUT)


func when_the_day_is_not_yet_lost_then_the_way_out_is_shut() -> void:
	var p := Prologue.new()
	expect_false(p.exit_open(), "in the ring")
	p.begin_fight()
	expect_false(p.exit_open(), "against the scouts")
	p.advance(60.0, {"scouts": 3, "at_exit": true})
	expect_eq(p.stage, Prologue.SKIRMISH, "standing in it takes you nowhere")


func when_you_stand_in_the_way_out_long_enough_in_the_rout_then_you_are_away() -> void:
	var p := _at_the_rout()
	expect(p.exit_open())
	expect_eq(p.advance(Prologue.LEAVE_TIME - 0.5, {"at_exit": true}), "")
	expect_near(p.leaving(), (Prologue.LEAVE_TIME - 0.5) / Prologue.LEAVE_TIME, 0.01)
	expect_eq(p.advance(1.0, {"at_exit": true}), Prologue.AWAY)


func when_you_step_out_of_the_way_out_then_leaving_begins_again() -> void:
	var p := _at_the_rout()
	p.advance(Prologue.LEAVE_TIME - 0.5, {"at_exit": true})
	p.advance(0.1, {"at_exit": false})
	expect_eq(p.leaving(), 0.0)
	expect_eq(p.advance(1.0, {"at_exit": true}), "")


func when_you_fall_in_the_fight_then_the_day_is_cut_short() -> void:
	for facts: Dictionary in [{"scouts": 3, "dead": true}, {"dead": true}]:
		var p := Prologue.new()
		p.begin_fight()
		expect_eq(p.advance(0.1, facts), Prologue.FELL)
	var routed := _at_the_rout()
	expect_eq(routed.advance(0.1, {"dead": true, "at_exit": true}), Prologue.FELL, "even in the way out")


func when_the_fight_is_begun_at_once_then_the_ring_is_done() -> void:
	var p := Prologue.new()
	p.begin_fight()
	expect(p.drill.finished())
	expect_eq(p.stage, Prologue.SKIRMISH)
	expect(p.in_fight())


func when_you_have_fallen_then_nothing_more_happens() -> void:
	var p := Prologue.new()
	p.begin_fight()
	p.advance(0.1, {"scouts": 3, "dead": true})
	expect_eq(p.advance(10.0, {"scouts": 0, "dead": true}), "")
	expect_eq(p.stage, Prologue.FELL)
	expect_false(p.in_fight())


func when_you_are_away_then_nothing_more_happens() -> void:
	var p := _at_the_rout()
	p.advance(Prologue.LEAVE_TIME + 0.1, {"at_exit": true})
	expect_eq(p.advance(10.0, {"dead": true}), "")
	expect_eq(p.stage, Prologue.AWAY)


func when_the_duke_sends_his_men_then_the_units_are_ones_the_game_can_stand_up() -> void:
	for unit: String in Prologue.COMPANY + Prologue.SCOUTS + Prologue.HOST:
		expect(Game.BUILT_UNITS.has(unit), unit)
	expect(Prologue.HOST_ON_YOU < Prologue.HOST.size(), "some of the host are left for the Company")


func when_the_host_comes_then_it_is_heavier_armed_than_the_scouts() -> void:
	var scouts := 0.0
	for unit: String in Prologue.SCOUTS:
		scouts = maxf(scouts, FactionDb.strength(unit))
	for unit: String in Prologue.HOST:
		expect(FactionDb.strength(unit) > scouts, unit)


func when_a_stage_of_the_fight_is_reached_then_it_has_a_goal_to_show() -> void:
	for stage: String in [Prologue.RING, Prologue.SKIRMISH, Prologue.WARNING, Prologue.ROUT]:
		var p := Prologue.new()
		p.stage = stage
		expect(p.goal() != "", stage)


func when_the_story_is_told_then_it_says_who_you_are_what_was_lost_and_where_you_are_going() -> void:
	var told := ""
	for page in Prologue.PAGES:
		told += str(page.text) + " "
	for word: String in ["mercenary", "Dunmere", "Duke", "wiped out", "south", "homeland"]:
		expect(told.contains(word), word)


func when_the_story_is_paged_then_every_page_has_a_title_a_few_words_and_something_to_look_at() -> void:
	expect(Prologue.PAGES.size() >= 3, "pages to turn, not one wall of text")
	for page in Prologue.PAGES:
		expect(str(page.title) != "", "a title")
		expect(str(page.text).length() <= 260, "%s is a few words, not a wall: %d" % [page.title, str(page.text).length()])
		expect(page.has("picture") or page.get("colours", false), "%s has a picture" % page.title)
		if page.has("picture"):
			expect(FileAccess.file_exists(StoryPages.PICTURES % page.picture), "%s is there" % page.picture)
