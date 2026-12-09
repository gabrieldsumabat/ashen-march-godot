extends TestCase


func when_the_chains_are_read_then_each_side_has_six_quests_with_a_kill_quest_second_and_the_casket_last() -> void:
	for side: String in FactionDb.CHURCH_SIDES:
		var chain := WarQuests.chain(side)
		expect_eq(chain.size(), 6, side)
		var kill: Dictionary = chain[WarQuests.KILL_QUEST].objectives[0]
		expect_eq(kill.kind, "kill")
		expect_eq(kill.faction, WarQuests.against(side), "it is the other side you are sent to kill")
		var last: Dictionary = chain[WarQuests.CASKET_QUEST].objectives[0]
		expect_eq(last.item, WarQuests.CASKET)
		expect(not last.has("found"), "the casket may have lain in the cellar a while")


func when_a_quest_names_a_thing_then_the_thing_exists() -> void:
	for side: String in FactionDb.CHURCH_SIDES:
		for q: Dictionary in WarQuests.chain(side):
			for o: Dictionary in q.objectives:
				if o.kind == "hand":
					expect(ItemDb.has(str(o.item)), "%s asks for %s" % [q.id, o.item])
				expect(str(o.kind) in ["hand", "food", "kill", "kill_boss", "burn"], "%s: %s" % [q.id, o.kind])
			for pair: Array in q.gives:
				expect(ItemDb.has(str(pair[0])), "%s gives %s" % [q.id, pair[0]])
		for item: String in WarQuests.GEAR[side]:
			expect(ItemDb.has(item), "%s's kit: %s" % [side, item])


func when_quests_are_listed_then_every_id_and_name_is_its_own() -> void:
	var ids := {}
	for side: String in FactionDb.CHURCH_SIDES:
		for q: Dictionary in WarQuests.chain(side):
			expect(not ids.has(q.id), str(q.id))
			ids[q.id] = true
			expect_eq(WarQuests.find(q.id).name, q.name)
			expect(str(q.text).length() > 40, "%s has its giver's words" % q.id)
	expect(WarQuests.find("nothing").is_empty())


func when_things_to_fetch_are_listed_then_the_casket_is_not_among_them() -> void:
	var fetched := WarQuests.fetched_items()
	expect_eq(fetched.size(), 3)
	expect(not WarQuests.CASKET in fetched, "it has its own rule: on the map only while its quest is in hand")
