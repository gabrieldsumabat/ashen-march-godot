extends TestCase


func when_a_party_has_one_elite_and_fodder_then_it_is_elite_led() -> void:
	expect_eq(StrategyBook.composition(["halberdier", "levy", "levy"]), "elite_led")
	expect_eq(StrategyBook.composition(["knight"]), "lone_elite")
	expect_eq(StrategyBook.composition(["thrall", "levy"]), "fodder_pack")
	expect_eq(StrategyBook.composition(["levy"]), "lone")


func when_bandits_pick_a_strategy_then_it_comes_from_their_playbook() -> void:
	var d := Dice.new(3)
	var allowed := StrategyBook.options_for(FactionDb.BANDITS, ["thrall", "levy"]).map(func(o: Array) -> String: return o[0])
	for i in 50:
		expect_has(allowed, StrategyBook.choose(FactionDb.BANDITS, ["thrall", "levy"], d))


func when_every_playbook_entry_is_checked_then_it_names_a_known_strategy() -> void:
	for f in StrategyBook.BOOK:
		expect(FactionDb.FACTIONS.has(f), f)
		for comp in StrategyBook.BOOK[f]:
			for o in StrategyBook.BOOK[f][comp]:
				expect(StrategyBook.STRATEGIES.has(o[0]), "%s/%s %s" % [f, comp, o[0]])
	for s in StrategyBook.STRATEGIES.values():
		expect(StrategyBook.TACTICS.has(s.tactic), s.tactic)


func when_a_party_rushes_then_everyone_presses() -> void:
	expect_eq(StrategyBook.roles_for(StrategyBook.RUSH, ["levy", "levy", "thrall"], [true, true, true]), ["press", "press", "press"] as Array[String])


func when_a_party_flanks_then_one_presses_two_flank_and_the_rest_hold() -> void:
	var roles := StrategyBook.roles_for(StrategyBook.FLANK, ["levy", "raider", "levy", "levy"], [true, true, true, true])
	expect_eq(roles[1], "press", "the elite takes the front")
	expect_eq(roles.count("flank"), 2)
	expect_eq(roles.count("hold"), 1)


func when_a_party_holds_a_line_then_its_men_stand_in_it_and_a_leader_stays_behind() -> void:
	var roles := StrategyBook.roles_for(StrategyBook.LINE, ["halberdier", "marauder", "levy"], [true, true, true])
	expect_eq(roles, ["line", "line", "line"] as Array[String])
	var led := StrategyBook.roles_for(StrategyBook.LINE, ["raider", "marauder", "thrall"], [true, true, true], 0)
	expect_eq(led, ["captain", "line", "line"] as Array[String])


func when_a_member_is_dead_then_they_get_no_role() -> void:
	var roles := StrategyBook.roles_for(StrategyBook.RUSH, ["levy", "levy"], [false, true])
	expect_eq(roles[0], "")
	expect_eq(roles[1], "press")


func when_a_party_is_timid_then_it_never_starts_a_fight() -> void:
	expect_near(StrategyBook.engage_range(StrategyBook.RUSH, Aggression.TIMID), 0.0, 0.0001)


func when_a_party_is_wary_then_you_must_crowd_it_before_it_commits() -> void:
	var r := StrategyBook.engage_range(StrategyBook.LINE, Aggression.WARY)
	expect(r > 2.0 and r < 10.0, "%.1f m" % r)


func when_a_party_is_bold_then_it_sets_on_you_as_soon_as_it_has_seen_you() -> void:
	expect_eq(StrategyBook.engage_range(StrategyBook.LINE, Aggression.BOLD), INF)
	expect_eq(StrategyBook.engage_range(StrategyBook.SKIRMISH, Aggression.SAVAGE), INF)


func when_the_man_in_front_falls_back_then_the_nearest_takes_his_part() -> void:
	var units := ["levy", "levy", "levy", "levy"]
	expect_eq(StrategyBook.roles_in_order(StrategyBook.FLANK, units, [0, 1, 2, 3]), ["press", "flank", "flank", "hold"] as Array[String])
	expect_eq(StrategyBook.roles_in_order(StrategyBook.FLANK, units, [3, 1, 2, 0]), ["hold", "flank", "flank", "press"] as Array[String])


func when_a_party_rushes_then_more_of_them_swing_at_once_than_when_it_holds_a_line() -> void:
	expect(StrategyBook.attackers(StrategyBook.RUSH, Aggression.BOLD) > StrategyBook.attackers(StrategyBook.LINE, Aggression.BOLD))


func when_a_party_is_savage_then_one_more_swings_at_once() -> void:
	expect_eq(StrategyBook.attackers(StrategyBook.LINE, Aggression.SAVAGE), StrategyBook.attackers(StrategyBook.LINE, Aggression.BOLD) + 1)


func when_any_party_fights_then_more_than_one_may_swing_at_you() -> void:
	for t in StrategyBook.TACTICS:
		expect(StrategyBook.attackers(t, Aggression.BOLD) >= 2, t)


func when_more_than_four_fight_then_the_rest_wait_their_turn_but_not_in_a_rush() -> void:
	var units := ["levy", "levy", "levy", "levy", "levy", "levy"]
	var roles := StrategyBook.roles_in_order(StrategyBook.FLANK, units, [0, 1, 2, 3, 4, 5])
	expect_eq(roles[4], "wait")
	expect_eq(roles[5], "wait")
	expect_eq(StrategyBook.roles_in_order(StrategyBook.RUSH, units, [0, 1, 2, 3, 4, 5])[5], "press")


func when_a_party_adopts_a_strategy_then_it_takes_the_tables_objective_and_tactic() -> void:
	for id in StrategyBook.STRATEGIES:
		var b := Warband.of(FactionDb.HOST, ["levy"])
		b.adopt(id)
		expect_eq(b.strategy, id)
		expect_eq(b.objective_kind(), StrategyBook.objective_of(id), "%s: the objective" % id)
		expect_eq(b.tactic, StrategyBook.tactic_of(id), "%s: the tactic" % id)


func when_a_party_adopts_a_strategy_with_a_tactic_then_the_objective_is_the_tables_and_the_tactic_its_own() -> void:
	var b := Warband.of(FactionDb.BANDITS, ["thrall"])
	b.adopt(StrategyBook.MANHUNT, StrategyBook.LINE)
	expect_eq(b.objective_kind(), HuntObjective.KIND)
	expect_eq(b.tactic, StrategyBook.LINE, "the manhunt of the table flanks; this one was told to line up")


func when_a_party_is_sent_hunting_then_it_hunts_the_place_and_is_savage() -> void:
	var b := Warband.of(FactionDb.HOST, ["levy"])
	b.adopt(StrategyBook.PATROL_LINE)
	b.send_hunting(Vector2(7, 9))
	expect_eq(b.objective_kind(), HuntObjective.KIND)
	expect_eq(b.hunt_point, Vector2(7, 9))
	expect_eq(b.aggression, Aggression.SAVAGE)
