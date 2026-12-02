extends TestCase


func when_any_kit_names_an_item_then_it_exists_and_fits_its_slot() -> void:
	for unit in UnitKits.KITS:
		var kit: Dictionary = UnitKits.KITS[unit]
		for slot in kit:
			expect_has(Loadout.SLOTS, slot, "%s slot %s" % [unit, slot])
			for choice in kit[slot]:
				if choice[0] == "":
					continue
				expect(ItemDb.has(choice[0]), "%s %s" % [unit, choice[0]])
				expect_eq(Loadout.slot_for(Item.make(choice[0])), slot, "%s %s goes in %s" % [unit, choice[0], slot])


func when_a_built_unit_is_listed_then_it_has_a_kit_with_a_weapon() -> void:
	for unit in FactionDb.UNITS:
		if FactionDb.UNITS[unit].get("built", false):
			expect(UnitKits.has(unit), unit)
			expect(UnitKits.KITS[unit].has("weapon"), unit + " weapon")


## Only the armoured kinds wear metal: a levy in mail would not match the man you fought.
func when_an_unarmoured_unit_is_kitted_then_it_wears_no_metal() -> void:
	var metal := ["nasal_helm", "kettle_helm", "bascinet", "great_helm", "mail_hauberk", "brigandine", "plate_harness", "mail_chausses", "plate_greaves"]
	for unit in ["levy", "thrall", "marauder", "raider"]:
		for slot in UnitKits.KITS[unit]:
			for choice in UnitKits.KITS[unit][slot]:
				expect_lacks(metal, choice[0], "%s wears %s" % [unit, choice[0]])


func when_a_knight_falls_then_his_body_holds_his_weapon_and_armour_worn_and_found() -> void:
	var gear := UnitKits.roll("knight", Dice.new(4))
	expect(gear.has("weapon") and gear.has("head") and gear.has("body") and gear.has("legs"))
	var sword: Item = gear.weapon
	expect(sword.found_in_raid)
	expect(sword.condition >= UnitKits.WEAR.x and sword.condition <= UnitKits.WEAR.y)


func when_a_body_is_added_with_gear_then_it_is_not_empty_until_the_gear_is_taken() -> void:
	var r := RaidSetup.create({"map_id": "dunmere", "seed": 2})
	var id := r.add_body(Vector2.ZERO, [] as Array[Item], "Levy", {"weapon": Item.found("hatchet")})
	var c := r.container(id)
	expect_false(c.is_empty())
	expect_eq(c.take_gear("weapon").id, "hatchet")
	expect(c.is_empty())


## A shield needs a hand free: only men who fight one-handed carry one, in every gang and side.
func when_any_kit_gives_a_shield_then_its_man_fights_one_handed() -> void:
	var kits: Array = []
	for unit in UnitKits.KITS:
		kits.append([unit, UnitKits.KITS[unit]])
	for faction in UnitKits.FACTION_KITS:
		for unit in UnitKits.FACTION_KITS[faction]:
			kits.append([unit, UnitKits.FACTION_KITS[faction][unit]])
	for unit in UnitKits.HOST_SETS:
		for grade in UnitKits.HOST_SETS[unit].grades:
			kits.append([unit, grade])
	for style in GangStyles.STYLES:
		for unit in GangStyles.STYLES[style].kits:
			kits.append([unit, GangStyles.STYLES[style].kits[unit]])
	var shields := 0
	for pair: Array in kits:
		for choice in (pair[1] as Dictionary).get("shield", []):
			if choice[0] == "":
				continue
			shields += 1
			expect_eq(ItemDb.def(choice[0]).get("cat", ""), "shield", choice[0])
			expect_lacks(RaiderRoster.TWO_HANDED, str(RaiderRoster.TYPES[pair[0]].weapon), "%s carries %s" % [pair[0], choice[0]])
	expect(shields > 10, "shields are about")


## His animations hold a weapon one way: men who fight one-handed never carry a two-handed weapon,
## and halberdiers and knights carry nothing else.
func when_any_kit_arms_a_man_then_the_weapon_fits_his_hands() -> void:
	var kits: Array = []
	for unit in UnitKits.KITS:
		kits.append([unit, UnitKits.KITS[unit]])
	for faction in UnitKits.FACTION_KITS:
		for unit in UnitKits.FACTION_KITS[faction]:
			kits.append([unit, UnitKits.FACTION_KITS[faction][unit]])
	for unit in UnitKits.HOST_SETS:
		for grade in UnitKits.HOST_SETS[unit].grades:
			kits.append([unit, grade])
	for style in GangStyles.STYLES:
		for unit in GangStyles.STYLES[style].kits:
			kits.append([unit, GangStyles.STYLES[style].kits[unit]])
	for pair: Array in kits:
		var two_handed_man := str(RaiderRoster.TYPES[pair[0]].weapon) in RaiderRoster.TWO_HANDED
		for choice in (pair[1] as Dictionary).get("weapon", []):
			if choice[0] != "":
				expect_eq(bool(ItemDb.def(choice[0]).get("two_hand", false)), two_handed_man, "%s with %s" % [pair[0], choice[0]])


func when_an_enemy_carries_a_shorter_lighter_weapon_then_his_reach_and_harm_shrink() -> void:
	var fit := UnitKits.fit(ItemDb.def("arming_sword"), ItemDb.def("seax"))
	expect(fit.reach < 1.0 and fit.harm < 1.0, str(fit))
	var big := UnitKits.fit(ItemDb.def("hatchet"), ItemDb.def("war_hammer"))
	expect(big.reach > 1.0 and big.harm > 1.0, str(big))
	var knife := UnitKits.fit(ItemDb.def("greatsword"), ItemDb.def("rusty_knife"))
	expect_near(knife.reach, UnitKits.REACH_SPAN.x, 0.001, "his arms only stretch so far")
	expect_near(knife.harm, UnitKits.HARM_SPAN.x, 0.001)


func when_a_party_is_dressed_then_its_leader_wears_his_rank() -> void:
	var b := Warband.of(FactionDb.BANDITS, ["marauder", "thrall"])
	b.leader_rank = LeaderRank.BOSS
	expect(UnitKits.overrides(b, "marauder", 0).has("body"), "a boss in mail")
	expect_false(UnitKits.overrides(b, "thrall", 1).has("body"), "his men as their kind")
	b.leader_rank = LeaderRank.LIEUTENANT
	expect_eq(UnitKits.overrides(b, "marauder", 0).head, UnitKits.LIEUTENANT_KIT.head)


func when_the_host_sends_men_then_each_class_comes_in_its_own_kit() -> void:
	var b := Warband.of(FactionDb.HOST, ["levy", "raider", "marauder", "halberdier", "knight"])
	for stage in 5:
		for i in 60:
			var dice := Dice.new(i * 11 + stage)
			var man_at_arms := UnitKits.roll("raider", dice, UnitKits.overrides(b, "raider", 1, stage))
			expect(man_at_arms.has("weapon") and (man_at_arms.weapon as Item).id in ["arming_sword", "falchion", "flanged_mace"], "a man-at-arms with a sword")
			expect(man_at_arms.has("shield"), "and a shield, at stage %d" % stage)
			expect(man_at_arms.has("head") and man_at_arms.has("body"), "in a helm and a coat")
			var halberdier := UnitKits.roll("halberdier", dice, UnitKits.overrides(b, "halberdier", 3, stage))
			expect((halberdier.weapon as Item).id in ["halberd", "billhook", "poleaxe"], "a halberdier with a polearm")
			expect_false(halberdier.has("shield"))
			expect(halberdier.has("head") and halberdier.has("body"), "in some armour")
			var knight := UnitKits.roll("knight", dice, UnitKits.overrides(b, "knight", 4, stage))
			expect((knight.body as Item).id in ["plate_harness", "brigandine"], "a knight in heavy armour")
			expect((knight.head as Item).id in ["great_helm", "bascinet"], (knight.head as Item).id)
			expect(UnitKits.two_handed("knight"), "a knight swings in both hands")


func when_the_host_knows_you_better_then_its_men_at_arms_wear_more_armour() -> void:
	var b := Warband.of(FactionDb.HOST, ["raider"])
	var mail := {}
	for stage in [1, 3]:
		var n := 0
		for i in 200:
			var kit := UnitKits.roll("raider", Dice.new(i), UnitKits.overrides(b, "raider", 0, stage))
			if str((kit.body as Item).def().get("armor", "none")) == "armored":
				n += 1
		mail[stage] = n
	expect(mail[1] < 40, "armed: padded coats (%d of 200 in mail)" % mail[1])
	expect(mail[3] > 160, "hunting you: mail (%d of 200)" % mail[3])


func when_the_host_does_not_know_you_then_its_levies_come_in_rags_and_never_in_mail() -> void:
	var b := Warband.of(FactionDb.HOST, ["levy", "levy"])
	var armour := {}
	for stage in 5:
		var worn := 0.0
		for i in 200:
			var kit := UnitKits.roll("levy", Dice.new(i * 7 + stage), UnitKits.overrides(b, "levy", 1, stage))
			for slot in ["head", "body", "legs"]:
				if kit.has(slot):
					worn += 1.0
					expect_false(str((kit[slot] as Item).def().get("armor", "none")) in ["armored", "super"], "a levy in mail at stage %d" % stage)
		armour[stage] = worn / 200.0
	expect(armour[0] < 0.7, "at first rags: %.2f pieces a man" % armour[0])
	expect(armour[2] > armour[0] + 0.8, "watched, padded coats and helms: %.2f against %.2f" % [armour[2], armour[0]])


func when_a_kind_is_asked_whether_it_fights_two_handed_then_its_usual_weapon_says() -> void:
	expect(UnitKits.two_handed("halberdier"))
	expect(UnitKits.two_handed("knight"))
	for unit in ["levy", "thrall", "marauder", "raider"]:
		expect_false(UnitKits.two_handed(unit), unit)


func when_a_side_has_its_own_shields_and_line_then_faction_db_says() -> void:
	expect_eq(FactionDb.shield_mark(FactionDb.THE_ORDER), "cross")
	expect_eq(FactionDb.shield_mark(FactionDb.HOST), "fess")
	expect_eq(FactionDb.shield_mark(FactionDb.BANDITS), "")
	expect_eq(FactionDb.shield_paint(FactionDb.BANDITS, Color.RED), Color.RED, "a gang's shields are its colour")
	expect_false(FactionDb.shield_paint(FactionDb.THE_ORDER, Color.RED) == Color.RED, "the Order's are white")
	expect_near(FactionDb.line_spacing(FactionDb.THE_ORDER, 1.5), 1.15, 0.001)
	expect_near(FactionDb.line_spacing(FactionDb.HOST, 1.5), 1.5, 0.001)


func when_an_enemy_carries_a_heavier_weapon_then_he_swings_it_slower() -> void:
	expect(UnitKits.fit(ItemDb.def("hatchet"), ItemDb.def("war_hammer")).pace < 1.0)
	expect(UnitKits.fit(ItemDb.def("arming_sword"), ItemDb.def("seax")).pace > 1.0)
	expect_near(UnitKits.fit(ItemDb.def("seax"), ItemDb.def("halberd")).pace, UnitKits.PACE_SPAN.x, 0.001)
