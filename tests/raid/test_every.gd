extends TestCase


func when_less_than_the_period_has_gone_by_then_it_has_not_come_round() -> void:
	var every := Every.new(1.0)
	expect_false(every.passed(0.4))
	expect_false(every.passed(0.4))


func when_the_period_has_gone_by_then_it_has_come_round() -> void:
	var every := Every.new(1.0)
	every.passed(0.6)
	expect(every.passed(0.4))


func when_it_has_come_round_then_the_count_starts_again_from_nothing() -> void:
	var every := Every.new(1.0)
	expect(every.passed(1.7))
	expect_false(every.passed(0.5), "the 0.7 over was not kept")
	expect(every.passed(0.5))
