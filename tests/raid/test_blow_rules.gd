extends TestCase


func when_a_mace_hits_mail_lightly_then_it_does_not_glance() -> void:
	expect_false(BlowRules.glances("armored", false, "blunt"))
	expect(BlowRules.glances("armored", false, "cut"), "a sword's light cut does")
	expect(BlowRules.through("armored", false, "blunt") > BlowRules.through("armored", false, "cut") * 3.0)


func when_plate_takes_a_blow_then_a_hammer_or_a_point_gets_through_where_an_edge_does_not() -> void:
	var edge := BlowRules.through("super", false, "cut")
	expect(BlowRules.through("super", false, "blunt") > edge * 4.0)
	expect(BlowRules.through("super", false, "pierce") > edge * 4.0)


func when_a_blow_ignores_part_of_the_armour_then_more_of_it_gets_through() -> void:
	var dagger := float(ItemDb.def("rondel_dagger").get("pen", 0.0)) if ItemDb.has("rondel_dagger") else 0.4
	expect(BlowRules.through("super", false, "pierce", dagger) > BlowRules.through("super", false, "pierce"))
	expect_near(BlowRules.through("none", false, "cut", 0.5), 1.0, 0.001, "nothing to ignore")
	expect_near(BlowRules.stops(0.8, 0.5), 0.4, 0.001)


func when_a_man_wears_nothing_then_every_blow_lands_whole() -> void:
	for kind in ["cut", "pierce", "blunt"]:
		expect_near(BlowRules.through("none", false, kind), 1.0, 0.001, kind)
		expect_false(BlowRules.glances("none", false, kind), kind)


func when_worn_mail_takes_a_pointed_blow_that_ignores_armour_then_less_is_stopped() -> void:
	var f := Fighter.new()
	f.body = Body.new()
	f.worn = {"body": Item.make("mail_hauberk")}
	var plain := f._through_armour("chest", 20.0, "pierce", true)
	f.worn = {"body": Item.make("mail_hauberk")}
	var bodkin := f._through_armour("chest", 20.0, "pierce", true, 0.5)
	expect(bodkin > plain, "%f through against %f" % [bodkin, plain])
	f.free()


func when_a_weapon_has_no_type_then_its_blows_cut() -> void:
	expect_eq(BlowRules.kind_of({}), "cut")
	expect_eq(BlowRules.kind_of(ItemDb.def("spear")), "pierce")


func when_a_side_lets_you_be_then_your_blows_pass_through_its_men_and_theirs_through_you() -> void:
	var you := Player.new()
	var friend := Raider.new()
	friend.team = "order"
	friend.friendly = true
	expect(you.spares(friend))
	expect(friend.spares(you))
	friend.friendly = false
	expect_false(you.spares(friend), "struck or turned, he is fair game again")
	expect_false(friend.spares(you))
	you.free()
	friend.free()


func when_two_men_are_of_one_side_then_their_blows_pass_through_each_other() -> void:
	var a := Raider.new()
	var b := Raider.new()
	a.team = "host"
	b.team = "host"
	expect(a.spares(b))
	b.team = "order"
	expect_false(a.spares(b))
	a.free()
	b.free()
