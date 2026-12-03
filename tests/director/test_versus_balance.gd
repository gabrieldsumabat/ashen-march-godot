extends TestCase


func when_the_winners_keep_fewer_than_two_men_on_average_then_the_match_is_balanced() -> void:
	var v := VersusBalance.new()
	for left in [1, 2, 1, 3, 1]:
		v.add(left)
	expect_near(v.average(), 1.6, 0.001)
	expect(v.balanced())


func when_the_winners_keep_two_or_more_on_average_then_it_is_one_sided() -> void:
	var v := VersusBalance.new()
	for left in [4, 3, 2, 1]:
		v.add(left)
	expect_near(v.average(), 2.5, 0.001)
	expect_false(v.balanced())
	expect(v.verdict().contains("one-sided"), v.verdict())


func when_a_round_runs_out_of_time_then_it_is_left_out_of_the_average_and_counted_apart() -> void:
	var v := VersusBalance.new()
	v.add(1)
	v.add(-1)
	expect_near(v.average(), 1.0, 0.001)
	expect_eq(v.undecided, 1)
	expect(v.verdict().contains("1 out of time"), v.verdict())


func when_no_round_is_won_then_nothing_is_called_balanced() -> void:
	var v := VersusBalance.new()
	v.add(-1)
	expect_false(v.balanced())
