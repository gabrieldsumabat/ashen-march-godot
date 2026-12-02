extends TestCase


func when_a_party_is_bigger_than_the_table_then_its_places_come_round_again() -> void:
	expect_eq(FormationSlots.party_offset(0), Vector2.ZERO, "the leader stands at the middle")
	expect_eq(FormationSlots.party_offset(FormationSlots.PARTY.size()), Vector2.ZERO, "the next round starts again")


func when_a_line_stands_on_its_foe_then_it_has_no_way_to_face() -> void:
	expect_eq(FormationSlots.facing(Vector3(1, 0, 1), Vector3(1, 3, 1)), Vector3.ZERO, "no direction without distance")


func when_a_line_faces_a_foe_then_it_faces_flat_and_unit_toward_him() -> void:
	var dir := FormationSlots.facing(Vector3.ZERO, Vector3(0, 5, -4))
	expect_near(dir.length(), 1.0, 0.001, "a unit direction")
	expect_eq(dir.y, 0.0, "flat")
	expect(dir.z < 0.0, "toward the foe")


func when_men_stand_in_a_row_across_the_way_then_they_are_ordered_across_the_line() -> void:
	var at: Array[Vector3] = [Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 0)]
	var middle := FormationSlots.middle(at)
	var order := FormationSlots.across_the_line(at, middle, Vector3(0, 0, -1))
	expect_eq(order, [0, 2, 1] as Array[int], "facing -z, the first is the man furthest +x")


func when_slots_are_counted_then_they_run_from_the_middle_of_the_line() -> void:
	expect_eq(FormationSlots.line_slot(1, 3), 0.0, "the middle of three")
	expect_eq(FormationSlots.line_slot(0, 4), -1.5, "the far left of four")
	expect_eq(FormationSlots.line_slot(3, 4), 1.5, "and the far right")
