extends TestCase


func _fell(map_id := "dunmere", by := FactionDb.BANDITS) -> RaidResult:
	var r := RaidResult.new()
	r.map_id = map_id
	r.outcome = RaidOutcome.DIED
	r.killed_by = by
	return r


func when_a_campaign_begins_then_it_is_softcore_unless_hardcore_is_chosen() -> void:
	expect_eq(Campaign.new_game(3).mode, RunMode.SOFTCORE, "the mode of a new game by default")
	expect_eq(Campaign.new_game(3, RunMode.HARDCORE).mode, RunMode.HARDCORE, "the mode of a hardcore new game")
	expect_eq(Campaign.new_game(3, "nightmare").mode, RunMode.SOFTCORE, "the mode when an unknown one is asked for")


func when_a_softcore_campaign_falls_then_the_kit_is_lost_and_it_goes_on() -> void:
	var c := Campaign.new_game(3)
	c.apply_raid_result(_fell())
	expect_false(c.is_over())
	expect(c.loadout.item_in("weapon") == null, "the kit is lost")


func when_a_hardcore_campaign_falls_then_it_is_over() -> void:
	var c := Campaign.new_game(3, RunMode.HARDCORE)
	c.day = 9
	var lines := c.apply_raid_result(_fell("dunmere", FactionDb.HOST))
	expect(c.is_over())
	expect_eq(c.fallen.day, 9, "the day a hardcore run ended on")
	expect_eq(c.fallen.map, "dunmere", "the map a hardcore run ended on")
	expect_eq(c.fallen.by, FactionDb.HOST, "who ended a hardcore run")
	expect(lines.any(func(l: String) -> bool: return l.contains("march ends")))


func when_a_hardcore_campaign_is_taken_by_the_order_then_it_pays_and_goes_on() -> void:
	var c := Campaign.new_game(3, RunMode.HARDCORE)
	c.apply_raid_result(_fell("dunmere", FactionDb.THE_ORDER))
	expect_false(c.is_over())


func when_a_hardcore_campaign_gets_out_then_it_goes_on() -> void:
	var c := Campaign.new_game(3, RunMode.HARDCORE)
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.outcome = RaidOutcome.EXTRACTED
	c.apply_raid_result(r)
	expect_false(c.is_over())


func when_a_hardcore_game_was_closed_in_the_ruins_then_it_counts_as_a_fall() -> void:
	var c := Campaign.new_game(3, RunMode.HARDCORE)
	c.going_up()
	var back := Campaign.from_dict(c.to_dict())
	expect(back.left_in_the_ruins())
	expect(back.is_over())
	expect_eq(back.fallen.how, RaidOutcome.QUIT, "how a run ended by giving up reads in the save")
	expect_false(back.in_raid)


func when_a_softcore_game_was_closed_in_the_ruins_then_nothing_more_is_lost() -> void:
	var c := Campaign.new_game(3)
	c.going_up()
	var back := Campaign.from_dict(c.to_dict())
	expect_false(back.left_in_the_ruins())
	expect_false(back.is_over())
	expect_false(back.in_raid)
	expect(back.loadout.item_in("weapon") != null)


func when_a_raid_ends_then_the_campaign_is_no_longer_in_the_ruins() -> void:
	var c := Campaign.new_game(3, RunMode.HARDCORE)
	c.going_up()
	var r := RaidResult.new()
	r.outcome = RaidOutcome.EXTRACTED
	c.apply_raid_result(r)
	expect_false(c.in_raid)
	expect_false(c.left_in_the_ruins())


func when_a_fallen_run_is_saved_and_loaded_then_it_stays_fallen() -> void:
	var c := Campaign.new_game(3, RunMode.HARDCORE)
	c.apply_raid_result(_fell())
	var back := Campaign.from_dict(c.to_dict())
	expect_eq(back.mode, RunMode.HARDCORE, "the mode after saving and loading a hardcore run")
	expect(back.is_over())
	expect_eq(back.fallen.map, "dunmere", "the map a hardcore run ended on, after saving and loading")


func when_a_save_from_before_the_modes_is_loaded_then_it_is_softcore() -> void:
	var d := Campaign.new_game(3).to_dict()
	d.erase("mode")
	d.erase("in_raid")
	d.erase("fallen")
	var back := Campaign.from_dict(d)
	expect_eq(back.mode, RunMode.SOFTCORE)
	expect_false(back.is_over())


func when_a_softcore_save_claims_a_fall_then_it_is_not_over() -> void:
	var d := Campaign.new_game(3).to_dict()
	d.fallen = {"day": 4, "how": RaidOutcome.FELL}
	expect_false(Campaign.from_dict(d).is_over())


func when_a_run_has_ended_then_its_epitaph_says_where_when_and_to_whom() -> void:
	var c := Campaign.new_game(3, RunMode.HARDCORE)
	c.day = 9
	c.apply_raid_result(_fell("dunmere", FactionDb.HOST))
	var line := RunMode.epitaph(c)
	expect(line.begins_with("Fell on day 9 in %s, to " % MapDb.get_map("dunmere").name), line)
	expect(line.contains("1 raid,"), line)


func when_a_run_was_lost_by_closing_the_game_then_its_epitaph_says_so() -> void:
	var c := Campaign.new_game(3, RunMode.HARDCORE)
	c.going_up()
	c.left_in_the_ruins()
	expect(RunMode.epitaph(c).begins_with("Lost in the ruins on day 1"))
