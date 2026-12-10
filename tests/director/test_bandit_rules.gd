extends TestCase
## The bandits' own men and their gangs' ways (the user, 2026-12-02), and the odds a party weighs.


func when_a_bandit_is_made_then_his_rank_is_his_kinds_whatever_his_place() -> void:
	expect_eq(CombatRank.of("bandit_levy"), 1)
	expect_eq(CombatRank.of("bandit_thrall"), 1)
	expect_eq(CombatRank.of("bandit_marauder"), 1)
	expect_eq(CombatRank.of("bandit_raider"), 2)
	expect_eq(CombatRank.of("bandit_lieutenant", LeaderRank.LIEUTENANT), 3)
	expect_eq(CombatRank.of("bandit_boss", LeaderRank.BOSS), 4)


func when_a_bandit_is_made_then_his_body_is_sized_by_what_he_is() -> void:
	expect_eq(BodySize.rank_of("bandit_levy"), "man")
	expect_eq(BodySize.rank_of("bandit_raider"), "man_at_arms")
	expect_eq(BodySize.rank_of("bandit_lieutenant"), "lieutenant")
	expect_eq(BodySize.rank_of("bandit_boss"), "boss")


func when_a_bandit_lieutenant_is_armed_then_he_has_mail_and_a_polearm() -> void:
	for i in 10:
		var kit := UnitKits.roll("bandit_lieutenant", Dice.new(i))
		expect_eq((kit.body as Item).id, "mail_hauberk")
		expect(bool((kit.weapon as Item).def().get("two_hand", false)), (kit.weapon as Item).id)


func when_a_bandit_boss_is_armed_then_he_has_mail_and_a_kite_shield() -> void:
	for i in 10:
		var kit := UnitKits.roll("bandit_boss", Dice.new(i))
		expect_has(["mail_hauberk", "brigandine"], (kit.body as Item).id)
		expect_eq((kit.shield as Item).id, "kite_shield")


func when_a_thrall_is_armed_then_he_has_a_sack() -> void:
	for i in 10:
		expect_eq((UnitKits.roll("bandit_thrall", Dice.new(i)).pack as Item).id, "sack")


func when_a_party_of_deserters_is_made_then_its_ranks_come_to_five_at_most() -> void:
	for i in 60:
		var units := GangStyles.roll_units("deserters", Dice.new(i), 30)
		expect(BanditNerve.strength(units) <= 5, str(units))
		expect(units.size() >= 2, str(units))


func when_a_party_of_fenmen_is_made_then_it_is_three_marauders_with_polearms() -> void:
	for i in 20:
		var units := GangStyles.roll_units("fenmen", Dice.new(i), 30)
		expect_eq(units, ["bandit_marauder", "bandit_marauder", "bandit_marauder"] as Array[String])
		var kit := UnitKits.roll("bandit_marauder", Dice.new(i), GangStyles.kit_for("fenmen", "bandit_marauder"))
		expect_has(["billhook", "pitchfork", "boar_spear", "spear"], (kit.weapon as Item).id)
		expect_false(kit.has("shield"))


func when_a_party_of_brutes_is_made_then_it_is_two_men() -> void:
	for i in 30:
		var units := GangStyles.roll_units("brutes", Dice.new(i))
		expect_eq(units.size(), 2, str(units))


func when_knifemen_are_armed_then_they_carry_blades_and_no_armour() -> void:
	for i in 20:
		var kit := UnitKits.roll("bandit_levy", Dice.new(i), GangStyles.kit_for("knifemen", "bandit_levy"))
		expect(BlowRules.mix_of((kit.weapon as Item).def()).has("cut"), (kit.weapon as Item).id)
		expect_false(kit.has("head") or kit.has("shield"))


func when_the_rabble_is_armed_then_it_carries_clubs() -> void:
	for i in 20:
		var kit := UnitKits.roll("bandit_levy", Dice.new(i), GangStyles.kit_for("rabble", "bandit_levy"))
		expect_eq(BlowRules.mix_of((kit.weapon as Item).def()).keys(), ["blunt"])


func when_a_gang_loots_then_it_comes_for_its_own_kinds_goods() -> void:
	var takes := {"brutes": ["nails", "bearded_axe"], "knifemen": ["silver_ring"], "deserters": ["bearded_axe", "bandage"], "rabble": ["bread"],
		"crows": ["silver_ring", "bandage"], "fenmen": ["bread", "nails"]}
	var leaves := {"brutes": ["bread", "silver_ring"], "knifemen": ["bread", "nails"], "deserters": ["bread", "silver_ring"], "rabble": ["silver_ring", "nails"],
		"crows": ["bread", "bearded_axe"], "fenmen": ["silver_ring", "bandage"]}
	for style_id: String in GangStyles.STYLES:
		var wants: Array = GangStyles.style(style_id).wants
		expect_eq(wants.size(), 1, style_id)
		for id: String in takes[style_id]:
			expect(FactionDb.item_wanted(str(wants[0]), Item.make(id)), "%s take %s" % [style_id, id])
		for id: String in leaves[style_id]:
			expect_false(FactionDb.item_wanted(str(wants[0]), Item.make(id)), "%s leave %s" % [style_id, id])


func when_a_band_comes_for_something_then_the_places_named_for_it_are_places_that_keep_things() -> void:
	for want: String in FactionDb.WANTS:
		expect_false(FactionDb.places_for(want).is_empty(), want)
		for place: String in FactionDb.places_for(want):
			expect_has(LootTables.PLACES.keys(), place, "%s: %s" % [want, place])


func when_a_gang_comes_for_something_then_some_house_it_may_search_keeps_it() -> void:
	for style_id: String in GangStyles.STYLES:
		var want := str(GangStyles.style(style_id).wants[0])
		expect(FactionDb.places_for(want).any(func(place: String) -> bool: return place in LootObjective.HOUSES), style_id)


func when_the_odds_are_good_then_a_party_fights() -> void:
	expect_eq(BanditNerve.decide(GangStyles.style("deserters"), 5, 3, 0.0, false, false), BanditNerve.FIGHT)


func when_knifemen_are_evenly_matched_with_loot_then_they_run_for_it() -> void:
	expect_eq(BanditNerve.decide(GangStyles.style("knifemen"), 3, 3, 0.4, false, false), BanditNerve.FLEE)


func when_a_party_has_nothing_to_lose_and_poor_odds_then_it_goes_round() -> void:
	expect_eq(BanditNerve.decide(GangStyles.style("deserters"), 2, 6, 0.0, false, false), BanditNerve.AROUND)


func when_a_partys_sacks_are_full_then_it_wants_better_odds() -> void:
	var style := GangStyles.style("deserters")
	expect(BanditNerve.odds_needed(style, 1.0, false) > BanditNerve.odds_needed(style, 0.0, false))


func when_the_crows_see_a_fair_fight_of_their_own_then_they_wait_but_fall_on_a_busy_one() -> void:
	var crows := GangStyles.style("crows")
	expect_false(BanditNerve.decide(crows, 3, 3, 0.0, false, false) == BanditNerve.FIGHT)
	expect_eq(BanditNerve.decide(crows, 3, 3, 0.0, true, false), BanditNerve.FIGHT)


func when_a_party_is_already_fighting_then_it_fights_whatever_the_odds() -> void:
	expect_eq(BanditNerve.decide(GangStyles.style("knifemen"), 1, 20, 1.0, false, true), BanditNerve.FIGHT)


func when_a_lieutenant_fights_then_he_strikes_from_behind_his_men_and_a_boss_stands_among_them() -> void:
	var roles := StrategyBook.roles_for(StrategyBook.LINE, ["bandit_boss", "bandit_lieutenant", "bandit_raider"], [true, true, true])
	expect_eq(roles[0], CombatRole.LINE)
	expect_eq(roles[1], CombatRole.SECOND)


func when_knifemen_fight_then_they_stalk() -> void:
	var roles := StrategyBook.roles_for(StrategyBook.STALK, ["bandit_levy", "bandit_levy", "bandit_levy"], [true, true, true])
	expect_eq(roles, [CombatRole.STALK, CombatRole.STALK, CombatRole.STALK] as Array[String])


func when_a_boss_is_in_a_line_then_he_takes_its_middle() -> void:
	expect_eq(FormationSlots.into_the_middle([0, 1, 2], 0), [1, 0, 2] as Array[int])
	expect_eq(FormationSlots.into_the_middle([3, 1, 2, 0], 3), [1, 2, 3, 0] as Array[int])


func when_a_party_goes_round_a_threat_then_it_passes_on_the_far_side() -> void:
	var p := Detour.round(Vector2.ZERO, Vector2(10, 1), Vector2(40, 0))
	expect(p.y < 0.0, "the threat is a little to the south: it goes north of it (%s)" % p)
	var away := Detour.round(Vector2.ZERO, Vector2(10, 0), Vector2(-40, 0))
	expect(away.x < 0.0, "already going away: straight on")


func when_a_gang_meets_a_rival_near_even_then_it_wants_the_fight_and_less_so_far_off() -> void:
	var bold := GangStyles.style("brutes")
	var close := BanditNerve.fight_chance(bold, 4, 4, 0.0, false, BanditNerve.RIVAL, 0.0, BanditNerve.NEAR)
	var far := BanditNerve.fight_chance(bold, 4, 4, 0.0, false, BanditNerve.RIVAL, 0.0, BanditNerve.NOTICE)
	expect_eq(close, 1.0)
	expect(is_equal_approx(far, BanditNerve.FAR_SHARE), str(far))
	expect_eq(BanditNerve.fight_chance(bold, 2, 6, 0.0, false, BanditNerve.RIVAL, 0.0, BanditNerve.NEAR), 0.0, "no match for them")


func when_a_gang_meets_another_gangs_party_then_only_a_weaker_one_carrying_something_draws_it() -> void:
	var bold := {"nerve": 0.8}   # no daring: odds and prize alone
	expect_eq(BanditNerve.fight_chance(bold, 4, 4, 0.0, false, BanditNerve.GANG, 1.0, BanditNerve.NEAR), 0.0, "even: not worth the blood")
	expect_eq(BanditNerve.fight_chance(bold, 8, 3, 0.0, false, BanditNerve.GANG, 0.0, BanditNerve.NEAR), 0.0, "weaker but empty-handed")
	var rich := BanditNerve.fight_chance(bold, 8, 3, 0.0, false, BanditNerve.GANG, BanditNerve.PRIZE_FULL, BanditNerve.NEAR)
	var poor := BanditNerve.fight_chance(bold, 8, 3, 0.0, false, BanditNerve.GANG, BanditNerve.PRIZE_FULL * 0.25, BanditNerve.NEAR)
	expect(rich > poor and poor > 0.0, "%s %s" % [rich, poor])


func when_a_gang_meets_the_dukes_men_then_it_is_seldom_keen_whatever_the_odds() -> void:
	var bold := {"nerve": 0.8}
	expect_eq(BanditNerve.fight_chance(bold, 4, 4, 0.0, false, BanditNerve.HOST, 0.0, BanditNerve.NEAR), 0.0, "even odds")
	var best := BanditNerve.fight_chance(bold, 20, 2, 0.0, false, BanditNerve.HOST, 0.0, BanditNerve.NEAR)
	expect(is_equal_approx(best, BanditNerve.HOST_PULL), str(best))


func when_a_party_carries_a_good_share_of_its_cost_then_it_makes_off_with_it() -> void:
	var b := Warband.of(FactionDb.BANDITS, ["bandit_levy", "bandit_levy"])
	b.prices.assign([100.0, 100.0])
	expect_false(LootObjective.done(b), "empty-handed")
	var worth := 0.0
	while worth < GangBank.CASH_OUT * 200.0:
		var piece := _valuable()
		b.loot.append(piece)
		worth += piece.value()
	expect(LootObjective.done(b), "it carries %.0f" % worth)


func when_a_party_has_looted_a_long_while_then_it_goes_with_whatever_it_has() -> void:
	var b := Warband.of(FactionDb.BANDITS, ["bandit_levy", "bandit_levy"])
	b.prices.assign([1000.0, 1000.0])
	b.looted_for = LootObjective.STAY_MOST
	expect_false(LootObjective.done(b), "nothing to show yet")
	b.loot.append(_valuable())
	expect(LootObjective.done(b))


func when_a_gang_buys_a_man_then_his_kit_costs_it_what_it_is_worth() -> void:
	var bare := GangBank.RANK_PRICE * CombatRank.of("bandit_levy")
	var worn: Dictionary = UnitKits.KITS["bandit_levy"].duplicate()
	worn.merge(GangStyles.kit_for("deserters", "bandit_levy"), true)
	var kit := 0.0
	for slot: String in worn:
		var total := 0.0
		var weights := 0.0
		for choice: Array in worn[slot]:
			weights += float(choice[1])
			if str(choice[0]) != "":
				total += float(ItemDb.def(str(choice[0])).value) * float(choice[1])
		kit += total / weights
	expect(kit > 10.0, "his kit is worth something: %.0f" % kit)
	expect_near(GangBank.man_price("bandit_levy", "deserters"), bare + kit, 0.01, "his rank's price and all his kit is worth, nothing off")


func _valuable() -> Item:
	for id: String in ItemDb.ITEMS:
		if float(ItemDb.def(id).get("value", 0.0)) >= 20.0:
			return Item.make(id)
	return null


func when_brutes_and_fenmen_meet_an_even_party_with_a_small_edge_then_brutes_are_far_likelier_to_fall_on_it() -> void:
	var brutes := BanditNerve.fight_chance(GangStyles.style("brutes"), 5, 4, 0.0, false, BanditNerve.GANG, 0.0, BanditNerve.NEAR)
	var fenmen := BanditNerve.fight_chance(GangStyles.style("fenmen"), 5, 4, 0.0, false, BanditNerve.GANG, 0.0, BanditNerve.NEAR)
	expect(is_equal_approx(brutes, float(GangStyles.style("brutes").daring)), str(brutes))
	expect(brutes > fenmen * 5.0 and fenmen > 0.0, "%s %s" % [brutes, fenmen])
	var host := BanditNerve.fight_chance(GangStyles.style("brutes"), 5, 4, 0.0, false, BanditNerve.HOST, 0.0, BanditNerve.NEAR)
	expect(host < brutes, "the Duke's men are less worth it")
	expect_eq(BanditNerve.fight_chance(GangStyles.style("brutes"), 3, 4, 0.0, false, BanditNerve.GANG, 0.0, BanditNerve.NEAR), 0.0, "outnumbered, daring does not come in")


func when_every_gang_is_made_then_it_has_a_daring() -> void:
	for id: String in GangStyles.STYLES:
		expect(GangStyles.style(id).has("daring"), id)
