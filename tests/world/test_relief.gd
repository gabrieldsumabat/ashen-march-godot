extends TestCase

const SQUARE := [Vector2(-10, -10), Vector2(10, -10), Vector2(10, 10), Vector2(-10, 10)]


func _land(forms: Array) -> Relief:
	return Relief.build(forms, 60.0)


func _mound(height := 4.0, bank := 8.0) -> Dictionary:
	return {"kind": "mound", "outline": PackedVector2Array(SQUARE), "height": height, "bank": bank}


func _pit(depth := 4.0, bank := 1.0) -> Dictionary:
	return {"kind": "pit", "outline": PackedVector2Array(SQUARE), "depth": depth, "bank": bank}


func when_a_plan_names_no_relief_then_the_land_is_flat_everywhere() -> void:
	var land := Relief.new()
	expect(land.flat)
	expect_near(land.height_at(Vector2(12, -40)), 0.0, 0.001)
	expect_false(land.too_steep(Vector2(3, 3)))
	expect(Relief.build([], 60.0).flat)


func when_a_mound_is_raised_then_it_is_level_on_top_and_falls_to_the_ground_over_its_bank() -> void:
	var land := _land([_mound()])
	expect_false(land.flat)
	expect_near(land.height_at(Vector2.ZERO), 4.0, 0.001)
	expect_near(land.height_at(Vector2(9.5, -9.5)), 4.0, 0.001, "level to its edge")
	var half_way := land.height_at(Vector2(14, 0))
	expect(half_way > 1.0 and half_way < 3.0, "half way down its bank: %.2f" % half_way)
	expect_near(land.height_at(Vector2(18.5, 0)), 0.0, 0.05, "at its foot")
	expect_near(land.height_at(Vector2(30, 30)), 0.0, 0.001, "and beyond it the flat")


func when_a_mound_falls_away_then_each_step_down_its_bank_is_lower_than_the_last() -> void:
	var land := _land([_mound()])
	var last := land.height_at(Vector2(10, 0))
	for step in range(1, 17):
		var here := land.height_at(Vector2(10.0 + step * 0.5, 0))
		expect(here <= last + 0.001, "at %.1f m out: %.2f after %.2f" % [step * 0.5, here, last])
		last = here


func when_a_pit_is_dug_then_its_floor_is_level_and_its_sides_too_steep_to_walk() -> void:
	var land := _land([_pit()])
	expect_near(land.height_at(Vector2.ZERO), -4.0, 0.001)
	expect_near(land.height_at(Vector2(-9, 9)), -4.0, 0.001)
	expect_false(land.too_steep(Vector2(5, 5)), "its floor is walked")
	expect(land.too_steep(Vector2(10.5, 0)), "its side is not")
	expect_near(land.height_at(Vector2(12, 0)), 0.0, 0.001, "and its rim is the ground")
	expect(land.in_a_pit(Vector2(0, 0)) and land.in_a_pit(Vector2(10.5, 0)))
	expect_false(land.in_a_pit(Vector2(13, 0)))


func when_a_hill_is_gentle_then_nowhere_on_it_is_too_steep_to_walk() -> void:
	var land := _land([_mound(5.0, 14.0)])
	for step in 60:
		var at := Vector2(8.0 + step * 0.3, 2.0)
		expect_false(land.too_steep(at), "at %.1f: rise over run %.2f" % [at.x, land.steepness(at)])


func when_a_ramp_is_cut_into_a_pit_then_it_runs_from_the_rim_to_the_floor_and_can_be_walked() -> void:
	var ramp := {"kind": "ramp", "points": PackedVector2Array([Vector2(24, 0), Vector2(6, 0)]), "width": 4.0, "shoulder": 1.0}
	var land := _land([_pit(), ramp])
	expect_near(land.height_at(Vector2(24, 0)), 0.0, 0.01, "its top is the ground")
	expect_near(land.height_at(Vector2(6, 0)), -4.0, 0.01, "its foot is the floor")
	expect_near(land.height_at(Vector2(15, 0)), -2.0, 0.05, "half way along it is half way down")
	expect_near(land.height_at(Vector2(15, 1.5)), land.height_at(Vector2(15, -1.5)), 0.01, "level across its width")
	for step in 37:
		expect_false(land.too_steep(Vector2(24.0 - step * 0.5, 0.0)), "at %.1f" % (24.0 - step * 0.5))
	expect(land.too_steep(Vector2(10.5, 8.0)), "the pit's side beside it is still a cliff")


func when_the_ground_under_an_outline_is_asked_for_then_its_lowest_and_highest_are_told() -> void:
	var land := _land([_mound()])
	var on_top := land.span_under(PackedVector2Array([Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)]))
	expect_near(on_top.x, 4.0, 0.001)
	expect_near(on_top.y, 4.0, 0.001)
	var on_the_bank := land.span_under(PackedVector2Array([Vector2(8, -2), Vector2(16, -2), Vector2(16, 2), Vector2(8, 2)]))
	expect(on_the_bank.y - on_the_bank.x > 2.0, "%.2f to %.2f" % [on_the_bank.x, on_the_bank.y])


func when_a_height_is_asked_between_the_lattices_points_then_it_lies_on_the_two_triangles_of_its_square() -> void:
	var land := _land([_mound()])
	var x := int((13.0 + land.half) / Relief.CELL)
	var z := int((0.0 + land.half) / Relief.CELL)
	var h10 := land.heights[z * land.side + x + 1]
	var h01 := land.heights[(z + 1) * land.side + x]
	expect_near(land.height_at(land.point(x, z) + Vector2(0.5, 0.5) * Relief.CELL), (h10 + h01) / 2.0, 0.0001, "the split runs from the corner at x+1 to the one at z+1, as the engine's height field has it")


func when_the_dunmere_plan_is_read_then_its_castle_stands_on_a_hill_and_its_quarry_is_sunk() -> void:
	var plan := MapDb.village("dunmere")
	expect_false(plan.relief.flat)
	expect(plan.relief.height_at(plan.building("castle_keep").at) > 3.0, "the keep's ground: %.1f" % plan.relief.height_at(plan.building("castle_keep").at))
	expect(plan.relief.height_at(plan.building("rock_cave").at) < -3.0, "the cave's ground: %.1f" % plan.relief.height_at(plan.building("rock_cave").at))
	expect_near(plan.relief.height_at(plan.hub), 0.0, 0.001, "the green is on the flat")


func when_a_road_runs_along_a_hillside_then_its_bed_is_level_across_its_width() -> void:
	var road := {"points": PackedVector2Array([Vector2(14, -30), Vector2(14, 30)]), "width": 3.0}
	var bare := _land([_mound()])
	var land := Relief.build([_mound()], 60.0, [road])
	expect(absf(bare.height_at(Vector2(13, 0)) - bare.height_at(Vector2(15, 0))) > 0.5, "the hillside leans across where the road will run")
	expect_near(land.height_at(Vector2(13, 0)), land.height_at(Vector2(15, 0)), 0.02, "the road does not")
	expect_near(land.height_at(Vector2(14, 0)), bare.height_at(Vector2(14, 0)), 0.02, "and it lies at the height of the land under its middle")
	expect_near(land.height_at(Vector2(19, 0)), bare.height_at(Vector2(19, 0)), 0.02, "the land beyond its shoulder is as it was")


func when_a_road_runs_over_flat_land_then_nothing_is_changed() -> void:
	var road := {"points": PackedVector2Array([Vector2(40, -30), Vector2(40, 30)]), "width": 3.0}
	var land := Relief.build([_mound()], 60.0, [road])
	expect_near(land.height_at(Vector2(40, 5)), 0.0, 0.001)
