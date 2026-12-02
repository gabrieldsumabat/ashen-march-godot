extends TestCase


func when_a_guard_takes_a_blow_then_it_is_guarded_and_stopped() -> void:
	for r in [BlowResult.BLOCK, BlowResult.PARRY, BlowResult.GUARD_DOWN]:
		expect(BlowResult.is_guarded(r), "%s is the guard taking it" % r)
		expect(BlowResult.is_stopped(r), "%s stops the blade" % r)
		expect_false(BlowResult.is_through(r), "%s lets no blood" % r)


func when_a_blow_glances_then_it_is_stopped_but_not_guarded() -> void:
	expect(BlowResult.is_stopped(BlowResult.GLANCE), "armour turns the blade")
	expect_false(BlowResult.is_guarded(BlowResult.GLANCE), "no guard was needed")


func when_a_blow_gets_through_then_it_is_through_and_not_stopped() -> void:
	for r in [BlowResult.HIT, BlowResult.GUARD_BREAK]:
		expect(BlowResult.is_through(r), "%s draws blood" % r)
		expect_false(BlowResult.is_stopped(r), "%s is not stopped" % r)


func when_a_blow_misses_then_it_is_neither_stopped_nor_through() -> void:
	expect_false(BlowResult.is_stopped(BlowResult.MISS) or BlowResult.is_through(BlowResult.MISS), "a miss does nothing")
