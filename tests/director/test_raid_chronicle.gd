extends TestCase


func when_deaths_and_leavings_are_noted_then_each_is_read_on_its_own_in_the_order_it_came() -> void:
	var c := RaidChronicle.new()
	c.add(RaidDeath.new(FactionDb.HOST, FactionDb.HOST, "levy", "", "", "player"))
	c.add(RaidLeaving.new(FactionDb.BANDITS, "gang:1", 2, false))
	c.add(RaidDeath.new(FactionDb.HOST, FactionDb.HOST, "knight", "", "", ""))
	expect_eq(c.deaths().map(func(d: RaidDeath) -> String: return d.unit), ["levy", "knight"])
	expect_eq(c.leavings().size(), 1)
	expect_eq(c.entries.size(), 3)


func when_a_chronicle_is_copied_then_what_comes_after_is_not_in_the_copy() -> void:
	var c := RaidChronicle.new()
	c.witnesses = 2
	var kept := c.copy()
	c.add(RaidLeaving.new(FactionDb.BANDITS, "gang:1", 0, true))
	c.witnesses = 5
	expect(kept.entries.is_empty())
	expect_eq(kept.witnesses, 2)
