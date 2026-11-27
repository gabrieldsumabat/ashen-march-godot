extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func _next(c: Campaign) -> String:
	return str(CampAgenda.next_step(c).quest.id)


func when_a_new_game_starts_then_the_next_step_is_first_light() -> void:
	expect_eq(_next(_camp()), "m_first_light")


func when_first_light_is_done_then_the_next_step_moves_on() -> void:
	var c := _camp()
	c.quests.done["m_first_light"] = true
	expect_eq(_next(c), "m_mouths")


func when_the_next_step_waits_on_a_trader_then_an_open_one_comes_first() -> void:
	var c := _camp()
	for id in ["m_first_light", "m_mouths", "m_teeth", "m_free_osric"]:
		c.quests.done[id] = true
	expect_eq(_next(c), "o_forge", "Ysolde is not here until day 3, so her tallies wait and Osric's forge is next")


func when_a_quest_waits_on_a_trader_then_its_lock_says_what_brings_them() -> void:
	var c := _camp()
	expect_eq(c.quests.lock_reason(QuestDb.find("o_forge"), c), "Finish the quest The Smith")
	expect_eq(c.quests.lock_reason(QuestDb.find("y_tallies"), c), "Arrives on day 3")
	expect_eq(c.quests.lock_reason(QuestDb.find("m_mouths"), c), "Finish the quest First Light first")


func when_the_path_is_read_then_every_step_is_a_path_quest_that_follows_real_quests() -> void:
	var on_path := QuestDb.QUESTS.filter(func(q: Dictionary) -> bool: return q.get("path", false)).map(func(q: Dictionary) -> String: return q.id)
	expect_eq(on_path.size(), QuestDb.PATH.size())
	for id in QuestDb.PATH:
		var q := QuestDb.find(id)
		expect(q.get("path", false), id)
		expect(str(q.get("teaches", "")) != "", "%s teaches something" % id)
		if q.has("after"):
			expect_false(QuestDb.find(q.after).is_empty(), "%s follows %s" % [id, q.after])
	for id in QuestDb.ADDED_STEPS:
		expect(id in QuestDb.PATH, id)


func when_an_old_save_is_past_the_new_steps_then_they_count_done() -> void:
	var c := _camp()
	c.quests.done["y_route"] = true
	c.stats.extracted = 3
	var copy := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	for id in QuestDb.ADDED_STEPS:
		expect(copy.quests.is_done(id), id)
	expect_false(copy.quests.is_done("m_road_south"), "the end of the road is never given")


func when_an_old_save_never_got_out_then_first_light_waits() -> void:
	var copy := Campaign.from_dict(JSON.parse_string(JSON.stringify(_camp().to_dict())))
	expect_false(copy.quests.is_done("m_first_light"))


func when_a_barter_is_made_then_a_fair_deal_counts_it() -> void:
	var c := _camp()
	c.day = 3
	c.quests.done["y_tallies"] = true
	var q := QuestDb.find("y_fair_deal")
	expect_eq(c.quests.state(q, c), "active")
	for o in Market.offers(c):
		if o.trader == "maud" and o.item == "bread" and o.pay == "barter":
			for id in o.price:
				c.stash.add(Item.make(id, int(o.price[id])))
			expect(Market.take(o, c))
			break
	expect_eq(c.quests.state(q, c), "ready")


func when_the_new_kinds_are_read_then_they_follow_the_camp() -> void:
	var c := _camp()
	var work := {"kind": "work", "work": "bench", "n": 1}
	var talent := {"kind": "talent", "n": 1}
	var chest := {"kind": "medicine", "n": 6}
	var road := {"kind": "road", "need": "provisions"}
	expect_eq(QuestGoal.of("work").have(work, c, 0), 0)
	c.works.levels["bench"] = 1
	expect_eq(QuestGoal.of("work").have(work, c, 0), 1)
	expect_eq(QuestGoal.of("work").text(work), "Build Osric's Bench")
	expect_eq(QuestGoal.of("talent").have(talent, c, 0), c.progress.spent())
	c.medicine = 7.0
	expect_eq(QuestGoal.of("medicine").have(chest, c, 0), 7)
	expect_eq(QuestGoal.of("road").have(road, c, 0), 0)
	c.larder = float(c.journey.provisions_needed(c))
	expect_eq(QuestGoal.of("road").have(road, c, 0), 1)
