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
	expect_eq(Body.rank_of("bandit_levy"), "man")
	expect_eq(Body.rank_of("bandit_raider"), "man_at_arms")
	expect_eq(Body.rank_of("bandit_lieutenant"), "lieutenant")
	expect_eq(Body.rank_of("bandit_boss"), "boss")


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


func when_a_party_of_brutes_is_made_then_it_is_one_or_two_men() -> void:
	for i in 30:
		var units := GangStyles.roll_units("brutes", Dice.new(i))
		expect(units.size() >= 1 and units.size() <= 2, str(units))


func when_knifemen_are_armed_then_they_carry_blades_and_no_armour() -> void:
	for i in 20:
		var kit := UnitKits.roll("bandit_levy", Dice.new(i), GangStyles.kit_for("knifemen", "bandit_levy"))
		expect(BlowRules.mix_of((kit.weapon as Item).def()).has("cut"), (kit.weapon as Item).id)
		expect_false(kit.has("head") or kit.has("shield"))


func when_the_rabble_is_armed_then_it_carries_clubs() -> void:
	for i in 20:
		var kit := UnitKits.roll("bandit_levy", Dice.new(i), GangStyles.kit_for("rabble", "bandit_levy"))
		expect_eq(BlowRules.mix_of((kit.weapon as Item).def()).keys(), ["blunt"])


func when_each_gang_loots_then_it_comes_for_what_its_way_wants() -> void:
	expect(FactionDb.item_wanted("silver", Item.make("silver_ring")))
	expect_false(FactionDb.item_wanted("provisions", Item.make("nails")), "deserters leave stores")
	expect(FactionDb.item_wanted("kit", Item.make("bandage")), "crows take medicine")
	expect(FactionDb.item_wanted("forage", Item.make("nails")), "fenmen forage stores")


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
