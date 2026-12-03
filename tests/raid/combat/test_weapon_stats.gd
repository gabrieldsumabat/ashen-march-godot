extends TestCase


func when_one_weapon_hits_harder_than_another_on_the_same_rig_then_its_blows_land_harder() -> void:
	expect(WeaponStats.harm_scale(ItemDb.def("war_hammer")) > WeaponStats.harm_scale(ItemDb.def("cudgel")))
	expect(WeaponStats.blow_harm(ItemDb.def("bearded_axe"), false) > WeaponStats.blow_harm(ItemDb.def("hatchet"), false))


func when_a_blade_is_dull_then_it_does_less_harm() -> void:
	var sword := ItemDb.def("arming_sword")
	expect(WeaponStats.harm_scale(sword, 0.3) < WeaponStats.harm_scale(sword, 1.0))


func when_a_heavy_blow_is_struck_then_it_does_more_than_a_light_one() -> void:
	for id in ["hatchet", "arming_sword", "halberd", "greatsword", "seax", "flanged_mace"]:
		expect(WeaponStats.blow_harm(ItemDb.def(id), true) > WeaponStats.blow_harm(ItemDb.def(id), false), id)


func when_a_rigs_reference_weapon_is_carried_then_it_reaches_as_far_as_the_rig() -> void:
	for rig: String in WeaponStats.RIG_REF:
		expect_near(WeaponStats.reach(ItemDb.def(WeaponStats.RIG_REF[rig])), float(Weapons.ALL[rig].view_reach), 0.001, rig)


func when_a_weapon_is_longer_then_it_reaches_further() -> void:
	expect(WeaponStats.reach(ItemDb.def("halberd")) > WeaponStats.reach(ItemDb.def("arming_sword")))
	expect(WeaponStats.reach(ItemDb.def("arming_sword")) > WeaponStats.reach(ItemDb.def("hatchet")))


func when_a_weapon_is_heavier_then_its_blows_take_longer() -> void:
	expect(WeaponStats.pace(ItemDb.def("war_hammer")) > WeaponStats.pace(ItemDb.def("flanged_mace")))
	expect(WeaponStats.pace(ItemDb.def("sabre")) < WeaponStats.pace(ItemDb.def("arming_sword")))


func when_an_enemy_carries_a_weapon_then_his_blows_are_that_weapons_as_yours_would_be() -> void:
	var r := Raider.new()
	r.kind = "levy"
	var seax := Item.make("seax")
	seax.condition = 0.6
	r.kit = {"weapon": seax}
	r._read_kind()
	var d := seax.def()
	expect_near(r.dmg_light, WeaponStats.blow_harm(d, false, 0.6), 0.001)
	expect_near(r.dmg_heavy, WeaponStats.blow_harm(d, true, 0.6), 0.001)
	expect_near(float(r.T.reach), WeaponStats.reach(d) + BlowReach.BODY, 0.001)
	expect_near(float(r.T.atk_pace), 1.0 / WeaponStats.pace(d), 0.001)
	r.free()


func when_a_levy_and_a_knight_carry_the_same_sword_then_they_strike_alike() -> void:
	var men: Array[Raider] = []
	for kind in ["levy", "knight"]:
		var r := Raider.new()
		r.kind = kind
		r.kit = {"weapon": Item.make("arming_sword")}
		r._read_kind()
		men.append(r)
	expect_near(men[0].dmg_light, men[1].dmg_light, 0.001)
	expect_near(men[0].dmg_heavy, men[1].dmg_heavy, 0.001)
	expect_near(float(men[0].T.reach), float(men[1].T.reach), 0.001)
	expect_near(float(men[0].T.atk_pace), float(men[1].T.atk_pace), 0.001)
	for r in men:
		r.free()
