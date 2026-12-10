extends TestCase


func _place(p: Variant) -> Variant:
	return p


func when_several_stand_about_then_the_nearest_is_chosen() -> void:
	var places: Array = [Vector3(5, 0, 0), Vector3(1, 0, 1), Vector3(-3, 0, 0)]
	expect_eq(Nearest.of(places, Vector3.ZERO, INF, _place), Vector3(1, 0, 1))


func when_two_are_as_near_then_the_first_of_them_is_chosen() -> void:
	var places: Array = [Vector2(2, 0), Vector2(0, 2), Vector2(-2, 0)]
	expect_eq(Nearest.of(places, Vector2.ZERO, INF, _place), Vector2(2, 0))


func when_none_is_within_reach_then_none_is_chosen() -> void:
	var places: Array = [Vector2(4, 0), Vector2(0, 5)]
	expect_eq(Nearest.of(places, Vector2.ZERO, 3.0, _place), null)


func when_there_is_nothing_to_choose_among_then_none_is_chosen() -> void:
	expect_eq(Nearest.of([], Vector3.ZERO, INF, _place), null)
