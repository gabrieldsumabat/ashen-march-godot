extends TestCase


## Open ground 20 m across with a wall across the middle of it, from the west edge to x = 4.
func _walled() -> NavGrid:
	var nav := NavGrid.blank(10.0)
	nav.draw_line(Vector2(-10, 0), Vector2(4, 0), 0.5, true)
	return nav


func when_nothing_is_in_the_way_then_he_walks_straight_there() -> void:
	var route := Route.new()
	var to := Vector2(3, 6)
	expect_eq(route.next(NavGrid.blank(10.0), Vector2(-5, -5), to, 0.0), to)
	expect(route.straight)


func when_a_wall_is_in_the_way_then_he_walks_to_a_corner_first() -> void:
	var route := Route.new()
	var nav := _walled()
	var first := route.next(nav, Vector2(0, -5), Vector2(0, 5), 0.0)
	expect_false(route.straight)
	expect(first.x > 4.0, "round the wall's end: %s" % str(first))
	expect(nav.clear(Vector2(0, -5), first))


func when_he_comes_to_a_corner_then_he_goes_on_to_the_next() -> void:
	var route := Route.new()
	var nav := _walled()
	var here := Vector2(0, -5)
	var to := Vector2(0, 5)
	var now := 0.0
	for i in 400:
		var step := route.next(nav, here, to, now)
		if here.distance_to(to) < 0.2:
			break
		here = here.move_toward(step, 0.1)
		now += 1.0 / 30.0
	expect(here.distance_to(to) < 0.2, "he arrives: he is at %s" % str(here))


func when_finding_a_way_is_rationed_then_he_asks_only_when_he_needs_one() -> void:
	var asked := [0]
	var may := func() -> bool:
		asked[0] += 1
		return true
	var route := Route.new()
	route.next(NavGrid.blank(10.0), Vector2(-5, -5), Vector2(3, 6), 0.0, may)
	expect_eq(asked[0], 0, "a straight walk asks for none")
	var nav := _walled()
	route.next(nav, Vector2(0, -5), Vector2(0, 5), 1.0, may)
	route.next(nav, Vector2(0, -4.9), Vector2(0, 5), 1.02, may)
	route.next(nav, Vector2(0, -4.8), Vector2(0, 5), 1.04, may)
	expect_eq(asked[0], 1, "one way found, and kept")


func when_he_may_not_find_a_way_this_frame_then_he_keeps_on_as_he_was() -> void:
	var route := Route.new()
	var to := Vector2(0, 5)
	var step := route.next(_walled(), Vector2(0, -5), to, 0.0, func() -> bool: return false)
	expect_eq(step, to, "with no way yet he makes for the place itself")
	expect(route.corners.is_empty())


func when_the_place_moves_far_then_the_way_is_found_afresh() -> void:
	var route := Route.new()
	var nav := _walled()
	route.next(nav, Vector2(0, -5), Vector2(0, 5), 0.0)
	var old_end: Vector2 = route.corners[route.corners.size() - 1]
	route.next(nav, Vector2(0, -5), Vector2(-6, 5), 0.05)
	expect_ne(route.corners[route.corners.size() - 1], old_end)
	expect_eq(route.goal, Vector2(-6, 5))


func when_he_is_stuck_and_forgets_his_way_then_the_next_step_finds_one_from_where_he_stands() -> void:
	var route := Route.new()
	var nav := _walled()
	route.next(nav, Vector2(0, -5), Vector2(0, 5), 0.0)
	route.forget()
	expect(route.corners.is_empty())
	var step := route.next(nav, Vector2(2, -1), Vector2(0, 5), 0.1)
	expect(nav.clear(Vector2(2, -1), step), "the first leg starts where he is")


func when_the_place_is_walled_off_then_he_goes_as_near_as_he_can_and_stands() -> void:
	var route := Route.new()
	var nav := NavGrid.blank(10.0)
	nav.draw_line(Vector2(-10, 0), Vector2(10, 0), 0.5, true)
	var here := Vector2(0, -5)
	var to := Vector2(0, 5)
	var now := 0.0
	for i in 300:
		here = here.move_toward(route.next(nav, here, to, now), 0.1)
		now += 1.0 / 30.0
	expect_false(route.reached)
	expect(here.y < 0.0, "he has not walked through the wall")
	expect(here.distance_to(Vector2(0, -0.7)) < 1.0, "he stands by it, as near as he can come: %s" % str(here))
