extends TestCase


func when_the_steps_are_laid_end_to_end_then_their_shares_make_up_the_whole() -> void:
	var whole := 0.0
	for s: Array in RaidLoading.STEPS:
		whole += float(s[2])
	expect_near(whole, 1.0, 0.001)


func when_a_raid_begins_to_be_built_then_nothing_of_it_is_done() -> void:
	expect_near(RaidLoading.done_before(RaidLoading.SOUNDS), 0.0, 0.001)


func when_the_steps_are_taken_in_order_then_each_begins_further_along_than_the_last() -> void:
	var last := -1.0
	for s: Array in RaidLoading.STEPS.slice(0, RaidLoading.STEPS.size() - 1):
		var done := RaidLoading.done_before(str(s[0]))
		expect(done > last, "%s begins at %.2f, after %.2f" % [s[0], done, last])
		last = done


func when_the_party_is_waited_for_then_the_whole_is_done() -> void:
	expect_near(RaidLoading.done_before(RaidLoading.PARTY), 1.0, 0.001)


func when_the_world_is_raised_then_the_screen_names_the_place() -> void:
	expect_eq(RaidLoading.says(RaidLoading.WORLD, "Dunmere"), "Raising Dunmere")
	expect_eq(RaidLoading.says(RaidLoading.GRID, "Dunmere"), "Finding where a man can walk")


func when_every_step_is_asked_what_it_says_then_each_says_something() -> void:
	for s: Array in RaidLoading.STEPS:
		expect(RaidLoading.says(str(s[0]), "Dunmere") != "", str(s[0]))
