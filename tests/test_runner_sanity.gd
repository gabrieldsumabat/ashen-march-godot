extends TestCase


func when_two_numbers_are_equal_then_expect_eq_records_no_failure() -> void:
	var probe := TestCase.new()
	probe.expect_eq(2, 2)
	expect(probe.failures.is_empty())


func when_two_numbers_differ_then_expect_eq_records_a_failure() -> void:
	var probe := TestCase.new()
	probe.expect_eq(2, 3)
	expect_eq(probe.failures.size(), 1)
