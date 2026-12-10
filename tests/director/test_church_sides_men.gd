extends TestCase
## The Order's and the Sultan's men (the user, 2026-12-02).


## A foe so far off with so many of the man's party on him.
func _foe(dist: float, marks := 0) -> FoeCandidate:
	var c := FoeCandidate.new()
	c.dist = dist
	c.marks = marks
	return c


func when_the_order_sends_a_party_then_it_is_a_knight_two_men_at_arms_and_a_halberdier() -> void:
	var t: Dictionary = FactionDb.FACTIONS.order.templates[0]
	expect_eq(t.units, ["order_knight", "order_man_at_arms", "order_man_at_arms", "order_halberdier"])


func when_the_sultans_men_send_a_party_then_it_is_a_royal_mamluk_and_four_halqa() -> void:
	for t: Dictionary in FactionDb.FACTIONS.mamluks.templates:
		expect_eq(t.units, ["royal_mamluk", "halqa", "halqa", "halqa", "halqa"])


func when_a_royal_mamluk_comes_out_then_his_rank_is_rolled_four_or_five_and_a_knight_is_always_five() -> void:
	var seen := {}
	for i in 40:
		var n := CombatRank.roll("royal_mamluk", "", Dice.new(i))
		expect(n == 4 or n == 5, "royal mamluk %d" % n)
		seen[n] = true
		expect_eq(CombatRank.roll("order_knight", "", Dice.new(i)), 5)
		expect_eq(CombatRank.roll("knight", "", Dice.new(i)), 5)
	expect_eq(seen.size(), 2, "both come up")
	expect_eq(CombatRank.of("order_man_at_arms"), 3)
	expect_eq(CombatRank.of("halqa"), 3)


func when_a_knight_takes_up_his_greatsword_then_he_leaves_his_shield() -> void:
	for i in 30:
		var kit := UnitKits.roll("order_knight", Dice.new(i))
		expect_eq((kit.body as Item).id, "plate_harness")
		if (kit.weapon as Item).id == "greatsword":
			expect_false(kit.has("shield"))
		else:
			expect_eq((kit.weapon as Item).id, "war_hammer")
			expect(kit.has("shield"), "a war hammer and a good shield")


func when_a_man_at_arms_is_armed_then_he_has_mail_a_kite_shield_and_a_sword_axe_or_mace() -> void:
	for i in 20:
		var kit := UnitKits.roll("order_man_at_arms", Dice.new(i))
		expect_eq((kit.body as Item).id, "mail_hauberk")
		expect_eq((kit.shield as Item).id, "kite_shield")
		expect_has(["arming_sword", "bearded_axe", "flanged_mace"], (kit.weapon as Item).id)


func when_a_halqa_or_royal_mamluk_is_armed_then_he_has_his_turban_helm_and_shield() -> void:
	for i in 20:
		var halqa := UnitKits.roll("halqa", Dice.new(i))
		expect_has(["sabre", "flanged_mace"], (halqa.weapon as Item).id)
		expect_eq((halqa.head as Item).id, "turban_helm")
		var royal := UnitKits.roll("royal_mamluk", Dice.new(i))
		expect_eq((royal.body as Item).id, "lamellar_coat")
		expect_eq((royal.shield as Item).id, "buckler")
		expect_has(["war_hammer", "flanged_mace"], (royal.weapon as Item).id)


func when_the_order_fights_then_its_knight_holds_the_middle_and_its_halberdier_strikes_over_him() -> void:
	var units: Array = FactionDb.FACTIONS.order.templates[0].units
	var b := Warband.of(FactionDb.THE_ORDER, units)
	expect_eq(b.captain(), -1, "the knight fights, he does not hang back")
	var roles := StrategyBook.roles_for(StrategyBook.LINE, units, [true, true, true, true])
	expect_eq(roles, [CombatRole.LINE, CombatRole.LINE, CombatRole.LINE, CombatRole.SECOND] as Array[String])


func when_the_sultans_men_fight_then_the_halqa_harry_and_the_royal_mamluk_presses_in() -> void:
	var units: Array = ["royal_mamluk", "halqa", "halqa", "halqa", "halqa"]
	var roles := StrategyBook.roles_for(StrategyBook.HARRY, units, [true, true, true, true, true])
	expect_eq(roles[0], CombatRole.PRESS)
	expect(roles.count(CombatRole.HARRY) >= 3, str(roles))


func when_a_halberdier_chooses_his_foe_then_he_teams_up_with_a_fellow() -> void:
	var near := _foe(2.0)
	var a_fellows := _foe(4.0, 1)
	expect_eq(FoeChoice.choose([near, a_fellows] as Array[FoeCandidate], FoeChoice.TEAM), 1)


func when_a_man_at_arms_chooses_his_foe_then_he_does_not_follow_his_knights() -> void:
	expect_eq(FoeChoice.intent_for("order_man_at_arms", StrategyBook.LINE), FoeChoice.SPREAD)


func when_a_halqa_chooses_his_foe_then_he_pairs_up_on_one_a_fellow_is_on_alone() -> void:
	var free := _foe(2.0)
	var one_on := _foe(3.5, 1)
	var crowded := _foe(1.0, 3)
	expect_eq(FoeChoice.choose([free, one_on, crowded] as Array[FoeCandidate], FoeChoice.PAIR), 1)


func when_a_halqa_chooses_his_foe_then_he_leaves_the_royal_mamluks_duel_to_him() -> void:
	var his_duel := _foe(1.0, 1)
	his_duel.duel_target = true
	expect_eq(FoeChoice.choose([his_duel, _foe(5.0)] as Array[FoeCandidate], FoeChoice.PAIR), 1)


func when_a_royal_mamluk_goes_in_then_he_duels_the_strongest() -> void:
	var worn_knight := _foe(2.0)
	worn_knight.strength = 1.5
	var fresh_man := _foe(6.0)
	fresh_man.strength = 3.0
	expect_eq(FoeChoice.choose([worn_knight, fresh_man] as Array[FoeCandidate], FoeChoice.DUEL), 1)


func when_a_bandit_walks_through_the_orders_fight_with_the_sultans_men_then_their_blows_pass_him_by() -> void:
	var knight := Raider.new()
	knight.side = "order"
	knight.team = "order0"
	var bandit := Raider.new()
	bandit.side = FactionDb.BANDITS
	bandit.team = "bandits3"
	var halqa := Raider.new()
	halqa.side = "mamluks"
	halqa.team = "mamluks1"
	expect(knight.spares(bandit), "the knight's blow passes the bandit by")
	expect(bandit.spares(knight), "and the bandit's the knight")
	expect_false(knight.spares(halqa), "the knight's blow lands on the Sultan's man")
	for r in [knight, bandit, halqa]:
		r.free()
