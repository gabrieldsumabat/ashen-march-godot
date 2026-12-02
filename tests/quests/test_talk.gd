extends TestCase


func _camp() -> Campaign:
	var c := Campaign.new_game(1)
	c.quests.done["m_first_light"] = true
	return c


func _line_ok(line: Variant, where: String) -> void:
	expect(line is Array and (line as Array).size() == 2, where)
	expect(str(line[0]) in PeopleDb.MOODS, "%s: mood %s" % [where, line[0]])
	expect(str(line[1]).strip_edges() != "", where)


func when_a_quest_is_ready_then_its_giver_greets_you_about_it() -> void:
	var c := _camp()
	c.larder = 40.0
	var g := Talk.greeting(c)
	expect_eq(g.who, "maud")
	expect_eq(g.text, PeopleDb.person("maud").greet.ready[0][1])


func when_the_larder_is_short_then_maud_speaks_of_it() -> void:
	var c := _camp()
	c.larder = 3.0
	var g := Talk.greeting(c)
	expect_eq([g.who, g.text], ["maud", PeopleDb.person("maud").greet.hungry[0][1]])


func when_you_were_carried_home_then_the_healer_speaks_once_he_is_here() -> void:
	var c := _camp()
	c.last_outcome = RaidOutcome.DIED
	expect_eq(Talk.greeting(c).who, "maud", "no healer yet: Maud")
	c.quests.done["m_ransom_anselm"] = true
	expect_eq(Talk.greeting(c).who, "anselm")


func when_nothing_presses_then_the_greeting_holds_all_day() -> void:
	var c := _camp()
	expect_eq(Talk.greeting(c), Talk.greeting(c))
	expect(str(Talk.greeting(c).text) != "")


func when_every_person_is_read_then_each_has_every_situation_in_good_moods() -> void:
	for tid in TraderDb.ORDER:
		var p := PeopleDb.person(tid)
		expect_false(p.is_empty(), tid)
		for situation in ["first", "morning", "ready", "hurt", "fell", "hungry", "nearly"]:
			expect(p.greet.has(situation), "%s greets when %s" % [tid, situation])
			for line in p.greet.get(situation, []):
				_line_ok(line, "%s %s" % [tid, situation])
		for kind in ["buy", "sell"]:
			for line in p.trade[kind]:
				_line_ok(line, "%s %s" % [tid, kind])


func when_every_quest_is_told_then_each_has_its_offer_nudge_and_done() -> void:
	for q in QuestDb.QUESTS:
		for stage in ["offer", "nudge", "done"]:
			var lines := Talk.quest(q, stage)
			expect_false(lines.is_empty(), "%s %s" % [q.id, stage])
			for line in lines:
				_line_ok(line, "%s %s" % [q.id, stage])


func when_a_days_contract_is_told_then_its_givers_word_comes_first() -> void:
	var c := _camp()
	var hunt: Array = c.quests.daily.filter(func(q: Dictionary) -> bool: return str(q.id).ends_with("_hunt"))
	expect_false(hunt.is_empty())
	var lines := Talk.quest(hunt[0], "offer")
	expect_eq(lines[0], QuestStory.DAILY.hunt.maud)
	expect_eq(lines[-1][1], hunt[0].text)


func when_a_rumour_is_told_then_it_carries_the_news_in_the_tellers_way() -> void:
	var told := Talk.rumour({"teller": "ysolde", "text": "The Tallymen hold the Reeve's Hall."})
	expect(told.contains("The Tallymen hold the Reeve's Hall."), told)
	expect(told != "The Tallymen hold the Reeve's Hall.", "she puts it her own way")
	expect_eq(told, Talk.rumour({"teller": "ysolde", "text": "The Tallymen hold the Reeve's Hall."}), "the same each time")
