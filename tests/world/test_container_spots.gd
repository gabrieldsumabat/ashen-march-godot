extends TestCase


func when_nothing_is_in_the_way_then_a_container_stands_where_the_map_put_it() -> void:
	var at := Vector2(4.0, 7.0)
	expect_eq(ContainerSpots.settle(at, [], func(_p: Vector2) -> bool: return true), at)


func when_a_table_stands_where_the_map_put_it_then_it_stands_at_the_nearest_clear_place() -> void:
	var at := Vector2(4.0, 7.0)
	var table := func(p: Vector2) -> bool: return p.distance_to(at) > 0.7
	var stood := ContainerSpots.settle(at, [], table)
	expect(stood.distance_to(at) > 0.7, "off the table")
	expect(stood.distance_to(at) <= 0.8 + 0.001, "and no further than it need go: %.2f" % stood.distance_to(at))


func when_another_container_stands_there_then_it_keeps_apart_from_it() -> void:
	var at := Vector2(4.0, 7.0)
	var stood := ContainerSpots.settle(at, [at + Vector2(0.2, 0.0)], func(_p: Vector2) -> bool: return true)
	expect(stood.distance_to(at + Vector2(0.2, 0.0)) >= ContainerSpots.APART)


func when_nowhere_round_about_is_clear_then_it_stays_where_the_map_put_it() -> void:
	var at := Vector2(4.0, 7.0)
	expect_eq(ContainerSpots.settle(at, [], func(_p: Vector2) -> bool: return false), at)


func when_places_are_tried_then_they_go_outward_and_never_past_the_reach() -> void:
	var at := Vector2.ZERO
	var last := 0.0
	for place in ContainerSpots.tries(at):
		expect(place.length() >= last - 0.001, "%s came nearer than the try before" % place)
		expect(place.length() <= ContainerSpots.REACH + 0.001, "%s is past the reach" % place)
		last = place.length()


func when_a_container_would_stand_in_a_doorway_then_it_is_in_the_way() -> void:
	var door := [[Vector2(0, -1.3), Vector2(0, 1.3)]]
	expect(ContainerSpots.in_a_way(Vector2(0.3, 0.5), 0.4, door), "a barrel in the door")
	expect(ContainerSpots.in_a_way(Vector2(1.0, 0.0), 0.4, door), "or so near that nobody could pass it")
	expect_false(ContainerSpots.in_a_way(Vector2(2.0, 0.0), 0.4, door), "two metres along the wall it is not")


func when_a_barrel_is_put_in_a_doorway_then_it_settles_clear_of_it() -> void:
	var door := [[Vector2(0, -1.3), Vector2(0, 1.3)]]
	var free := func(p: Vector2) -> bool: return not ContainerSpots.in_a_way(p, 0.4, door)
	var stood := ContainerSpots.settle(Vector2(0, 0.5), [], free)
	expect_false(ContainerSpots.in_a_way(stood, 0.4, door), "it stands at %s" % str(stood))
