extends TestCase


func when_a_bandage_is_used_on_a_light_bleed_then_it_stops() -> void:
	var b := Body.new()
	b.light.left_leg = 1
	var r := Treatment.apply(b, {"bleed": 1})
	expect_eq(b.bleeding(), Vector2i(0, 0))
	expect(str(r.text).contains("left leg"))


## Linen won't hold a heavy bleed: it slows it to a light one, and a ligature is still wanted.
func when_a_bandage_is_used_on_a_heavy_bleed_then_it_only_slows_it() -> void:
	var b := Body.new()
	b.heavy.chest = true
	Treatment.apply(b, {"bleed": 1})
	expect_false(b.heavy.chest)
	expect_eq(b.light.chest, 1)


func when_a_ligature_is_used_then_a_heavy_bleed_stops() -> void:
	var b := Body.new()
	b.heavy.right_arm = true
	Treatment.apply(b, {"heavy": 1})
	expect_eq(b.bleeding(), Vector2i(0, 0))


func when_a_splint_is_used_then_a_broken_limb_is_set() -> void:
	var b := Body.new()
	b.broken.left_arm = true
	Treatment.apply(b, {"frac": 1})
	expect_false(b.broken.left_arm)
	expect_eq(b.arms_bad(), 0)


func when_a_surgeons_roll_is_used_then_a_ruined_leg_works_again_but_smaller() -> void:
	var b := Body.new()
	b.hurt("left_leg", 65.0)
	Treatment.apply(b, {"surgery": 1})
	expect_false(b.ruined("left_leg"))
	expect_near(b.max_hp.left_leg, roundf(65.0 * Treatment.SURGERY_KEEPS), 0.01)


func when_a_poultice_is_used_then_the_worst_hurt_mends_first_from_its_pool() -> void:
	var b := Body.new()
	b.hurt("left_arm", 30.0)
	b.hurt("chest", 10.0)
	var r := Treatment.apply(b, {"heal": 70}, 70.0)
	expect_near(float(r.spent), 35.0, 0.01, "one use mends up to 35")
	expect_near(b.hp.left_arm, 60.0, 0.01)
	expect_near(b.hp.chest, 80.0, 0.01)


func when_poppy_is_taken_then_broken_limbs_stop_counting_for_a_while() -> void:
	var b := Body.new()
	b.broken.left_leg = true
	Treatment.apply(b, {"pain": 150})
	expect_eq(b.legs_bad(), 0)
	expect_false(b.in_pain())
	b.tick(151.0)
	expect_eq(b.legs_bad(), 1)


func when_nothing_is_wrong_then_medicine_says_why_it_would_not_help() -> void:
	var b := Body.new()
	expect_eq(Treatment.problem(b, {"bleed": 1}), "You are not bleeding.")
	expect_eq(Treatment.problem(b, {"frac": 1}), "Nothing is broken.")
	expect_eq(Treatment.problem(b, {"heal": 30}), "Nothing a poultice can mend.")
	expect_eq(Treatment.problem(b, {"pain": 45}), "")


func when_you_bleed_heavily_and_are_broken_then_the_heavy_bleed_is_seen_to_first() -> void:
	var b := Body.new()
	b.broken.left_leg = true
	b.heavy.chest = true
	expect_eq(Treatment.needs(b)[0], "heavy")


func when_a_body_bleeds_then_it_is_bleeding_until_bound() -> void:
	var b := Body.new()
	expect_false(b.is_bleeding())
	b.light.left_arm = 1
	expect(b.is_bleeding())
	Treatment.apply(b, {"bleed": 1})
	expect_false(b.is_bleeding())
