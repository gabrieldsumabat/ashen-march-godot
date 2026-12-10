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
	var plain := BlowRules.total(f._through_armour("chest", 20.0, {"pierce": 1.0}, true))
	f.worn = {"body": Item.make("mail_hauberk")}
	var bodkin := BlowRules.total(f._through_armour("chest", 20.0, {"pierce": 1.0}, true, 0.5))
	expect(bodkin > plain, "%f through against %f" % [bodkin, plain])
	f.free()


func when_a_weapon_has_no_type_then_its_blows_cut() -> void:
	expect_eq(BlowRules.main_kind(BlowRules.mix_of({})), "cut")
	expect_eq(BlowRules.main_kind(BlowRules.mix_of(ItemDb.def("spear"))), "pierce")


func when_a_side_lets_you_be_then_your_blows_pass_through_its_men_and_theirs_through_you() -> void:
	var you := Player.new()
	var friend := Raider.new()
	friend.team = FactionDb.THE_ORDER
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
	a.team = FactionDb.HOST
	b.team = FactionDb.HOST
	expect(a.spares(b))
	b.team = FactionDb.THE_ORDER
	expect_false(a.spares(b))
	a.free()
	b.free()


func when_a_light_cut_meets_armour_that_turns_an_edge_then_it_glances() -> void:
	expect(BlowRules.glances_worn(0.85, false, "cut"))
	expect_false(BlowRules.glances_worn(0.85, true, "cut"), "a heavy bites")
	expect_false(BlowRules.glances_worn(0.85, false, "blunt"), "a mace never skates")
	expect_false(BlowRules.glances_worn(0.35, false, "cut"), "a leather jack does not turn it")


func when_an_enemy_is_made_then_he_has_a_body_like_yours_under_his_kit() -> void:
	var r := Raider.new()
	r.kind = "marauder"
	r.kit = {"head": Item.make("bascinet"), "body": Item.make("plate_harness"), "weapon": Item.make("spear")}
	r.grow_body()
	expect(r.body != null)
	expect_near(r.body.max_hp.chest, 85.0, 0.01)
	expect_near(r.health, r.body.total_max(), 0.01)
	expect_near(r.max_health, r.body.total_max(), 0.01)
	expect_eq(r.worn.keys().size(), 2, "only what is worn guards him")
	expect(r.worn.body == r.kit.body, "his kit is what wears under blows")
	r.free()


func when_a_knight_is_made_then_he_has_a_knights_body() -> void:
	var r := Raider.new()
	r.kind = "knight"
	r.grow_body()
	expect_near(r.body.total_max(), Body.new().total_max() * 2.0, 0.01)
	r.free()


func when_an_enemy_is_a_puppet_then_his_body_is_on_the_host() -> void:
	var r := Raider.new()
	r.puppet = true
	r.grow_body()
	expect(r.body == null)
	r.free()


func when_an_enemy_in_plate_takes_a_light_cut_on_the_chest_then_it_glances_and_little_gets_through() -> void:
	var r := Raider.new()
	r.max_health = 150.0
	r.kit = {"body": Item.make("plate_harness")}
	r.grow_body()
	var before: float = r.body.hp.chest
	var stops := r._armour_stops("chest", "cut")
	expect(BlowRules.glances_worn(stops, false, "cut"))
	r._take(30.0, "chest", null, true, {"cut": 1.0}, 0.0, "chest")
	expect(before - float(r.body.hp.chest) < 6.0, "plate turns most of an edge")
	r.free()


func when_an_enemy_is_hit_hard_enough_then_he_bleeds_like_you() -> void:
	var r := Raider.new()
	r.max_health = 75.0
	r.grow_body()
	r.dice = Sure.new()
	var got := r.body.wound("left_leg", 25.0, "cut", r.dice)
	expect("heavy_bleed" in got)
	r.free()


## Every chance comes up.
class Sure extends Dice:
	func chance(_p: float) -> bool:
		return true


func when_a_blade_crosses_a_part_first_then_that_part_takes_the_blow() -> void:
	for part in Body.PARTS:
		var r := Raider.new()
		r.grow_body()
		var blow := Blow.new(null, 10.0, "chest")
		blow.part = part
		expect_eq(r._part_struck(blow), part, "never sent elsewhere at random")
		r.free()


func when_a_blow_does_not_know_its_part_then_it_lands_by_its_zone() -> void:
	var r := Raider.new()
	r.grow_body()
	expect_eq(r._part_struck(Blow.new(null, 10.0, "head")), "head")
	expect(r._part_struck(Blow.new(null, 10.0, "leg")).ends_with("_leg"))
	r.free()


func when_a_blow_cuts_on_through_more_parts_then_each_takes_half_what_the_last_did() -> void:
	expect_near(BlowRules.cleave_share(0), 1.0, 0.001)
	expect_near(BlowRules.cleave_share(1), 0.5, 0.001)
	expect_near(BlowRules.cleave_share(2), 0.25, 0.001)


func when_a_blow_cleaves_on_into_a_part_then_that_part_is_cut_and_nothing_else() -> void:
	var r := Raider.new()
	r.grow_body()
	var blow := Blow.new(null, 20.0, "arm")
	blow.part = "left_arm"
	blow.cleave = true
	r.cleave_through(blow)
	expect_near(r.body.hp.left_arm, r.body.max_hp.left_arm - 20.0, 0.01)
	expect_near(r.body.hp.chest, r.body.max_hp.chest, 0.01, "only the part it went into")
	r.free()


func when_a_blow_carries_no_stagger_power_then_a_heavy_staggers_more_than_a_light() -> void:
	expect(BlowRules.stagger_power(-1.0, true) > BlowRules.stagger_power(-1.0, false), "a heavy staggers more")
	expect_eq(BlowRules.stagger_power(0.3, true), 0.3, "a blow's own power stands")


func when_a_blunt_blow_strikes_armour_then_it_wears_it_less_than_an_edge_does() -> void:
	expect(BlowRules.armour_wear(10.0, {"blunt": 1.0}) < BlowRules.armour_wear(10.0, {"cut": 1.0}), "a club spares the armour")
	expect_near(BlowRules.armour_wear(10.0, {"cut": 1.0}), 10.0 * BlowRules.WEAR_PER_HARM, 0.0001)


func when_armour_lets_little_through_then_the_blow_is_turned_aside() -> void:
	expect(BlowRules.turned_aside(3.0, 10.0), "a third of it getting through is turned")
	expect_false(BlowRules.turned_aside(5.0, 10.0), "half of it is not")


func when_a_swing_goes_through_a_second_man_then_it_does_less_harm_to_him() -> void:
	expect_eq(BlowRules.landed_harm(10.0, 0, false), 10.0, "the first man takes all of it")
	expect(BlowRules.landed_harm(10.0, 1, false) < 10.0, "the second takes less")
	expect_eq(BlowRules.landed_harm(10.0, 99, false), 10.0 * BlowRules.HIT_FALLOFF[-1], "the falloff stops at the last step")


func when_a_man_never_saw_the_blow_coming_then_a_backstab_adds_to_its_harm() -> void:
	expect_near(BlowRules.landed_harm(10.0, 0, true, 0.5), 15.0, 0.001, "an ambush hits half again")
	expect_near(BlowRules.landed_harm(10.0, 0, false, 0.5), 10.0, 0.001, "a man who is watching takes no extra")


func when_a_zone_is_rolled_then_the_table_is_walked_to_the_first_share_that_covers_it() -> void:
	var table := [[0.4, "head"], [0.8, "chest"], [1.0, "leg"]]
	expect_eq(BlowRules.zone_roll(table, 0.0), "head", "the bottom of the table")
	expect_eq(BlowRules.zone_roll(table, 0.4), "chest", "a share ends before its own number")
	expect_eq(BlowRules.zone_roll(table, 0.79), "chest", "inside the middle row")
	expect_eq(BlowRules.zone_roll(table, 1.0), "leg", "a roll past every row takes the last")
