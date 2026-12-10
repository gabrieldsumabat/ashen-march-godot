extends TestCase


func _bend() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10)])


func when_a_place_is_beside_a_line_then_its_distance_is_to_the_nearest_leg() -> void:
	expect_near(Polyline.distance(_bend(), Vector2(5, 3)), 3.0, 0.0001, "above the first leg")
	expect_near(Polyline.distance(_bend(), Vector2(12, 6)), 2.0, 0.0001, "beside the second leg")


func when_a_line_has_one_point_then_nothing_is_near_it() -> void:
	expect_eq(Polyline.distance(PackedVector2Array([Vector2.ZERO]), Vector2.ZERO), INF)


func when_a_place_is_nearest_the_second_leg_then_nearest_names_that_leg_and_the_point_on_it() -> void:
	var on := Polyline.nearest(_bend(), Vector2(13, 4))
	expect_eq(on.leg, 1)
	expect_eq(on.at, Vector2(10, 4))


func when_a_line_bends_then_its_length_is_the_sum_of_its_legs() -> void:
	expect_near(Polyline.length(_bend()), 20.0, 0.0001)
	expect_eq(Polyline.length(PackedVector2Array([Vector2(3, 3)])), 0.0, "a single point has no length")


func when_stops_are_set_along_a_line_then_each_leg_is_cut_into_even_steps_with_both_ends() -> void:
	var stops := Polyline.stops(PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 4)]), 5.0)
	expect_eq(stops, PackedVector2Array([Vector2(0, 0), Vector2(5, 0), Vector2(10, 0), Vector2(10, 0), Vector2(10, 4)]),
		"two steps on the first leg, one at least on the short second")


func when_a_place_is_inside_an_outline_then_it_is_none_outside_it() -> void:
	var square := PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4)])
	expect_eq(Polyline.outside(square, Vector2(2, 2)), 0.0)
	expect_near(Polyline.outside(square, Vector2(-3, 2)), 3.0, 0.0001, "the closing edge counts")


func when_points_are_boxed_then_the_corners_are_the_lowest_and_highest_of_them() -> void:
	var box := Polyline.corners(PackedVector2Array([Vector2(3, -1), Vector2(-2, 5), Vector2(1, 2)]))
	expect_eq(box[0], Vector2(-2, -1))
	expect_eq(box[1], Vector2(3, 5))
