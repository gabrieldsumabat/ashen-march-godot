extends TestCase
## The Order's and the Sultan's men (the user, 2026-12-02).


func when_the_order_sends_a_party_then_it_is_a_knight_two_men_at_arms_and_a_halberdier() -> void:
	var t: Dictionary = FactionDb.FACTIONS.order.templates[0]
	expect_eq(t.units, ["order_knight", "order_man_at_arms", "order_man_at_arms", "order_halberdier"])


func when_the_sultans_men_send_a_party_then_it_is_a_royal_mamluk_and_four_or_five_halqa() -> void:
	for t: Dictionary in FactionDb.FACTIONS.mamluks.templates:
		expect_eq(t.units[0], "royal_mamluk")
		var halqa := (t.units as Array).count("halqa")
		expect(halqa == 4 or halqa == 5, str(t.units))


func when_a_knight_or_royal_mamluk_comes_out_then_his_rank_is_rolled_four_or_five() -> void:
	var seen := {}
	for i in 40:
		for kind in ["order_knight", "royal_mamluk"]:
			var n := CombatRank.roll(kind, "", Dice.new(i))
			expect(n == 4 or n == 5, "%s %d" % [kind, n])
			seen[n] = true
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


func when_the_sultans_men_fight_then_the_halqa_harry_and_the_royal_mamluk_waits() -> void:
	var units: Array = ["royal_mamluk", "halqa", "halqa", "halqa", "halqa"]
	var roles := StrategyBook.roles_for(StrategyBook.HARRY, units, [true, true, true, true, true])
	expect_eq(roles[0], CombatRole.WAIT)
	expect(roles.count(CombatRole.HARRY) >= 3, str(roles))


func when_a_halberdier_chooses_his_foe_then_he_joins_his_knight() -> void:
	var near := {"dist": 2.0}
	var knights := {"dist": 4.0, "anchor_foe": true}
	expect_eq(FoeChoice.pick([near, knights], FoeChoice.TEAM), 1)


func when_a_man_at_arms_sees_his_knight_set_on_then_he_turns_to_that_foe() -> void:
	var near := {"dist": 2.0}
	var at_knight := {"dist": 4.5, "at_anchor": true}
	expect_eq(FoeChoice.pick([near, at_knight], FoeChoice.GUARD), 1)


func when_a_halqa_chooses_his_foe_then_he_pairs_up_on_one_a_fellow_is_on_alone() -> void:
	var free := {"dist": 2.0, "marks": 0}
	var one_on := {"dist": 3.5, "marks": 1}
	var crowded := {"dist": 1.0, "marks": 3}
	expect_eq(FoeChoice.pick([free, one_on, crowded], FoeChoice.PAIR), 1)


func when_a_halqa_chooses_his_foe_then_he_leaves_the_royal_mamluks_duel_to_him() -> void:
	expect_eq(FoeChoice.pick([{"dist": 1.0, "marks": 1, "duel_target": true}, {"dist": 5.0}], FoeChoice.PAIR), 1)


func when_a_royal_mamluk_goes_in_then_he_duels_the_strongest() -> void:
	var worn_knight := {"dist": 2.0, "strength": 1.5}
	var fresh_man := {"dist": 6.0, "strength": 3.0}
	expect_eq(FoeChoice.pick([worn_knight, fresh_man], FoeChoice.DUEL), 1)


func when_the_foe_is_worn_down_then_their_share_of_health_says_so() -> void:
	var a := Fighter.new()
	a.health = 20.0
	a.max_health = 100.0
	var b := Fighter.new()
	b.health = 30.0
	b.max_health = 100.0
	expect_near(PartyFight.foes_worn([a, b] as Array[Fighter]), 0.25, 0.001)
	expect(PartyFight.foes_worn([a, b] as Array[Fighter]) < PartyFight.ROYAL_GOES_IN)
	a.free()
	b.free()


func when_the_order_has_beaten_the_sultans_men_then_it_strips_them_loots_its_church_and_goes() -> void:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "south_ford"})
	var d := RaidDirector.new(raid, {FactionDb.HOST: 0.0, FactionDb.BANDITS: 0.0, FactionDb.THE_ORDER: 0.3, FactionDb.MAMLUKS: 0.3}, Dice.new(21))
	d.church.holder = FactionDb.THE_ORDER
	d.populate()
	var order: Warband = d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.THE_ORDER)[0]
	d.after_fight(order, order.pos, 0.0, 0.0, FactionDb.MAMLUKS)
	expect_eq(order.objective_kind(), StripObjective.KIND)
	expect_eq(order.after_strip, LootObjective.KIND)
	expect_eq(order.want, "church")
