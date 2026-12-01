extends TestCase

const SWORD_HOLDS: Array[String] = ["one_hand", "two_hand"]
const EDGE_FIRST := 20.0     # degrees off its edge a sword may travel in a blow
const TURNS_OVER := 15.0     # degrees a sword may roll about its own length going back to the ready


func _arms(hold: String, placed: Dictionary) -> Dictionary:
	return ViewHold.arms_on(hold, placed, ViewHold.USUAL, ViewMoves.arms())


func when_a_weapon_is_at_a_stance_then_no_elbow_shows_and_no_wrist_is_past_its_limit() -> void:
	for hold: String in ViewMoves.STANCES:
		for called: String in ViewMoves.STANCES[hold]:
			var solved := _arms(hold, ViewMoves.stance(hold, called))
			for side: String in solved:
				expect_false(solved[side].seen, "%s %s: the %s elbow" % [hold, called, side])
				expect(ViewArm.strain_of(solved[side].bend as Vector2) <= 1.0001, "%s %s: the %s wrist" % [hold, called, side])


func when_a_weapon_is_at_the_ready_then_the_hand_that_leads_is_in_view() -> void:
	for hold: String in ViewMoves.STANCES:
		var solved := _arms(hold, ViewMoves.stance(hold, "ready"))
		var leads := "l" if hold == ViewHold.POLE else "r"
		expect(ViewHold.in_view((solved[leads].hand as Transform3D).origin), hold + ": its " + leads + " hand")


func when_every_moveset_names_a_cut_then_its_hold_has_it() -> void:
	for id: String in Weapons.ALL:
		var moveset: Dictionary = Weapons.ALL[id]
		expect(ViewHold.has(str(moveset.hold)), id + " names a hold")
		var blows: Array = (moveset.light as Array) + (moveset.heavy as Array) + [moveset.push_attack]
		for blow: Dictionary in blows:
			expect(ViewMoves.has_cut(str(moveset.hold), str(blow.cut)), "%s: %s has no cut %s" % [id, moveset.hold, blow.cut])


func when_a_cut_is_settled_then_it_has_its_four_keys_and_every_hand_of_its_hold() -> void:
	for hold: String in ViewMoves.CUTS:
		for called: String in ViewMoves.CUTS[hold]:
			var keys := ViewMoves.cut(hold, called)
			expect_eq(keys.size(), 4, "%s %s: drawn, meeting, spent, settled" % [hold, called])
			for key: Dictionary in keys:
				expect_eq((key.bend as Dictionary).size(), ViewHold.hands(hold).size(), "%s %s: a bend for each wrist" % [hold, called])


func when_a_sword_is_swung_then_its_edge_leads_and_never_its_flat() -> void:
	for hold in SWORD_HOLDS:
		for called: String in ViewMoves.CUTS[hold]:
			for heft: float in [0.5, 1.0, 1.6]:
				var off := ViewMoves.flat_most(ViewMoves.cut(hold, called), heft)
				expect(off <= EDGE_FIRST, "%s %s swung with a heft of %.1f travels %.0f degrees off its edge" % [hold, called, heft, off])


func when_a_blow_is_over_then_the_weapon_goes_back_to_the_ready_without_turning_over() -> void:
	for hold: String in ViewMoves.CUTS:
		var ready: Transform3D = ViewMoves.stance(hold, "ready").at
		for called: String in ViewMoves.CUTS[hold]:
			var back := ViewMoves.turning(ViewMoves.cut(hold, called)[3].at, ready)
			expect(absf(float(back.roll)) <= TURNS_OVER, "%s %s rolls %.0f degrees on its way back" % [hold, called, back.roll])


func when_a_sword_is_drawn_back_then_it_is_not_turned_over_to_get_there() -> void:
	for hold in SWORD_HOLDS:
		var ready: Transform3D = ViewMoves.stance(hold, "ready").at
		for called: String in ViewMoves.CUTS[hold]:
			var out := ViewMoves.turning(ready, ViewMoves.cut(hold, called)[0].at)
			expect(absf(float(out.roll)) <= 45.0, "%s %s rolls %.0f degrees as it is drawn" % [hold, called, out.roll])


func when_a_blow_is_swung_then_the_hands_stay_within_reach_of_the_eye() -> void:
	for hold: String in ViewMoves.CUTS:
		for called: String in ViewMoves.CUTS[hold]:
			var keys := ViewMoves.cut(hold, called)
			for step in 11:
				var solved := _arms(hold, ViewMoves.along(keys, step / 10.0, step / 10.0))
				for side: String in solved:
					var wrist: Vector3 = (solved[side].hand as Transform3D).origin
					expect(wrist.length() < 0.8, "%s %s: the %s hand is %.2f m from the eye" % [hold, called, side, wrist.length()])


func when_a_weapon_is_partway_between_two_places_then_it_is_between_them() -> void:
	var from := ViewMoves.stance("one_hand", "ready")
	var to := ViewMoves.stance("one_hand", "guard")
	var half := ViewMoves.between(from, to, 0.5)
	expect((half.at as Transform3D).origin.is_equal_approx(((from.at as Transform3D).origin + (to.at as Transform3D).origin) * 0.5))
	expect((ViewMoves.between(from, to, 0.0).at as Transform3D).is_equal_approx(from.at))
	expect((ViewMoves.between(from, to, 1.0).at as Transform3D).is_equal_approx(to.at))
	expect((half.bend.r as Vector2).is_equal_approx(((from.bend.r as Vector2) + (to.bend.r as Vector2)) * 0.5), "a wrist's bend goes evenly too")


func when_a_blow_is_followed_then_it_passes_through_its_three_keys() -> void:
	var keys := ViewMoves.cut("one_hand", "right")
	expect((ViewMoves.along(keys, 0.0, 0.0).at as Transform3D).is_equal_approx(keys[0].at))
	expect((ViewMoves.along(keys, 0.5, 0.5).at as Transform3D).is_equal_approx(keys[1].at))
	expect((ViewMoves.along(keys, 1.0, 1.0).at as Transform3D).is_equal_approx(keys[2].at))


func when_a_weapon_only_swings_round_then_it_is_said_not_to_roll() -> void:
	var from := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var swung := Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3.ZERO)
	var rolled := Transform3D(Basis(Vector3.UP, 0.5), Vector3.ZERO)
	expect_near(float(ViewMoves.turning(from, swung).roll), 0.0, 0.01)
	expect_near(float(ViewMoves.turning(from, swung).swing), rad_to_deg(1.0), 0.01)
	expect_near(absf(float(ViewMoves.turning(from, rolled).roll)), rad_to_deg(0.5), 0.01, "turned about its own length: all roll")


func when_a_shield_is_raised_then_it_comes_up_and_across_before_the_eye() -> void:
	var low := ViewMoves.shield(0.0, 0.37)
	var high := ViewMoves.shield(1.0, 0.37)
	expect(high.origin.y > low.origin.y, "it comes up")
	expect(high.origin.x > low.origin.x, "and across from the left")
	expect((high.basis.z).dot(Vector3.FORWARD) > 0.9, "its face to what is ahead")


func when_a_shield_is_held_then_the_forearm_lies_along_its_back_with_the_wrist_straight() -> void:
	for raised: float in [0.0, 0.5, 1.0]:
		var shield := ViewMoves.shield(raised, 0.37)
		var arm := ViewHold.arm_on_shield(shield, ViewMoves.arms())
		var hand: Transform3D = arm.hand
		var along_arm := (hand.origin - (arm.elbow as Vector3)).normalized()
		if not arm.seen and (arm.bend as Vector2).length() < 0.01:
			expect(absf(along_arm.dot(shield.basis.z.normalized())) < 0.2, "raised %.1f: the forearm lies in the plane of the board" % raised)
		var bar := ViewHold.shield_bar(shield)
		expect(hand.origin.distance_to(bar.origin) < 0.14, "raised %.1f: the hand is on the bar" % raised)
		expect((hand.basis * (ViewMoves.arms().l as ArmBones).back).dot(shield.basis.z.normalized()) > 0.9, "raised %.1f: the back of the hand is to the board" % raised)
