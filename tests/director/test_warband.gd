extends TestCase


func when_a_man_joins_a_party_then_he_is_alive_unseen_and_cost_nothing() -> void:
	var b := Warband.of(FactionDb.BANDITS, ["bandit_levy"])
	b.add_man("bandit_thrall")
	expect_eq(b.alive, [true, true] as Array[bool])
	expect_eq(b.saw_you, [false, false] as Array[bool], "nobody has seen you")
	expect_eq(b.prices, [0.0, 0.0] as Array[float], "no gang paid for him")
