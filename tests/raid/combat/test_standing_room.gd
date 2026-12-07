extends TestCase

const NOBODY: Array[Vector2] = []


func _anywhere(place: Vector2) -> Vector2:
	return place


## Open ground only east of a wall along x = 0.
func _east_of_the_wall(place: Vector2) -> Vector2:
	return Vector2(maxf(place.x, 0.5), place.y)


func when_nobody_stands_there_then_a_man_is_set_down_where_he_was_to_stand() -> void:
	expect_eq(StandingRoom.near(Vector2(3, 4), NOBODY, _anywhere), Vector2(3, 4))


func when_a_man_stands_on_the_very_spot_then_the_next_is_set_down_a_stride_off() -> void:
	var taken: Array[Vector2] = [Vector2(3, 4)]
	var at := StandingRoom.near(Vector2(3, 4), taken, _anywhere)
	expect(at.distance_to(Vector2(3, 4)) >= StandingRoom.APART - 0.001, "%.2f m off" % at.distance_to(Vector2(3, 4)))
	expect(at.distance_to(Vector2(3, 4)) <= StandingRoom.APART * 1.01, "and no further than he need be")


func when_a_party_is_set_down_on_one_spot_then_no_two_of_its_men_are_within_a_stride() -> void:
	var taken: Array[Vector2] = []
	for i in 9:
		taken.append(StandingRoom.near(Vector2.ZERO, taken, _anywhere))
	for i in taken.size():
		for k in i:
			expect(taken[i].distance_to(taken[k]) >= StandingRoom.APART - 0.001, "men %d and %d are %.2f m apart" % [k, i, taken[i].distance_to(taken[k])])


func when_the_spot_is_in_a_wall_then_the_men_stand_apart_on_the_open_ground_beside_it() -> void:
	var taken: Array[Vector2] = []
	for i in 4:
		var at := StandingRoom.near(Vector2(-2, 0), taken, _east_of_the_wall)
		expect(at.x >= 0.5, "on the open side: %s" % str(at))
		expect(StandingRoom.is_free(at, taken), "man %d stands on another" % i)
		taken.append(at)


func when_there_is_no_room_within_reach_then_he_is_set_down_on_the_nearest_open_ground_all_the_same() -> void:
	var one_place := func(_p: Vector2) -> Vector2: return Vector2(7, 7)
	var taken: Array[Vector2] = [Vector2(7, 7)]
	expect_eq(StandingRoom.near(Vector2(0, 0), taken, one_place), Vector2(7, 7))
