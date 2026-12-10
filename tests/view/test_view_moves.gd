extends TestCase

const SWORD_HOLDS: Array[String] = ["one_hand", "two_hand"]
const EDGE_FIRST := 20.0     # degrees off its edge a sword may travel in a blow
const TURNS_OVER := 15.0     # degrees a sword may roll about its own length going back to the ready
const ELBOW_CLEAR := 0.025   # metres an elbow stays out of the view while a blow is drawn back


func _arms(hold: String, placed: PlacedWeapon) -> Dictionary:
	return ViewHold.arms_on(hold, placed, ViewHold.USUAL, ViewMoves.arms())


func when_a_weapon_is_at_a_stance_then_no_elbow_shows_and_no_wrist_is_past_its_limit() -> void:
	for hold: String in ViewMoves.STANCES:
		for called: String in ViewMoves.STANCES[hold]:
			var solved := _arms(hold, ViewMoves.stance(hold, called))
			for side: String in solved:
				expect_false(solved[side].seen, "%s %s: the %s elbow" % [hold, called, side])
				expect(ViewArm.strain_of(solved[side].bend as Vector2) <= 1.0001, "%s %s: the %s wrist" % [hold, called, side])


func when_a_blow_is_drawn_back_from_the_ready_then_no_elbow_comes_into_view_on_the_way() -> void:
	for hold: String in ViewMoves.CUTS:
		var ready := ViewMoves.stance(hold, "ready")
		for called: String in ViewMoves.CUTS[hold]:
			var drawn: PlacedWeapon = ViewMoves.cut(hold, called)[0]
			for step in 21:
				var solved := _arms(hold, (ready as PlacedWeapon).between(drawn, step / 20.0))
				for side: String in solved:
					var clear := ViewHold.out_of_view(solved[side].elbow)
					expect(clear >= ELBOW_CLEAR, "%s %s, %d/20 of the way: the %s elbow is %.3f m out" % [hold, called, step, side, clear])


func when_a_heavy_blow_is_held_back_then_no_elbow_shows() -> void:
	for id: String in Weapons.ALL:
		var moveset: Dictionary = Weapons.ALL[id]
		var hold := str(moveset.hold)
		for blow: Dictionary in moveset.heavy:
			var drawn: PlacedWeapon = ViewMoves.cut(hold, str(blow.cut))[0]
			var solved := _arms(hold, drawn.nudged(Transform3D(Basis.IDENTITY, WindUp.HELD_BACK)))
			for side: String in solved:
				var clear := ViewHold.out_of_view(solved[side].elbow)
				expect(clear >= ELBOW_CLEAR, "%s held back for its %s: the %s elbow is %.3f m out" % [id, blow.cut, side, clear])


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
			for key: PlacedWeapon in keys:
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


## A sword is drawn without turning over in the fist. A pole is carried with its head already
## turned to where its blows need it (a key's "turn"), so a halberd's head does not turn over either.
func when_a_weapon_is_drawn_back_then_it_is_not_turned_over_to_get_there() -> void:
	for hold: String in ViewMoves.CUTS:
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
	var half := (from as PlacedWeapon).between(to, 0.5)
	expect((half.at as Transform3D).origin.is_equal_approx(((from.at as Transform3D).origin + (to.at as Transform3D).origin) * 0.5))
	expect(((from as PlacedWeapon).between(to, 0.0).at as Transform3D).is_equal_approx(from.at))
	expect(((from as PlacedWeapon).between(to, 1.0).at as Transform3D).is_equal_approx(to.at))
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


func when_a_shield_is_raised_then_it_comes_up_before_the_eye_with_its_face_to_what_is_ahead() -> void:
	var low := ViewMoves.shield(0.0, 0.37)
	var high := ViewMoves.shield(1.0, 0.37)
	expect(high.origin.y > low.origin.y, "it comes up")
	expect((high.basis.z).dot(Vector3.FORWARD) > 0.7, "its face to what is ahead")
	expect((low.basis.z).dot(Vector3.FORWARD) < 0.7, "which it was not, lowered")


func when_a_shield_is_raised_then_the_hand_on_its_bar_is_in_view_and_its_elbow_is_not() -> void:
	for shape: String in ShieldModel.ABOVE:
		var arm := ViewHold.arm_on_shield(ViewMoves.shield(1.0, float(ShieldModel.ABOVE[shape])), ViewMoves.arms())
		expect(ViewHold.in_view((arm.hand as Transform3D).origin), "%s: its hand" % shape)
		expect_false(arm.seen, "%s: its elbow" % shape)
		expect(ViewArm.strain_of(arm.bend as Vector2) <= 1.0001, "%s: its wrist" % shape)


func when_a_shield_is_lowered_then_no_elbow_shows_on_its_way_down() -> void:
	for shape: String in ShieldModel.ABOVE:
		for step in 11:
			var arm := ViewHold.arm_on_shield(ViewMoves.shield(step / 10.0, float(ShieldModel.ABOVE[shape])), ViewMoves.arms())
			expect_false(arm.seen, "%s raised %d/10: its elbow" % [shape, step])


func when_a_taller_shield_is_raised_then_it_stands_higher_in_the_view_but_can_be_seen_over() -> void:
	var half := tan(deg_to_rad(ViewHold.VIEW_FOV * 0.5))
	var heights := []
	for shape: String in ["buckler", "heater", "round", "kite"]:
		var above := float(ShieldModel.ABOVE[shape])
		var rim := ViewMoves.shield(1.0, above) * Vector3(0.0, above, 0.0)
		heights.append(rim.y / (-rim.z * half))   # 0 the middle of the view, 1 its top
	for which in range(1, heights.size()):
		expect(float(heights[which]) > float(heights[which - 1]), str(heights))
	expect(float(heights[-1]) < 0.25, "a kite's top is %.2f of the way up from the middle of the view" % float(heights[-1]))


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


func when_a_placed_weapon_is_nudged_then_it_moves_whole_and_its_wrists_stay_as_they_were() -> void:
	var ready := ViewMoves.stance("two_hand", "ready")
	var moved := ready.nudged(Transform3D(Basis.IDENTITY, Vector3(0.1, 0, 0)))
	expect(moved.at.origin.is_equal_approx(ready.at.origin + Vector3(0.1, 0, 0)))
	expect(moved.at.basis.is_equal_approx(ready.at.basis))
	expect_eq(moved.bend, ready.bend)
	expect_eq(moved.turn, ready.turn)
