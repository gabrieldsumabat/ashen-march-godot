extends TestCase
## The weapons' trade-offs (decided 2026-12-02): cuts harm most but armour soon stops them; points
## go through cloth; clubs through all but plate; maces crush a guard without a shield and knock
## the wind out; a halberd is slow and clumsy to block with; an axe bites shields; a sword parries
## for nothing and blocks cheaply.


func _through(weapon: String, armour: String) -> float:
	var d := ItemDb.def(weapon)
	return BlowRules.total(BlowRules.dealt(float(d.dmg), BlowRules.mix_of(d), ItemDb.def(armour) if armour != "" else {}, float(d.get("pen", 0.0))))


func when_nothing_is_worn_then_a_sword_harms_more_than_a_mace() -> void:
	expect(_through("arming_sword", "") > _through("flanged_mace", "") * 1.25)


func when_armour_grows_then_a_cut_falls_off_fast() -> void:
	var bare := _through("seax", "")
	var cloth := _through("seax", "gambeson")
	var plate := _through("seax", "plate_harness")
	expect(cloth < bare)
	expect(plate < cloth * 0.2, "plate stops nearly all of an edge: %.1f against %.1f" % [plate, cloth])


func when_a_point_meets_cloth_then_it_goes_through_whole() -> void:
	expect_near(_through("rondel_dagger", "gambeson"), float(ItemDb.def("rondel_dagger").dmg), 0.01)
	expect(_through("rondel_dagger", "mail_hauberk") < float(ItemDb.def("rondel_dagger").dmg), "but not mail")


func when_a_club_meets_mail_then_it_goes_through_but_plate_takes_some() -> void:
	expect_near(_through("cudgel", "mail_hauberk"), float(ItemDb.def("cudgel").dmg), 0.01)
	expect(_through("cudgel", "plate_harness") < float(ItemDb.def("cudgel").dmg))


func when_a_harnessed_man_is_struck_then_a_mace_does_more_than_a_sword() -> void:
	expect(_through("flanged_mace", "plate_harness") > _through("arming_sword", "plate_harness"))


func when_a_greatsword_strikes_then_it_both_cuts_and_bludgeons() -> void:
	var mix := BlowRules.mix_of(ItemDb.def("greatsword"))
	expect(mix.has("cut") and mix.has("blunt"))
	var estoc := BlowRules.mix_of(ItemDb.def("estoc"))
	expect(estoc.has("cut") and estoc.has("pierce"))
	var halberd := BlowRules.mix_of(ItemDb.def("halberd"))
	expect(halberd.has("pierce") and halberd.has("blunt"))
	var axe := BlowRules.mix_of(ItemDb.def("bearded_axe"))
	expect(axe.has("cut") and axe.has("blunt"))


func when_a_weapon_is_small_then_it_deals_one_kind() -> void:
	for id in ["rusty_knife", "seax", "rondel_dagger", "cudgel"]:
		expect_eq(BlowRules.mix_of(ItemDb.def(id)).size(), 1, id)


func when_a_mace_lands_then_it_knocks_out_half_again_its_swings_breath() -> void:
	var mace := ItemDb.def("flanged_mace")
	var b := Blow.new(null, 20.0, "chest").of_weapon(mace, false)
	expect(b.crush)
	expect_near(b.drain, 1.5 * BreathRules.swing_cost(float(mace.stam), false), 0.01)
	expect(float(mace.reach) < float(ItemDb.def("arming_sword").reach), "shorter reach")
	expect(float(mace.stam) > float(ItemDb.def("arming_sword").stam), "dearer to swing")


func when_a_mace_meets_a_guard_without_a_shield_then_it_crushes_through() -> void:
	expect(ShieldRules.crushes(true, {}))
	expect_false(ShieldRules.crushes(true, ItemDb.def("round_shield") if ItemDb.has("round_shield") else {"block": 1.0}), "a shield holds it")
	expect_false(ShieldRules.crushes(false, {}), "a sword does not")


func when_an_axe_is_stopped_on_a_shield_then_the_shield_wears_twice_as_fast() -> void:
	expect_near(Blow.new(null, 20.0, "chest").of_weapon(ItemDb.def("bearded_axe"), false).shield_wear, 2.0, 0.001)
	expect_near(Blow.new(null, 20.0, "chest").of_weapon(ItemDb.def("arming_sword"), false).shield_wear, 1.0, 0.001)


func when_a_sword_guards_then_it_parries_free_and_blocks_for_less() -> void:
	for id in ["falchion", "arming_sword", "sabre", "longsword", "greatsword", "estoc"]:
		var d := ItemDb.def(id)
		expect(bool(d.get("parry_free", false)), id)
		expect_near(float(d.guard), 0.7, 0.001, id)


func when_a_halberd_is_swung_then_it_draws_back_slowly_and_blocks_at_twice_the_cost() -> void:
	var d := ItemDb.def("halberd")
	expect(float(d.get("windup", 1.0)) > 1.2)
	expect_near(float(d.guard), 2.0, 0.001)


func when_a_mix_goes_over_the_wire_then_it_comes_back_the_same() -> void:
	var mix := BlowRules.mix_of(ItemDb.def("greatsword"))
	var back := BlowRules.mix_from_list(BlowRules.mix_to_list(mix))
	for k in mix:
		expect_near(float(back[k]), float(mix[k]), 0.001, k)
	expect_eq(BlowRules.mix_from_list([1, 2]), {"cut": 1.0}, "a broken list is a cut")
