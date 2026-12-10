extends TestCase

const BLOW_CLEAR := 0.02   # metres an elbow stays out of the view all through a blow
const HEFTS: Array[float] = [0.5, 1.0, 1.6]   # a knife's, an arming sword's, a greatsword's
const ACROSS: Array[String] = ["diag_r", "diag_l", "right", "left", "right_heavy", "left_heavy"]
const SWORD_HOLDS: Array[String] = ["one_hand", "two_hand"]


## Fails for each elbow that is not clear of the view with the weapon placed so.
func _expect_no_elbow(hold: String, placed: PlacedWeapon, called: String) -> void:
	var solved := ViewHold.arms_on(hold, placed, ViewHold.USUAL, ViewMoves.arms())
	for side: String in solved:
		var clear := ViewHold.out_of_view(solved[side].elbow)
		expect(clear >= BLOW_CLEAR, "%s: the %s elbow is %.3f m out of the view" % [called, side, clear])


func _same_place(a: PlacedWeapon, b: PlacedWeapon) -> bool:
	return (a.at as Transform3D).is_equal_approx(b.at as Transform3D)


func when_any_blow_falls_then_no_elbow_comes_into_view() -> void:
	for hold: String in ViewMoves.CUTS:
		for called: String in ViewMoves.CUTS[hold]:
			var keys := ViewMoves.cut(hold, called)
			for heft in HEFTS:
				for step in 21:
					_expect_no_elbow(hold, Stroke.struck(keys, step / 20.0, heft), "%s %s, %d/20 struck, heft %.1f" % [hold, called, step, heft])


func when_any_blow_is_followed_through_then_no_elbow_comes_into_view() -> void:
	for hold: String in ViewMoves.CUTS:
		for called: String in ViewMoves.CUTS[hold]:
			var keys := ViewMoves.cut(hold, called)
			for heft in HEFTS:
				for step in 21:
					_expect_no_elbow(hold, Stroke.followed(keys, step / 20.0, heft), "%s %s, %d/20 followed through, heft %.1f" % [hold, called, step, heft])


func when_a_weapon_is_brought_back_after_any_blow_then_no_elbow_comes_into_view() -> void:
	for hold: String in ViewMoves.CUTS:
		var ready := ViewMoves.stance(hold, "ready")
		for called: String in ViewMoves.CUTS[hold]:
			var settled: PlacedWeapon = ViewMoves.cut(hold, called)[3]
			for heft in HEFTS:
				for step in 21:
					_expect_no_elbow(hold, Stroke.brought_back(settled, ready, step / 20.0, heft), "%s %s, %d/20 back, heft %.1f" % [hold, called, step, heft])


## A blow spent out at arm's length leaves the elbow standing up alone in the bottom of the view.
func when_a_blow_crosses_the_body_then_its_hand_comes_home_under_the_view() -> void:
	for hold in SWORD_HOLDS:
		for called in ACROSS:
			if not ViewMoves.has_cut(hold, called):
				continue
			var keys := ViewMoves.cut(hold, called)
			var met: Vector3 = (ViewHold.arms_on(hold, keys[1], ViewHold.USUAL, ViewMoves.arms()).r.hand as Transform3D).origin
			var spent: Vector3 = (ViewHold.arms_on(hold, keys[2], ViewHold.USUAL, ViewMoves.arms()).r.hand as Transform3D).origin
			expect(-spent.z < -met.z, "%s %s: spent %.2f m before the eye, having met its mark at %.2f" % [hold, called, -spent.z, -met.z])
			expect(-spent.z <= 0.25, "%s %s: spent %.2f m before the eye" % [hold, called, -spent.z])
			expect_false(ViewHold.in_view(spent), "%s %s: the hand is still in view" % [hold, called])


## The most a weapon is driven along the line of its blow at any moment of its strike.
func _driven_most(hold: String, called: String, heft: float) -> float:
	var keys := ViewMoves.cut(hold, called)
	var most := 0.0
	for step in 21:
		most = maxf(most, Stroke.driven(keys, Stroke.struck(keys, step / 20.0, heft)))
	return most


## A pole only swung round to point at its mark, with its rear hand hardly moving, is not seen to
## go forward at all (the user, 2026-12-01: "it doesnt feel like the moves forward on the jab").
func when_a_pole_is_thrust_then_it_is_driven_most_of_half_a_metre_along_its_own_line() -> void:
	var driven := _driven_most("pole", "thrust", 0.9)
	expect(driven >= 0.4, "driven %.2f m" % driven)


func when_any_thrust_is_made_then_the_weapon_goes_forward_and_not_only_round() -> void:
	for hold: String in ViewMoves.CUTS:
		if ViewMoves.has_cut(hold, "thrust"):
			var driven := _driven_most(hold, "thrust", 1.0)
			expect(driven >= 0.2, "%s: driven %.2f m" % [hold, driven])


func when_a_pole_is_thrust_then_the_hand_that_leads_comes_from_under_the_view_deep_into_it() -> void:
	var keys := ViewMoves.cut("pole", "thrust")
	var drawn: Vector3 = (ViewHold.arms_on("pole", keys[0], ViewHold.USUAL, ViewMoves.arms()).l.hand as Transform3D).origin
	var met: Vector3 = (ViewHold.arms_on("pole", keys[1], ViewHold.USUAL, ViewMoves.arms()).l.hand as Transform3D).origin
	expect_false(ViewHold.in_view(drawn), "drawn back, the leading hand is still in view")
	expect(ViewHold.in_view(met), "driven home, the leading hand is out of view")
	expect(-met.z >= -drawn.z + 0.35, "the hand goes %.2f m further off" % (drawn.z - met.z))


func when_a_thrust_is_driven_home_then_the_eye_leans_in_with_it_and_not_before() -> void:
	var keys := ViewMoves.cut("pole", "thrust")
	expect_near(Stroke.leant_in(keys, keys[0]), 0.0, 0.0001, "drawn back")
	var held_back := (keys[0] as PlacedWeapon).nudged(Transform3D(Basis.IDENTITY, WindUp.HELD_BACK))
	expect_near(Stroke.leant_in(keys, held_back), 0.0, 0.0001, "held back further still")
	var most := 0.0
	for step in 21:
		most = maxf(most, Stroke.leant_in(keys, Stroke.struck(keys, step / 20.0, 0.9)))
	expect(most > 0.04 and most < 0.08, "the eye goes %.3f m forward" % most)


func when_a_cut_is_swung_then_it_is_driven_far_less_along_its_line_than_a_thrust() -> void:
	expect(_driven_most("one_hand", "right", 1.0) < _driven_most("one_hand", "thrust", 1.0))
	expect(_driven_most("pole", "right", 0.9) < _driven_most("pole", "thrust", 0.9) * 0.5)


func when_a_strike_begins_and_ends_then_the_weapon_is_where_it_was_drawn_and_where_it_is_spent() -> void:
	var keys := ViewMoves.cut("one_hand", "diag_r")
	expect(_same_place(Stroke.struck(keys, 0.0, 1.0), keys[0]), "drawn")
	expect(_same_place(Stroke.struck(keys, 1.0, 1.0), keys[2]), "spent")


func when_a_follow_through_ends_then_the_weapon_is_where_it_settles() -> void:
	var keys := ViewMoves.cut("two_hand", "left")
	expect(_same_place(Stroke.followed(keys, 0.0, 1.6), keys[2]), "it starts where the blow was spent")
	expect(_same_place(Stroke.followed(keys, 1.0, 1.6), keys[3]), "and ends settled")


func when_a_follow_through_is_under_way_then_the_weight_carries_the_weapon_on_past_the_cut() -> void:
	var keys := ViewMoves.cut("one_hand", "right")
	var on := ((keys[2].at as Transform3D).origin - (keys[1].at as Transform3D).origin).normalized()
	var plain := (keys[2] as PlacedWeapon).between(keys[3], 0.5)
	var light: Vector3 = (Stroke.followed(keys, 0.5, 0.5).at as Transform3D).origin - (plain.at as Transform3D).origin
	var heavy: Vector3 = (Stroke.followed(keys, 0.5, 1.6).at as Transform3D).origin - (plain.at as Transform3D).origin
	expect(light.dot(on) > 0.0, "carried on the way the cut was going")
	expect(heavy.dot(on) > light.dot(on), "and further for a heavier weapon")


func when_a_weapon_is_brought_back_then_it_ends_at_the_ready() -> void:
	var ready := ViewMoves.stance("pole", "ready")
	var settled: PlacedWeapon = ViewMoves.cut("pole", "right")[3]
	expect(_same_place(Stroke.brought_back(settled, ready, 0.0, 1.4), settled))
	expect(_same_place(Stroke.brought_back(settled, ready, 1.0, 1.4), ready))


func when_a_weapon_is_brought_back_then_it_comes_quickly_at_first() -> void:
	var ready := ViewMoves.stance("one_hand", "ready")
	var settled: PlacedWeapon = ViewMoves.cut("one_hand", "diag_r")[3]
	var whole := (settled.at as Transform3D).origin.distance_to((ready.at as Transform3D).origin)
	var by_a_third := (Stroke.brought_back(settled, ready, 0.33, 0.0).at as Transform3D).origin.distance_to((settled.at as Transform3D).origin)
	expect(by_a_third > whole * 0.5, "over half the way in a third of the time: %.2f of %.2f m" % [by_a_third, whole])


func when_a_strike_is_swung_then_the_hand_never_goes_back_and_is_fastest_near_the_middle() -> void:
	var last := 0.0
	var fastest := 0.0
	var fastest_at := 0.0
	for step in range(1, 41):
		var gone := Stroke.swung(step / 40.0)
		expect(gone >= last, "at %d/40" % step)
		if gone - last > fastest:
			fastest = gone - last
			fastest_at = step / 40.0
		last = gone
	expect_near(Stroke.swung(1.0), 1.0, 0.0001)
	expect(fastest_at > 0.3 and fastest_at < 0.6, "fastest at %.2f" % fastest_at)


func when_a_heavier_weapon_is_swung_then_its_blade_lags_further_behind_the_hand() -> void:
	var keys := ViewMoves.cut("one_hand", "right")
	var drawn := (keys[0].at as Transform3D).basis.y.normalized()
	var light := (Stroke.struck(keys, 0.35, 0.5).at as Transform3D).basis.y.normalized()
	var heavy := (Stroke.struck(keys, 0.35, 1.6).at as Transform3D).basis.y.normalized()
	expect(heavy.angle_to(drawn) < light.angle_to(drawn), "the heavy blade has come round less")
	expect((Stroke.struck(keys, 0.35, 0.5).at as Transform3D).origin.is_equal_approx((Stroke.struck(keys, 0.35, 1.6).at as Transform3D).origin), "with the hand as far along")
