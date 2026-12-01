extends TestCase

const FRAME := 1.0 / 60.0


## Feeds a watch so many seconds of a man who means to go at a pace and really goes at another.
func _walk(watch: StuckWatch, seconds: float, means: float, goes: float, from := Vector2.ZERO) -> int:
	var stuck := 0
	var at := from
	for i in int(seconds / FRAME):
		at.x += goes * FRAME
		if watch.feed(FRAME, means, at):
			stuck += 1
	return stuck


func when_he_walks_as_he_means_to_then_he_is_not_stuck() -> void:
	var watch := StuckWatch.new()
	expect_eq(_walk(watch, 3.0, 2.0, 2.0), 0)
	expect(watch.stretches >= 4, "but the stretches he walked are counted")


func when_he_means_to_walk_and_does_not_move_then_he_is_stuck() -> void:
	var watch := StuckWatch.new()
	expect(_walk(watch, 1.5, 2.0, 0.0) >= 2)
	expect_eq(watch.in_a_row, watch.stuck)


func when_he_stands_because_he_means_to_then_he_is_not_stuck() -> void:
	var watch := StuckWatch.new()
	expect_eq(_walk(watch, 3.0, 0.0, 0.0), 0)
	expect_eq(watch.stretches, 0)


func when_he_only_shuffles_into_his_place_then_he_is_not_stuck() -> void:
	var watch := StuckWatch.new()
	expect_eq(_walk(watch, 3.0, StuckWatch.MEANS_TO * 0.8, 0.0), 0)


func when_he_creeps_along_a_wall_at_a_crawl_then_he_is_stuck() -> void:
	var watch := StuckWatch.new()
	expect(_walk(watch, 1.3, 3.0, 0.3) >= 1, "a tenth of his pace is not walking")


func when_he_gets_free_then_the_count_in_a_row_starts_again() -> void:
	var watch := StuckWatch.new()
	_walk(watch, 1.3, 2.0, 0.0)
	expect(watch.in_a_row >= 2)
	_walk(watch, 0.7, 2.0, 2.0)
	expect_eq(watch.in_a_row, 0)


func when_he_is_stuck_again_and_again_then_he_tries_one_side_the_other_and_then_back() -> void:
	expect_eq(StuckWatch.way_out(1), "left")
	expect_eq(StuckWatch.way_out(2), "right")
	expect_eq(StuckWatch.way_out(3), "back")
	expect_eq(StuckWatch.way_out(4), "left")


func when_he_steps_aside_then_it_is_across_the_way_he_was_going_and_a_little_on() -> void:
	var going := Vector2(0, -1)
	var left := StuckWatch.step("left", going)
	var right := StuckWatch.step("right", going)
	expect(left.dot(going) > 0.0 and right.dot(going) > 0.0, "still a little forward")
	expect(left.dot(right) < 0.0, "to opposite sides")
	expect(StuckWatch.step("back", going).dot(going) < 0.0, "back is back")
	expect_near(left.length(), 1.0, 0.001)


func when_he_was_going_nowhere_then_there_is_no_step_to_take() -> void:
	expect_eq(StuckWatch.step("left", Vector2.ZERO), Vector2.ZERO)
