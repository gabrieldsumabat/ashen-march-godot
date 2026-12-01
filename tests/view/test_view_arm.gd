extends TestCase

# a hand out in front of the eye and a little below it, its fingers pointing ahead
const HAND_AT := Vector3(0.2, -0.2, -0.4)


func _hand(arm: ArmBones, fingers_to: Vector3, at := HAND_AT) -> Transform3D:
	# the hand bone turned so that its fingers run along fingers_to
	return Transform3D(Basis(Quaternion(arm.along, fingers_to.normalized())), at)


func _ways(side: String) -> Array[Vector3]:
	return ViewHold.ways_out(side)


func when_an_elbow_is_out_of_view_then_the_wrist_is_left_straight() -> void:
	var arm := ArmBones.of_file("r")
	# fingers pointing up and ahead: the forearm runs back down under the view
	var hand := _hand(arm, Vector3(0, 0.75, -0.66))
	var found := ViewArm.elbow(arm, hand, Vector2.ZERO, _ways("r")[0], _ways("r")[1])
	expect_eq(found.bend, Vector2.ZERO)
	expect_false(found.seen)
	expect_near((found.elbow as Vector3).distance_to(hand.origin), arm.forearm, 0.0001, "an elbow is a forearm from its wrist")


func when_an_elbow_would_show_then_the_wrist_bends_to_tuck_it_away() -> void:
	var arm := ArmBones.of_file("r")
	# fingers pointing down and ahead: straight, the elbow would be up in the view
	var hand := _hand(arm, Vector3(0, -0.5, -0.87))
	var straight := hand.origin - hand.basis * arm.along * arm.forearm
	expect(ViewHold.in_view(straight), "the test's own ground: straight, the elbow shows")
	var found := ViewArm.elbow(arm, hand, Vector2.ZERO, _ways("r")[0], _ways("r")[1])
	expect((found.bend as Vector2).length() > 5.0, "the wrist bends")
	expect((found.elbow as Vector3).y < straight.y, "and the elbow comes down")


func when_a_wrist_is_asked_to_bend_too_far_then_it_stops_at_what_a_wrist_does() -> void:
	expect_near(ViewArm.strain_of(ViewArm.within_wrist(Vector2(0, 80))), 1.0, 0.0001)
	expect_near(ViewArm.within_wrist(Vector2(0, 80)).y, float(ViewArm.WRIST_MOST.thumb), 0.0001, "toward the thumb a wrist bends least")
	expect_near(ViewArm.within_wrist(Vector2(0, -80)).y, -float(ViewArm.WRIST_MOST.little), 0.0001)
	expect_eq(ViewArm.within_wrist(Vector2(10, -10)), Vector2(10, -10), "a bend a wrist can make is left alone")


func when_a_move_gives_a_wrist_a_bend_then_the_forearm_lies_where_that_puts_it() -> void:
	var arm := ArmBones.of_file("r")
	var hand := _hand(arm, Vector3(0, 0.75, -0.66))
	for set: Vector2 in [Vector2(20, 0), Vector2(0, -25), Vector2(-15, 10)]:
		var way := ViewArm.way_for(arm, hand, set)
		var back := ViewArm.bend_toward(arm, hand, way)
		expect_near(back.x, set.x, 0.01)
		expect_near(back.y, set.y, 0.01)


func when_an_arm_is_solved_then_its_bones_join_end_to_end() -> void:
	for side: String in ["r", "l"]:
		var arm := ArmBones.of_file(side)
		var hand := _hand(arm, Vector3(-0.2, 0.6, -0.77), HAND_AT * (Vector3(-1, 1, 1) if side == "l" else Vector3.ONE))
		var solved := ViewArm.solve(arm, hand, Vector2(10, -10), _ways(side)[0], _ways(side)[1])
		var fore: Transform3D = solved.lowerarm
		var upper: Transform3D = solved.upperarm
		var rest_fore: Transform3D = (arm.rest.lowerarm as Transform3D).affine_inverse() * (arm.rest.hand as Transform3D)
		var rest_upper: Transform3D = (arm.rest.upperarm as Transform3D).affine_inverse() * (arm.rest.lowerarm as Transform3D)
		expect_near((fore * rest_fore.origin).distance_to(hand.origin), 0.0, 0.002, side + ": the forearm ends at the wrist")
		expect_near((upper * rest_upper.origin).distance_to(fore.origin), 0.0, 0.002, side + ": the upper arm ends at the elbow")


func when_an_arm_is_solved_then_the_forearm_rolls_with_the_hand() -> void:
	var arm := ArmBones.of_file("r")
	var hand := _hand(arm, Vector3(0, 0.75, -0.66))
	var rolled := Transform3D(hand.basis * Basis(arm.along, 1.0), hand.origin)   # the hand turned over about its own length
	var before: Transform3D = ViewArm.solve(arm, hand, Vector2.ZERO, _ways("r")[0], _ways("r")[1]).lowerarm
	var after: Transform3D = ViewArm.solve(arm, rolled, Vector2.ZERO, _ways("r")[0], _ways("r")[1]).lowerarm
	var turned := (before.basis.inverse() * after.basis).get_rotation_quaternion()
	expect_near(turned.get_angle(), 1.0, 0.02, "the forearm turns as far as the hand: the wrist is not wrung")


func when_a_place_is_under_the_view_or_past_its_side_then_it_is_hidden() -> void:
	var ways := _ways("r")
	expect(ViewArm.hidden(Vector3(0.2, -0.5, -0.2), ways[0], ways[1]), "under it")
	expect(ViewArm.hidden(Vector3(0.9, 0.0, -0.3), ways[0], ways[1]), "past its right side")
	expect(ViewArm.hidden(Vector3(0.1, -0.1, 0.1), ways[0], ways[1]), "behind the eye")
	expect_false(ViewArm.hidden(Vector3(0.1, -0.1, -0.5), ways[0], ways[1]), "in the middle of it")
	expect_false(ViewArm.hidden(Vector3(-0.9, 0.0, -0.3), ways[0], ways[1]), "past the other side is no way out for the right arm")
