extends TestCase


## Every chance comes up: what can happen does.
class Sure extends Dice:
	func chance(_p: float) -> bool:
		return true


## No chance comes up.
class Never extends Dice:
	func chance(_p: float) -> bool:
		return false


func when_a_body_is_made_then_it_has_the_browser_versions_seven_parts() -> void:
	var b := Body.new()
	expect_eq(b.hp.size(), 7)
	expect_near(b.max_hp.head, 35.0, 0.01)
	expect_near(b.max_hp.chest, 85.0, 0.01)
	expect_near(b.total_max(), 440.0, 0.01)


func when_the_head_or_chest_is_emptied_then_the_body_is_dead() -> void:
	var b := Body.new()
	b.hurt("head", 40.0)
	expect(b.is_dead(), "head")
	var c := Body.new()
	c.hurt("chest", 90.0)
	expect(c.is_dead(), "chest")


func when_an_arm_is_emptied_then_it_is_ruined_but_you_live() -> void:
	var b := Body.new()
	b.hurt("left_arm", 60.0)
	expect(b.ruined("left_arm"))
	expect_false(b.is_dead())


## A ruined limb can't soak blows any more: what it takes goes to the rest of the body.
func when_a_ruined_limb_is_struck_then_the_other_parts_take_it() -> void:
	var b := Body.new()
	b.hurt("left_leg", 65.0)
	var before := b.total()
	b.hurt("left_leg", 20.0)
	expect_near(before - b.total(), 20.0, 0.01, "all of the blow spread")
	expect(b.hp.chest < 85.0, "the chest felt it")


func when_a_ruined_belly_is_struck_then_it_spreads_half_again() -> void:
	var b := Body.new()
	b.hurt("belly", 70.0)
	var before := b.total()
	b.hurt("belly", 10.0)
	expect_near(before - b.total(), 15.0, 0.01)


func when_a_heavy_cut_lands_then_it_can_open_a_heavy_bleed() -> void:
	var b := Body.new()
	var got := b.wound("chest", 30.0, "cut", Sure.new())
	expect_has(got, "heavy_bleed")
	expect(b.heavy.chest)


func when_a_light_cut_lands_then_it_can_open_a_light_bleed() -> void:
	var b := Body.new()
	var got := b.wound("left_arm", 10.0, "cut", Sure.new())
	expect_has(got, "bleed")
	expect_eq(b.light.left_arm, 1)


func when_a_cut_is_tiny_then_it_never_bleeds() -> void:
	var b := Body.new()
	expect(b.wound("left_arm", 5.0, "cut", Sure.new()).is_empty())


func when_a_blunt_blow_lands_on_a_limb_then_it_can_break_it_but_not_bleed() -> void:
	var b := Body.new()
	var got := b.wound("right_leg", 20.0, "blunt", Sure.new())
	expect_has(got, "broken")
	expect_eq(b.bleeding(), Vector2i(0, 0))
	expect_eq(b.legs_bad(), 1)


func when_a_blunt_blow_lands_on_the_chest_then_nothing_breaks() -> void:
	var b := Body.new()
	expect_lacks(b.wound("chest", 30.0, "blunt", Sure.new()), "broken")


func when_luck_holds_then_a_cut_does_no_more_than_hurt() -> void:
	var b := Body.new()
	expect(b.wound("chest", 30.0, "cut", Never.new()).is_empty())


func when_a_limb_is_emptied_by_a_blow_then_the_blow_reports_it_ruined() -> void:
	var b := Body.new()
	expect_has(b.wound("left_arm", 70.0, "blunt", Never.new()), "ruined")


func when_a_heavy_bleed_runs_for_ten_seconds_then_it_costs_about_ten_health() -> void:
	var b := Body.new()
	b.heavy.chest = true
	for i in 100:
		b.tick(0.1)
	expect_near(b.hp.chest, 85.0 - 10.5, 0.1)


func when_two_light_bleeds_run_then_they_drain_twice_as_fast_as_one() -> void:
	var b := Body.new()
	b.light.belly = 2
	b.tick(10.0)
	expect_near(b.hp.belly, 70.0 - 6.0, 0.01)


func when_a_bandage_is_used_on_a_light_bleed_then_it_stops() -> void:
	var b := Body.new()
	b.light.left_leg = 1
	var r := b.treat({"bleed": 1})
	expect_eq(b.bleeding(), Vector2i(0, 0))
	expect(str(r.text).contains("left leg"))


## Linen won't hold a heavy bleed: it slows it to a light one, and a ligature is still wanted.
func when_a_bandage_is_used_on_a_heavy_bleed_then_it_only_slows_it() -> void:
	var b := Body.new()
	b.heavy.chest = true
	b.treat({"bleed": 1})
	expect_false(b.heavy.chest)
	expect_eq(b.light.chest, 1)


func when_a_ligature_is_used_then_a_heavy_bleed_stops() -> void:
	var b := Body.new()
	b.heavy.right_arm = true
	b.treat({"heavy": 1})
	expect_eq(b.bleeding(), Vector2i(0, 0))


func when_a_splint_is_used_then_a_broken_limb_is_set() -> void:
	var b := Body.new()
	b.broken.left_arm = true
	b.treat({"frac": 1})
	expect_false(b.broken.left_arm)
	expect_eq(b.arms_bad(), 0)


func when_a_surgeons_roll_is_used_then_a_ruined_leg_works_again_but_smaller() -> void:
	var b := Body.new()
	b.hurt("left_leg", 65.0)
	b.treat({"surgery": 1})
	expect_false(b.ruined("left_leg"))
	expect_near(b.max_hp.left_leg, roundf(65.0 * 0.85), 0.01)


func when_a_poultice_is_used_then_the_worst_hurt_mends_first_from_its_pool() -> void:
	var b := Body.new()
	b.hurt("left_arm", 30.0)
	b.hurt("chest", 10.0)
	var r := b.treat({"heal": 70}, 70.0)
	expect_near(float(r.spent), 35.0, 0.01, "one use mends up to 35")
	expect_near(b.hp.left_arm, 60.0, 0.01)
	expect_near(b.hp.chest, 80.0, 0.01)


func when_poppy_is_taken_then_broken_limbs_stop_counting_for_a_while() -> void:
	var b := Body.new()
	b.broken.left_leg = true
	b.treat({"pain": 150})
	expect_eq(b.legs_bad(), 0)
	expect_false(b.in_pain())
	b.tick(151.0)
	expect_eq(b.legs_bad(), 1)


func when_nothing_is_wrong_then_medicine_says_why_it_would_not_help() -> void:
	var b := Body.new()
	expect_eq(b.treat_problem({"bleed": 1}), "You are not bleeding.")
	expect_eq(b.treat_problem({"frac": 1}), "Nothing is broken.")
	expect_eq(b.treat_problem({"heal": 30}), "Nothing a poultice can mend.")
	expect_eq(b.treat_problem({"pain": 45}), "")


func when_you_bleed_heavily_and_are_broken_then_the_heavy_bleed_is_seen_to_first() -> void:
	var b := Body.new()
	b.broken.left_leg = true
	b.heavy.chest = true
	expect_eq(b.needs()[0], "heavy")


func when_a_body_is_kept_between_raids_then_its_hurts_come_back_the_same() -> void:
	var b := Body.new()
	b.hurt("left_arm", 30.0)
	var again := Body.from_fractions(b.fractions())
	expect_near(again.hp.left_arm, 30.0, 0.01)
	expect_near(again.hp.chest, 85.0, 0.01)


func when_one_arm_is_broken_then_only_that_side_is_bad() -> void:
	var b := Body.new()
	b.broken.left_arm = true
	expect(b.arm_bad("left"))
	expect_false(b.arm_bad("right"), "the right arm still swings at full speed")
	b.hp.right_arm = 0.0
	expect(b.arm_bad("right"), "a ruined arm is as bad as a broken one")
	expect_eq(b.arms_bad(), 2)


func when_a_leg_is_broken_then_the_pace_drops_and_both_legs_stop_at_four_tenths() -> void:
	var b := Body.new()
	expect_near(b.pace_mult(), 1.0, 0.001)
	b.broken.left_leg = true
	expect_near(b.pace_mult(), 0.75, 0.001)
	b.hp.right_leg = 0.0
	expect_near(b.pace_mult(), 0.5, 0.001)
	b.numb = 10.0
	expect_near(b.pace_mult(), 1.0, 0.001, "numbed, the legs carry on")


func when_the_right_arm_is_bad_then_blows_come_slower_and_weaker() -> void:
	var b := Body.new()
	b.broken.right_arm = true
	expect_near(b.swing_slow(), 1.2, 0.001)
	expect_near(b.harm_mult(), 0.85, 0.001)
	expect_near(b.guard_delay(), 0.0, 0.001, "the left arm still guards at once")


func when_the_left_arm_is_bad_then_the_guard_comes_up_late_but_blows_keep_their_pace() -> void:
	var b := Body.new()
	b.hp.left_arm = 0.0
	expect_near(b.guard_delay(), Body.LEFT_ARM_GUARD, 0.001)
	expect_near(b.swing_slow(), 1.0, 0.001)


func when_an_ordinary_man_is_made_then_his_body_is_the_same_as_yours() -> void:
	var man := Body.for_rank("man")
	expect_near(man.total_max(), Body.new().total_max(), 0.01)
	expect_near(man.max_hp.head, 35.0, 0.01)


func when_a_lieutenant_is_made_then_his_body_is_half_as_much_again_as_yours() -> void:
	var lt := Body.for_rank("lieutenant")
	expect_near(lt.total_max(), Body.new().total_max() * 1.5, 0.01)
	expect_near(lt.max_hp.head, 52.5, 0.01)


func when_a_boss_or_a_knight_is_made_then_every_part_is_twice_yours() -> void:
	for rank in ["boss", "knight"]:
		var b := Body.for_rank(rank)
		for p in Body.PARTS:
			expect_near(b.max_hp[p], float(Body.BASE[p]) * 2.0, 0.01, "%s %s" % [rank, p])
		expect_near(b.hp.head, b.max_hp.head, 0.01, "he starts whole")


func when_a_man_at_arms_is_made_then_his_body_is_half_as_much_again_as_yours() -> void:
	expect_near(Body.for_rank("man_at_arms").total_max(), Body.new().total_max() * 1.5, 0.01)


func when_a_body_is_made_smaller_by_fever_then_every_part_shrinks() -> void:
	var b := Body.for_rank("boss", 0.75)
	expect_near(b.max_hp.head, 35.0 * 2.0 * 0.75, 0.01)
	expect_near(b.max_hp.chest, 85.0 * 2.0 * 0.75, 0.01)


func when_a_man_is_sized_then_the_bigger_of_his_place_and_his_kind_counts() -> void:
	expect_eq(Body.rank_of("levy"), "man")
	expect_eq(Body.rank_of("levy", "lieutenant"), "lieutenant")
	expect_eq(Body.rank_of("raider"), "man_at_arms")
	expect_eq(Body.rank_of("halberdier"), "man_at_arms")
	expect_eq(Body.rank_of("knight"), "knight")
	expect_eq(Body.rank_of("knight", "lieutenant"), "knight", "a knight never shrinks to a lieutenant")
	expect_eq(Body.rank_of("thrall", "boss"), "boss")


func when_a_body_goes_over_the_wire_then_its_hurts_come_back_the_same() -> void:
	var b := Body.for_rank("boss")
	b.hurt("left_arm", 40.0)
	var seen := Body.new()
	seen.take_shares(b.shares())
	expect_near(seen.fraction("left_arm"), b.fraction("left_arm"), 0.001)
	seen.take_shares([])
	expect_near(seen.fraction("left_arm"), b.fraction("left_arm"), 0.001, "a short list is left alone")


func when_a_cut_does_less_than_10_then_it_never_bleeds() -> void:
	var b := Body.new()
	expect(b.wound("left_arm", 9.9, "cut", Sure.new()).is_empty())
	expect_eq(b.bleeding(), Vector2i.ZERO)


func when_a_cut_does_10_to_20_then_it_may_bleed_but_never_heavily() -> void:
	var b := Body.new()
	expect_eq(b.wound("chest", 19.9, "cut", Sure.new()), ["bleed"] as Array[String])
	expect_false(b.heavy.chest)


func when_a_cut_does_20_or_more_then_it_may_bleed_heavily() -> void:
	var b := Body.new()
	expect("heavy_bleed" in b.wound("chest", 20.0, "cut", Sure.new()))


func when_hardiness_makes_a_part_a_little_bigger_then_a_whole_part_is_never_shown_over_its_whole() -> void:
	var b := Body.new(1.03)
	for p in Body.PARTS:
		var s := b.shown(p)
		expect(s.x <= s.y, "%s shown %d/%d" % [p, s.x, s.y])
		expect_eq(s.x, s.y, "%s is whole" % p)


func when_a_part_is_hurt_then_it_is_shown_less_than_whole() -> void:
	var b := Body.new(1.03)
	b.hurt("chest", 21.0)
	var s := b.shown("chest")
	expect_eq(s.y, 88)
	expect_eq(s.x, ceili(85.0 * 1.03 - 21.0))


func when_a_bleeding_limb_is_cut_again_then_it_does_not_bleed_twice() -> void:
	var b := Body.new()
	b.wound("left_arm", 15.0, "cut", Sure.new())
	expect_lacks(b.wound("left_arm", 15.0, "cut", Sure.new()), "bleed")
	expect_eq(b.bleeding(), Vector2i(1, 0))


func when_a_lightly_bleeding_limb_is_cut_deep_then_the_heavy_bleed_takes_its_place() -> void:
	var b := Body.new()
	b.wound("left_leg", 15.0, "cut", Sure.new())
	expect_has(b.wound("left_leg", 30.0, "cut", Sure.new()), "heavy_bleed")
	expect_eq(b.bleeding(), Vector2i(0, 1))


func when_a_heavily_bleeding_limb_is_cut_again_then_no_light_bleed_is_added() -> void:
	var b := Body.new()
	b.heavy.right_arm = true
	expect_lacks(b.wound("right_arm", 15.0, "cut", Sure.new()), "bleed")
	expect_eq(b.bleeding(), Vector2i(0, 1))


func when_a_ruined_limb_is_struck_then_each_part_still_whole_takes_an_even_share() -> void:
	var b := Body.new()
	b.hurt("right_arm", 60.0)
	b.hurt("right_arm", 30.0)
	expect_near(b.hp.chest, 80.0, 0.01, "a sixth of 30")
	expect_near(b.hp.left_leg, 60.0, 0.01)


func when_a_ruined_limb_bleeds_then_it_drains_the_rest_until_treated() -> void:
	var b := Body.new()
	b.hurt("left_leg", 65.0)
	b.heavy.left_leg = true
	var before := b.total()
	b.tick(1.0)
	expect_near(before - b.total(), Body.HEAVY_BLEED_PER_SECOND, 0.001, "the whole bleed passed on")
	b.treat({"heavy": 1})
	before = b.total()
	b.tick(1.0)
	expect_near(before - b.total(), 0.0, 0.001, "tied off: no more")
