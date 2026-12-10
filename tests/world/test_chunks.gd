extends TestCase


func _at(p: Vector3) -> Vector3:
	return p


func when_things_stand_in_two_squares_then_each_square_has_its_own_in_the_order_they_came() -> void:
	var by := Chunks.by_square([Vector3(1, 0, 1), Vector3(50, 0, 1), Vector3(2, 0, 3)], 48.0, _at)
	expect_eq(by.size(), 2)
	expect_eq(by[Vector2i(0, 0)], [Vector3(1, 0, 1), Vector3(2, 0, 3)])
	expect_eq(by[Vector2i(1, 0)], [Vector3(50, 0, 1)])


func when_a_thing_stands_west_of_the_middle_of_the_map_then_its_square_is_below_nothing() -> void:
	var by := Chunks.by_square([Vector3(-1, 0, -1)], 48.0, _at)
	expect(by.has(Vector2i(-1, -1)), "squares go on past the middle")


func when_a_square_is_drawn_then_it_stands_at_its_middle() -> void:
	expect_eq(Chunks.middle(Vector2i(1, -1), 48.0), Vector3(72, 0, -24))
