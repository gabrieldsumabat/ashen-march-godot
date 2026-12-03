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


## His moves follow the weapon he carries: halberdiers and lieutenants carry nothing but two-handed
## weapons, and a man who takes up one (the fenmen's polearms, an Order knight's greatsword) carries no
## shield with it.
func when_any_kit_arms_a_man_then_the_weapon_fits_his_hands() -> void:
	var kits: Array = []
	for unit in UnitKits.KITS:
		kits.append([unit, UnitKits.KITS[unit]])
	for faction in UnitKits.FACTION_KITS:
		for unit in UnitKits.FACTION_KITS[faction]:
			kits.append([unit, UnitKits.FACTION_KITS[faction][unit]])
	for style in GangStyles.STYLES:
		for unit in GangStyles.STYLES[style].kits:
			kits.append([unit, GangStyles.STYLES[style].kits[unit]])
	for pair: Array in kits:
		var two_handed_man := str(RaiderRoster.TYPES[pair[0]].weapon) in RaiderRoster.TWO_HANDED
		var kit: Dictionary = pair[1]
		for choice in kit.get("weapon", []):
			if choice[0] != "" and two_handed_man:
				expect(bool(ItemDb.def(choice[0]).get("two_hand", false)), "%s with %s" % [pair[0], choice[0]])
		for i in 12:
			var rolled := UnitKits.roll(pair[0], Dice.new(i), kit)
			if rolled.has("weapon") and bool((rolled.weapon as Item).def().get("two_hand", false)):
				expect_false(rolled.has("shield"), "%s with %s and a shield" % [pair[0], (rolled.weapon as Item).id])


func when_a_party_is_dressed_then_its_leader_wears_his_rank() -> void:
	var b := Warband.of(FactionDb.BANDITS, ["marauder", "thrall"])
	b.leader_rank = LeaderRank.BOSS
	expect(UnitKits.overrides(b, "marauder", 0).has("body"), "a boss in mail")
	expect_false(UnitKits.overrides(b, "thrall", 1).has("body"), "his men as their kind")
	b.leader_rank = LeaderRank.LIEUTENANT
	expect_eq(UnitKits.overrides(b, "marauder", 0).head, UnitKits.LIEUTENANT_KIT.head)


func when_the_host_sends_a_man_then_his_kind_says_what_he_wears_whoever_knows_you() -> void:
	var b := Warband.of(FactionDb.HOST, ["host_captain", "host_man_at_arms", "host_halberdier", "host_levy"])
	for i in 60:
		var dice := Dice.new(i * 11)
		var levy := UnitKits.roll("host_levy", dice, UnitKits.overrides(b, "host_levy", 3))
		for slot in ["head", "body", "legs"]:
			if levy.has(slot):
				expect_false(str((levy[slot] as Item).def().get("armor", "none")) in ["armored", "super"], "a levy never in mail")
		var man_at_arms := UnitKits.roll("host_man_at_arms", dice, UnitKits.overrides(b, "host_man_at_arms", 1))
		expect_eq((man_at_arms.body as Item).id, "mail_hauberk", "a man-at-arms always in mail")
		expect(man_at_arms.has("shield") and man_at_arms.has("head"), "with a shield and a helm")
		var halberdier := UnitKits.roll("host_halberdier", dice, UnitKits.overrides(b, "host_halberdier", 2))
		expect((halberdier.weapon as Item).id in ["halberd", "billhook", "poleaxe"], "a halberdier with a polearm")
		expect_false(halberdier.has("shield"))
		var knight := UnitKits.roll("host_knight", dice, UnitKits.overrides(Warband.of(FactionDb.HOST, ["host_knight"]), "host_knight", 0))
		expect_eq((knight.body as Item).id, "plate_harness", "a knight always in plate")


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
