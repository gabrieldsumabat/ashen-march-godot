extends TestCase


## A new game past its first step: you have been up and got out.
func _camp() -> Campaign:
	var c := Campaign.new_game(1)
	c.quests.done["m_first_light"] = true
	return c


func _result(outcome := RaidOutcome.EXTRACTED) -> RaidResult:
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.outcome = outcome
	r.exit_id = "old_road"
	return r


func when_the_game_starts_then_quests_of_absent_traders_are_locked() -> void:
	var c := _camp()
	expect_eq(c.quests.state(QuestDb.find("o_forge"), c), QuestState.LOCKED)
	expect_eq(c.quests.state(QuestDb.find("m_teeth"), c), QuestState.ACTIVE)


func when_a_quest_follows_another_then_it_stays_locked_until_that_is_done() -> void:
	var c := _camp()
	var q := QuestDb.find("m_black_tom")
	expect(c.quests.lock_reason(q, c).contains("Teeth"))
	c.quests.done["m_teeth"] = true
	expect_eq(c.quests.state(q, c), QuestState.ACTIVE)


func when_bandits_are_killed_in_dunmere_then_teeth_counts_them() -> void:
	var c := _camp()
	var r := _result()
	r.kills = [{"unit": "thrall", "faction": FactionDb.BANDITS, "boss": ""}, {"unit": "levy", "faction": FactionDb.HOST, "boss": ""}]
	c.quests.apply_raid(r, c)
	expect_eq(c.quests.objective_progress(QuestDb.find("m_teeth"), 0, c), Vector2i(1, 3))


# Kills count even if you die (as in the browser version); rescues only when you get out.
func when_the_raider_dies_then_kills_still_count_but_rescues_do_not() -> void:
	var c := _camp()
	var r := _result(RaidOutcome.DIED)
	r.kills = [{"unit": "thrall", "faction": FactionDb.BANDITS, "boss": ""}]
	r.freed = []
	c.quests.apply_raid(r, c)
	expect_eq(c.quests.objective_progress(QuestDb.find("m_teeth"), 0, c).x, 1)


func when_a_rescue_quest_is_active_then_its_named_captive_is_wanted() -> void:
	var c := _camp()
	var wanted := c.quests.captives_wanted(c)
	expect(wanted.has("osric"))
	expect_false(wanted.has(""), "a quest for anyone at all names nobody")
	c.quests.done["m_free_osric"] = true
	expect_false(c.quests.captives_wanted(c).has("osric"))


func when_osric_is_freed_and_brought_out_then_the_smith_quest_is_ready() -> void:
	var c := _camp()
	var r := _result()
	r.freed = [{"id": "osric", "name": "Osric the smith"}]
	c.quests.apply_raid(r, c)
	expect_eq(c.quests.state(QuestDb.find("m_free_osric"), c), QuestState.READY)


func when_a_locked_quest_sees_its_event_then_nothing_is_counted() -> void:
	var c := _camp()
	var r := _result()
	r.kills = [{"unit": "raider", "faction": FactionDb.BANDITS, "boss": "black_tom"}]
	c.quests.apply_raid(r, c)
	c.quests.done["m_teeth"] = true
	expect_eq(c.quests.state(QuestDb.find("m_black_tom"), c), QuestState.ACTIVE, "the kill came before the quest opened")


func when_found_items_are_in_the_stash_then_a_found_only_hand_in_is_ready() -> void:
	var c := _camp()
	c.day = 3
	c.stash.add(Item.make("tally", 6))
	var q := QuestDb.find("y_tallies")
	expect_eq(c.quests.state(q, c), QuestState.ACTIVE, "bought tallies don't count")
	c.stash.add(Item.found("tally", 6))
	expect_eq(c.quests.state(q, c), QuestState.READY)


func when_a_ready_quest_is_claimed_then_goods_go_and_rewards_come() -> void:
	var c := _camp()
	c.day = 3
	c.stash.add(Item.found("tally", 6))
	expect(c.quests.claim("y_tallies", c))
	expect_eq(c.stash.count("tally"), 0)
	expect_eq(c.stash.count("leather_belt"), 1)
	expect_eq(c.stash.count("leather"), 2)
	expect(c.quests.is_done("y_tallies"))
	expect(TradeOffer.barter("ysolde", TraderDb.opened_by("y_tallies")[0][1]).is_open(c), "and it opens Ysolde's rucksack barter")


func when_an_unready_quest_is_claimed_then_nothing_happens() -> void:
	var c := _camp()
	expect_false(c.quests.claim("m_teeth", c))
	expect_eq(c.coin, 150)


func when_the_ransom_is_paid_then_anselm_arrives() -> void:
	var c := _camp()
	c.quests.done["m_mouths"] = true
	c.coin = 250
	expect(c.quests.claim("m_ransom_anselm", c))
	expect_eq(c.coin, 50)
	expect(c.trade.is_unlocked("anselm", c))


func when_black_tom_dies_then_his_quest_completes_and_brand_can_be_freed() -> void:
	var c := _camp()
	c.quests.done["m_teeth"] = true
	var r := _result(RaidOutcome.DIED)
	r.kills = [{"unit": "raider", "faction": FactionDb.BANDITS, "boss": "black_tom"}]
	c.quests.apply_raid(r, c)
	expect(c.quests.claim("m_black_tom", c))
	expect(c.trade.is_unlocked("brand", c))


func when_the_drove_roads_quest_is_claimed_then_the_route_is_known() -> void:
	var c := _camp()
	c.day = 3
	c.quests.done["y_tallies"] = true
	c.quests.done["y_fair_deal"] = true
	c.stash.add(Item.found("route_map"))
	expect(c.quests.claim("y_route", c))
	expect(c.flags.get("route_known", false))


func when_a_day_passes_then_new_daily_contracts_replace_the_old() -> void:
	var c := _camp()
	var first: String = c.quests.daily[0].id
	c.end_day(Dice.new(2))
	expect_ne(c.quests.daily[0].id, first)
	for q in c.quests.daily:
		expect(DailyContracts.is_valid(q), "daily is well formed: %s" % q.id)


func when_a_loaded_daily_names_an_unknown_item_then_it_is_dropped() -> void:
	var log := QuestLog.new()
	log.load_from({"daily": [{"id": "d1_errand", "by": "maud", "objectives": [{"kind": "hand", "item": "unicorn", "n": 1}], "reward": {}}]})
	expect(log.daily.is_empty())


func when_every_quest_is_checked_then_its_references_are_real() -> void:
	for q in QuestDb.QUESTS:
		expect(TraderDb.TRADERS.has(q.by), q.id + " giver")
		if q.has("after"):
			expect_false(QuestDb.find(q.after).is_empty(), q.id + " after")
		for o in q.objectives:
			expect(QuestGoal.of(o.kind) != null, q.id + " kind " + str(o.kind))
			if o.has("item"):
				expect(ItemDb.has(o.item), q.id + " item")
			if o.has("faction"):
				expect(FactionDb.FACTIONS.has(o.faction), q.id + " faction")
			if o.has("boss"):
				expect(FactionDb.BOSSES.has(o.boss), q.id + " boss")
			if o.has("units"):
				for u in o.units:
					expect(FactionDb.UNITS.has(u), q.id + " unit")
		for pair in q.reward.get("items", []):
			expect(ItemDb.has(pair[0]), q.id + " reward")


func when_an_objective_is_described_then_the_text_is_not_empty() -> void:
	var log := QuestLog.new()
	for q in QuestDb.QUESTS:
		for o in q.objectives:
			expect(log.objective_text(o).length() > 4, q.id)


func when_a_boss_carries_proof_of_his_death_then_it_serves_the_quest_to_kill_him() -> void:
	expect_eq(QuestDb.quests_for_item("tom_seal"), ["m_black_tom"] as Array[String])


func when_a_quest_is_handed_in_then_its_quest_items_stop_turning_up() -> void:
	var c := _camp()
	expect_false(c.quests.spent_items().has("tom_seal"))
	c.quests.done["m_black_tom"] = true
	expect(c.quests.spent_items().has("tom_seal"))
	expect_false(c.quests.spent_items().has("reeve_key"), "only quest items: his key still drops")


func when_a_quest_gains_an_objective_after_a_save_then_its_new_objective_starts_at_nothing() -> void:
	var c := _camp()
	c.quests.load_from({"progress": {"o_forge": [1]}})
	var forge := c.quests.quest("o_forge")
	expect_eq(c.quests.objective_progress(forge, 0, c).x, 1, "the counted visit kept")
	expect_eq(c.quests.objective_progress(forge, 1, c).x, 0, "the objective the save never knew")


func when_the_active_quests_are_asked_for_then_locked_and_done_ones_are_left_out() -> void:
	var c := _camp()
	var ids := c.quests.active_quests(c).map(func(q: Dictionary) -> String: return q.id)
	expect_has(ids, "m_teeth", "an open quest")
	expect_lacks(ids, "o_forge", "its trader is not here")
	expect_lacks(ids, "m_first_light", "done")
	for q in c.quests.active_quests(c):
		expect_eq(c.quests.state(q, c), QuestState.ACTIVE, q.id)


func when_a_quest_save_has_a_junk_block_then_the_other_blocks_still_load() -> void:
	for key in ["done", "progress", "daily", "bounties"]:
		var q := QuestLog.new()
		var d := {"done": {"m_teeth": true}, "progress": {"m_teeth": [2]}, key: 5}
		q.load_from(d)
		if key != "done":
			expect(q.is_done("m_teeth"), "done with %s junk" % key)
		if key != "progress":
			expect_eq(q.progress.get("m_teeth"), [2], "progress with %s junk" % key)


func when_a_saved_contract_hunts_on_an_unknown_map_then_it_is_dropped() -> void:
	var c := Campaign.new_game(1)
	var q: Dictionary = c.quests.daily.filter(func(x: Dictionary) -> bool: return x.objectives[0].kind == "kill")[0].duplicate(true)
	expect(DailyContracts.is_valid(q), "a rolled hunt is valid")
	q.objectives[0].map = "atlantis"
	expect_false(DailyContracts.is_valid(q), "a hunt on a map nobody knows")
	q.objectives[0].erase("map")
	expect_false(DailyContracts.is_valid(q), "a hunt with no map")


func when_a_saved_trade_book_has_junk_then_it_loads_empty() -> void:
	var t := TradeBook.new()
	t.load_from({"bought": 5})
	expect(t.bought.is_empty(), "junk bought is none")
	t.load_from({"bought": {"bread": [1]}})
	expect_eq(t.bought.get("bread"), 0, "a junk count is none")
