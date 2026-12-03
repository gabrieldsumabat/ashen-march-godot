extends TestCase


func when_one_side_wins_more_rounds_then_it_is_called_the_leader() -> void:
	var v := VersusBalance.new()
	for w in ["order", "mamluks", "order", "order"]:
		v.add(w)
	expect_eq(v.leader(), "order")
	expect(v.verdict().begins_with("order wins more"), v.verdict())
	expect(v.verdict().contains("order 3") and v.verdict().contains("mamluks 1"), v.verdict())


func when_both_sides_win_as_many_then_it_is_even() -> void:
	var v := VersusBalance.new()
	for w in ["order", "mamluks"]:
		v.add(w)
	expect_eq(v.leader(), "")
	expect(v.verdict().begins_with("even"), v.verdict())


func when_a_round_runs_out_of_time_then_it_counts_for_nobody() -> void:
	var v := VersusBalance.new()
	v.add("order")
	v.add("")
	expect_eq(v.undecided, 1)
	expect(v.verdict().contains("1 out of time"), v.verdict())
