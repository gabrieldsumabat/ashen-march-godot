extends TestCase


func when_a_party_has_one_elite_and_fodder_then_it_is_elite_led() -> void:
	expect_eq(StrategyBook.composition(["halberdier", "levy", "levy"]), "elite_led")
	expect_eq(StrategyBook.composition(["knight"]), "lone_elite")
	expect_eq(StrategyBook.composition(["thrall", "levy"]), "fodder_pack")
	expect_eq(StrategyBook.composition(["levy"]), "lone")
	expect_eq(StrategyBook.composition(["wolf", "wolf"]), "beasts")


func when_bandits_pick_a_strategy_then_it_comes_from_their_playbook() -> void:
	var d := Dice.new(3)
	var allowed := StrategyBook.options_for("bandits", ["thrall", "levy"]).map(func(o: Array) -> String: return o[0])
	for i in 50:
		expect_has(allowed, StrategyBook.choose("bandits", ["thrall", "levy"], d))


func when_every_playbook_entry_is_checked_then_it_names_a_known_strategy() -> void:
	for f in StrategyBook.BOOK:
		expect(FactionDb.FACTIONS.has(f), f)
		for comp in StrategyBook.BOOK[f]:
			for o in StrategyBook.BOOK[f][comp]:
				expect(StrategyBook.STRATEGIES.has(o[0]), "%s/%s %s" % [f, comp, o[0]])
	for s in StrategyBook.STRATEGIES.values():
		expect(StrategyBook.TACTICS.has(s.tactic), s.tactic)


func when_a_party_rushes_then_everyone_presses() -> void:
	expect_eq(StrategyBook.roles_for("rush", ["levy", "levy", "thrall"], [true, true, true]), ["press", "press", "press"] as Array[String])


func when_a_party_flanks_then_one_presses_two_flank_and_the_rest_hold() -> void:
	var roles := StrategyBook.roles_for("flank", ["levy", "raider", "levy", "levy"], [true, true, true, true])
	expect_eq(roles[1], "press", "the elite takes the front")
	expect_eq(roles.count("flank"), 2)
	expect_eq(roles.count("hold"), 1)


func when_a_party_holds_a_line_then_elites_press_and_fodder_hold() -> void:
	var roles := StrategyBook.roles_for("line", ["halberdier", "marauder", "levy"], [true, true, true])
	expect_eq(roles, ["press", "hold", "hold"] as Array[String])


func when_a_member_is_dead_then_they_get_no_role() -> void:
	var roles := StrategyBook.roles_for("rush", ["levy", "levy"], [false, true])
	expect_eq(roles[0], "")
	expect_eq(roles[1], "press")


func when_a_party_is_timid_then_it_never_starts_a_fight() -> void:
	expect_near(StrategyBook.engage_range("rush", 0), 0.0, 0.0001)


func when_a_party_is_wary_then_you_must_come_close_before_it_commits() -> void:
	expect(StrategyBook.engage_range("line", 1) < StrategyBook.engage_range("line", 2))
	expect(StrategyBook.engage_range("line", 3) > StrategyBook.engage_range("line", 2))
