extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func when_saved_and_loaded_then_the_campaign_comes_back() -> void:
	var c := _camp()
	c.day = 7
	c.coin = 333
	c.quests.done["m_teeth"] = true
	c.flags.route_known = true
	c.journey.cart_stage = 1
	var copy := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	expect_eq(copy.day, 7)
	expect_eq(copy.coin, 333)
	expect(copy.quests.is_done("m_teeth"))
	expect(copy.flags.get("route_known", false))
	expect_eq(copy.journey.cart_stage, 1)
	expect_eq(copy.loadout.item_in("weapon").id, "arming_sword")
	expect_eq(copy.survivors.size(), c.survivors.size())


func when_a_save_has_absurd_numbers_then_they_are_clamped() -> void:
	var c := Campaign.from_dict({"day": -5, "coin": -100, "cart_stage": 99})
	expect_eq(c.day, 1)
	expect_eq(c.coin, 0)
	expect_eq(c.journey.cart_stage, Journey.CART_STAGES.size())


func when_wounds_are_saved_then_they_load_back() -> void:
	var c := _camp()
	c.take_wounds({"belly": 0.4}, false)
	var again := Campaign.from_dict(c.to_dict())
	expect_near(float(again.wounds.belly), 0.4, 0.001)


func when_a_save_from_before_the_gangs_had_black_tom_dead_then_he_stays_dead_and_every_hold_has_a_band() -> void:
	var c := _camp()
	c.flags.bosses["black_tom"] = true
	var d := c.to_dict()
	(d.world as Dictionary).erase("gangs")
	var loaded := Campaign.from_dict(JSON.parse_string(JSON.stringify(d)))
	expect_eq(HallBosses.holder(loaded.flags.bosses), "", "nobody keeps the Reeve's Hall")
	for hold: String in Gangs.HOLDS:
		var g := loaded.world.gangs.at_hold(hold)
		expect(g != null, hold)
		expect_false(HallBosses.is_named(g.boss), g.boss)


func when_every_weapon_was_given_then_a_reloaded_campaign_does_not_give_it_again() -> void:
	var c := Campaign.new_game(1)
	expect(c.give_every_weapon() > 0)
	var loaded := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	expect_eq(loaded.give_every_weapon(), 0, "a second set of every weapon after loading the save")


func when_a_played_campaign_is_saved_and_loaded_then_loading_and_saving_it_again_changes_nothing() -> void:
	var c := Campaign.new_game(4, RunMode.HARDCORE)
	c.day = 12
	c.coin = 421
	c.larder = 9.5
	c.hungry_days = 1
	c.quests.done["m_teeth"] = true
	c.flags.route_known = true
	c.flags.met["osric"] = true
	c.stats.kills = 6
	c.take_wounds({"belly": 0.4}, false)
	c.note("A journal line.")
	c.last_outcome = RaidOutcome.DIED
	c.fallen = {"day": 12, "map": "dunmere", "by": FactionDb.HOST, "how": RaidOutcome.FELL}
	var first := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	var saved := first.to_dict()
	var second := Campaign.from_dict(JSON.parse_string(JSON.stringify(saved))).to_dict()
	for part in saved:
		expect_eq(JSON.stringify(second[part]), JSON.stringify(saved[part]), "the %s part changed when saved and loaded again" % part)
	expect_eq(second.keys().size(), saved.keys().size(), "a part of the save was lost")


func when_a_save_has_no_introductions_then_every_trader_already_here_is_known() -> void:
	var c := Campaign.from_dict({"day": 4})
	expect(c.flags.met.has("maud"), "Maud is here from the start")
	expect_false(c.flags.met.has("brand"), "Brand has not come")


func when_a_save_names_introductions_then_only_real_traders_are_kept() -> void:
	var c := Campaign.from_dict({"flags": {"met": {"maud": true, "nobody": true}}})
	expect_has(c.flags.met, "maud")
	expect_lacks(c.flags.met, "nobody")
	expect_lacks(c.flags.met, "ysolde", "a save that lists the met traders is not given more")


func when_a_save_carries_other_flags_then_only_the_kept_ones_survive() -> void:
	var c := Campaign.from_dict({"flags": {"route_known": true, "intro_seen": false, "junk": true}})
	expect_eq(c.flags.get("route_known"), true)
	expect_false(c.flags.has("intro_seen"), "a flag that is off is not kept")
	expect_false(c.flags.has("junk"))


func when_a_save_names_an_outcome_that_is_not_one_then_the_last_outcome_is_cleared() -> void:
	expect_eq(Campaign.from_dict({"last_outcome": RaidOutcome.EXTRACTED}).last_outcome, RaidOutcome.EXTRACTED)
	expect_eq(Campaign.from_dict({"last_outcome": "ascended"}).last_outcome, "")


func when_a_hardcore_save_has_a_fallen_record_then_its_text_is_cut_and_how_is_fell_or_quit() -> void:
	var long_name := "x".repeat(CampaignSave.MAX_FALLEN_TEXT + 30)
	var c := Campaign.from_dict({"mode": RunMode.HARDCORE, "fallen": {"day": 5, "map": long_name, "by": FactionDb.HOST, "how": "vanished"}})
	expect_eq(c.fallen.map.length(), CampaignSave.MAX_FALLEN_TEXT)
	expect_eq(c.fallen.how, RaidOutcome.FELL, "anything but quit reads as a fall")
	expect_eq(Campaign.from_dict({"mode": RunMode.HARDCORE, "fallen": {"how": RaidOutcome.QUIT}}).fallen.how, RaidOutcome.QUIT)


func when_a_softcore_save_has_a_fallen_record_then_it_is_ignored() -> void:
	var c := Campaign.from_dict({"mode": RunMode.SOFTCORE, "fallen": {"day": 5, "how": RaidOutcome.FELL}})
	expect(c.fallen.is_empty(), "only a hardcore run can have ended")


func when_survivors_are_saved_without_names_or_with_long_ones_then_they_are_skipped_or_cut() -> void:
	var c := Campaign.from_dict({"survivors": [{"name": ""}, "not a survivor", {"name": "y".repeat(CampaignSave.MAX_NAME_LENGTH + 10), "joined": 3}]})
	expect_eq(c.survivors.size(), 1)
	expect_eq(c.survivors[0].name.length(), CampaignSave.MAX_NAME_LENGTH)
	expect_eq(c.survivors[0].joined, 3)


func when_a_journal_is_saved_with_a_huge_line_then_the_line_is_cut() -> void:
	var c := Campaign.from_dict({"journal": ["z".repeat(CampaignSave.MAX_JOURNAL_LINE * 2)]})
	expect_eq(c.journal[0].length(), CampaignSave.MAX_JOURNAL_LINE)


const SAVE_BLOCKS := ["stash", "overflow", "loadout", "survivors", "trade", "quests", "world", "standing", "progress", "works",
	"flags", "stats", "chronicle", "wounds", "fallen", "last_outcome", "day", "coin", "larder", "in_raid", "mode", "hungry_days"]
const JUNK := [5, "text", [1, 2], null, {"x": [1]}]


func when_a_block_of_the_save_is_the_wrong_type_then_the_rest_of_the_save_still_loads() -> void:
	for key in SAVE_BLOCKS:
		for junk in JUNK:
			var d := {"journal": ["kept line"], "cart_stage": 1, "departed": true}
			d[key] = junk
			var c := Campaign.from_dict(d)
			expect_eq(c.journal.size(), 1, "%s as %s lost the journal:" % [key, str(junk)])
			expect_eq(c.journey.cart_stage, 1, "%s as %s lost the cart stage:" % [key, str(junk)])
			expect(c.departed, "%s as %s lost the departure" % [key, str(junk)])


func when_the_journal_is_wrong_typed_then_the_stats_still_load() -> void:
	for junk in JUNK:
		var c := Campaign.from_dict({"journal": junk, "stats": {"raids": 4}})
		expect_eq(c.stats.raids, 4, "a journal of %s lost the stats:" % str(junk))


func when_a_save_has_more_journal_lines_than_the_limit_then_the_newest_are_kept() -> void:
	var lines := []
	for i in Campaign.JOURNAL_LIMIT + 20:
		lines.append("line %d" % i)
	var c := Campaign.from_dict({"journal": lines})
	expect_eq(c.journal.size(), Campaign.JOURNAL_LIMIT, "journal size")
	expect_eq(c.journal.back(), "line %d" % (Campaign.JOURNAL_LIMIT + 19), "newest line")


func when_a_save_has_more_survivors_than_the_limit_then_only_the_limit_are_kept() -> void:
	var folk := []
	for i in CampaignSave.MAX_SURVIVORS + 20:
		folk.append({"name": "Soul %d" % i, "joined": 1})
	expect_eq(Campaign.from_dict({"survivors": folk}).survivors.size(), CampaignSave.MAX_SURVIVORS, "survivors kept")


func when_the_boss_and_rescue_flags_are_junk_then_the_other_flags_still_load() -> void:
	var c := Campaign.from_dict({"flags": {"bosses": 3, "rescued": "x", "route_known": true}})
	expect(c.flags.route_known, "route_known lost")
	expect(c.flags.bosses is Dictionary and c.flags.rescued is Dictionary, "bosses and rescued fall back to empty dictionaries")


func when_a_bosses_flag_is_a_number_in_a_save_without_gangs_then_it_loads() -> void:
	var c := Campaign.from_dict({"flags": {"bosses": 3}, "world": {}})
	expect(c.world.gangs.list.size() > 0, "the gangs are rolled afresh")


func when_a_quest_reward_grants_a_flag_then_it_survives_a_save() -> void:
	var granted: Array[String] = []
	for q in QuestDb.QUESTS:
		if q.reward.has("flag"):
			granted.append(str(q.reward.flag))
	expect(not granted.is_empty(), "some quest grants a flag")
	for flag in granted + CampaignSave.SET_BY_THE_GAME:
		var c := _camp()
		c.flags[flag] = true
		var copy := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
		expect(copy.flags.get(flag, false), "the flag %s was lost on load" % flag)
