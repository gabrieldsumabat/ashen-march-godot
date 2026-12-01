extends TestCase

const THIN := 0.013
const THICK := 0.022


func when_an_arm_is_read_from_the_rig_then_its_hand_is_known() -> void:
	var right := ArmBones.of_file("r")
	var left := ArmBones.of_file("l")
	expect_eq(right.along, Vector3.UP, "the right hand's fingers run along its bone")
	expect_eq(right.to_thumb, left.to_thumb, "the thumb is on the same side of both hand bones")
	expect_eq(right.back, -left.back, "the backs of the two hands face opposite ways in their bones")
	expect_near(right.forearm, left.forearm, 0.001, "both forearms are as long")
	expect(right.forearm > 0.2 and right.forearm < 0.3, "a forearm is about a quarter of a metre")


func when_a_handle_is_held_then_it_lies_on_the_palm_under_the_knuckles() -> void:
	for side: String in ["r", "l"]:
		var arm := ArmBones.of_file(side)
		var seat := HandSeat.frame(arm, 0.018)
		expect_near(seat.origin.dot(arm.back), -(HandSeat.PALM + 0.018), 0.0001, side + ": the handle rests on the palm's skin")
		expect(seat.basis.y.dot(arm.to_thumb) > 0.8, side + ": the blade leaves the fist by the thumb")
		expect(seat.basis.x.dot(arm.along) > 0.8, side + ": the edge faces the way the knuckles do")


func when_a_thicker_handle_is_held_then_it_lies_further_from_the_bone() -> void:
	var arm := ArmBones.of_file("r")
	var thin := HandSeat.frame(arm, THIN).origin.dot(arm.back)
	var thick := HandSeat.frame(arm, THICK).origin.dot(arm.back)
	expect_near(thin - thick, THICK - THIN, 0.0001)


func when_a_weapon_is_seated_then_the_hand_goes_where_the_weapon_goes() -> void:
	var arm := ArmBones.of_file("r")
	var here := Transform3D(Basis(Vector3(1, 2, 3).normalized(), 0.7), Vector3(0.2, -0.3, -0.4))
	var moved := Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.1, 0.05, 0.0)) * here
	var before := HandSeat.hand(arm, here, 0.0, 0.018)
	var after := HandSeat.hand(arm, moved, 0.0, 0.018)
	expect((moved * here.affine_inverse() * before).is_equal_approx(after), "hand and weapon move as one")


func when_a_handle_is_measured_then_it_is_as_thick_as_its_surface_is_from_its_middle() -> void:
	var ring := PackedVector3Array()
	for step in 8:
		ring.append(Vector3(cos(step * TAU / 8.0) * 0.016, 0.0, sin(step * TAU / 8.0) * 0.016))
	expect_near(HandSeat.radius_of(ring, 0.0), 0.016, 0.0001)


func when_a_plain_haft_has_no_points_in_the_fist_then_it_is_as_thick_as_it_is_either_side() -> void:
	var haft := PackedVector3Array()
	for step in 8:
		haft.append(Vector3(cos(step * TAU / 8.0) * 0.014, -0.6, sin(step * TAU / 8.0) * 0.014))
		haft.append(Vector3(cos(step * TAU / 8.0) * 0.018, 1.4, sin(step * TAU / 8.0) * 0.018))
	expect_near(HandSeat.radius_of(haft, 0.4), 0.016, 0.0001, "halfway up, halfway between")


func when_a_cross_or_a_head_is_near_the_fist_then_it_is_not_taken_for_the_handle() -> void:
	var grip := PackedVector3Array()
	for step in 8:
		grip.append(Vector3(cos(step * TAU / 8.0) * 0.015, 0.0, sin(step * TAU / 8.0) * 0.015))
	grip.append(Vector3(0.1, 0.03, 0.0))   # the end of a cross
	expect_near(HandSeat.radius_of(grip, 0.0), 0.015, 0.0001)


func when_a_fist_closes_then_its_fingers_lie_on_the_handle_and_none_sinks_into_it() -> void:
	for side: String in ["r", "l"]:
		var arm := ArmBones.of_file(side)
		for radius: float in [THIN, 0.018, THICK]:
			var seat := HandSeat.frame(arm, radius)
			var placed := FingerWrap.placed(arm, FingerWrap.closed(arm, seat, radius))
			for finger in ArmBones.FINGERS:
				for bone in 3:
					var from: Vector3 = (placed["%s_0%d" % [finger, bone + 1]] as Transform3D).origin
					var next := "%s_0%d" % [finger, bone + 2] if bone < 2 else finger + "_04_leaf"
					var gap := FingerWrap.gap(from, (placed[next] as Transform3D).origin, seat.origin, seat.basis.y.normalized())
					var where := "%s %s bone %d on a handle %.3f thick" % [side, finger, bone + 1, radius]
					expect(gap > radius + FingerWrap.FLESH[bone] - 0.0012, where + " is sunk into it")
					# the first two fingers reach a handle of any thickness; the last two may fall short of a thin one
					if finger in ["index", "middle"]:
						expect_near(gap, radius + FingerWrap.FLESH[bone], 0.0012, where)


func when_a_thinner_handle_is_held_then_the_fingers_close_further() -> void:
	var arm := ArmBones.of_file("r")
	var tips := {}
	for radius: float in [THIN, THICK]:
		var seat := HandSeat.frame(arm, radius)
		var placed := FingerWrap.placed(arm, FingerWrap.closed(arm, seat, radius))
		var tip: Vector3 = (placed["middle_04_leaf"] as Transform3D).origin
		tips[radius] = tip.distance_to((placed["middle_01"] as Transform3D).origin)
	expect(float(tips[THIN]) < float(tips[THICK]), "a fingertip comes nearer its knuckle round a thin handle")


func when_either_hand_closes_then_its_fingers_curl_to_the_palm_and_its_thumb_the_other_way_round() -> void:
	for side: String in ["r", "l"]:
		var arm := ArmBones.of_file(side)
		var seat := HandSeat.frame(arm, 0.018)
		var placed := FingerWrap.placed(arm, FingerWrap.closed(arm, seat, 0.018))
		var way := seat.basis.y.normalized()
		var round_it := func(stem: String) -> float:
			var from: Vector3 = (placed[stem + "_01"] as Transform3D).origin - seat.origin
			var to: Vector3 = (placed[stem + "_04_leaf"] as Transform3D).origin - seat.origin
			return (from - way * from.dot(way)).cross(to - way * to.dot(way)).dot(way)
		expect((placed["middle_04_leaf"] as Transform3D).origin.dot(arm.back) < (placed["middle_01"] as Transform3D).origin.dot(arm.back), side + ": a fingertip ends on the palm's side of its knuckle")
		expect(float(round_it.call("index")) * float(round_it.call("thumb")) < 0.0, side + ": the thumb goes round the handle against the fingers")
		var thumb_tip: Vector3 = (placed["thumb_04_leaf"] as Transform3D).origin - seat.origin
		expect((thumb_tip - way * thumb_tip.dot(way)).length() < 0.018 + 0.03, side + ": the thumb's tip lies on the handle")
