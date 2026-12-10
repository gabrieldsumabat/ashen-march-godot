extends TestCase

const MIDDLE := Vector2(10, 20)


func when_a_place_is_within_its_reach_then_it_holds_it_and_not_beyond() -> void:
	var g := Ground.new(MIDDLE, 5.0)
	expect(g.holds(MIDDLE + Vector2(5, 0)), "its edge is on it")
	expect_false(g.holds(MIDDLE + Vector2(5.1, 0)))
	expect(g.holds(MIDDLE + Vector2(7, 0), 2.0), "and so is a place within what is asked past its edge")


func when_a_place_on_it_is_moved_clear_then_it_goes_out_the_way_it_lay() -> void:
	var g := Ground.new(MIDDLE, 5.0)
	var out := g.clear_of(MIDDLE + Vector2(0, 2), Vector2.ZERO, 3.0)
	expect_eq(out, MIDDLE + Vector2(0, 5.0 + 3.0 + Ground.CLEAR))
	expect_false(g.holds(out, 3.0))


func when_the_place_is_its_very_middle_then_it_goes_out_toward_where_it_was_come_from() -> void:
	var g := Ground.new(MIDDLE, 5.0)
	var out := g.clear_of(MIDDLE, MIDDLE + Vector2(-30, 0), 0.0)
	expect_eq(out, MIDDLE + Vector2(-(5.0 + Ground.CLEAR), 0))


func when_there_is_no_zone_then_there_is_no_ground() -> void:
	expect(Ground.of_zone({}) == null)


func when_a_zone_gives_its_reach_then_the_ground_is_it_and_what_is_asked_past_it() -> void:
	var g := Ground.of_zone({"pos": MIDDLE, "radius": 12.0}, 6.0)
	expect_eq(g.pos, MIDDLE)
	expect_near(g.radius, 18.0, 0.001)
	expect_near(Ground.of_zone({"pos": MIDDLE}).radius, Ground.ZONE_REACH, 0.001, "a zone that gives none")


func when_the_map_draws_a_holds_zone_then_its_ground_is_round_the_zone() -> void:
	var hold := {"id": "rock_woods", "pos": Vector2(1, 1), "radius": 20.0}
	var drawn := Ground.of_hold({"zones": [{"id": "rock_woods", "pos": MIDDLE, "radius": 3.0}]}, hold)
	expect_eq(drawn.pos, MIDDLE)
	expect_near(drawn.radius, 20.0, 0.001, "by the hold's own reach")
	expect_eq(Ground.of_hold({}, hold).pos, Vector2(1, 1), "and round the hold itself where the map draws none")
