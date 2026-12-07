extends TestCase


func _templates() -> Array:
	return FactionDb.FACTIONS[FactionDb.HOST].templates


func when_a_party_is_beaten_then_the_duke_may_field_half_its_cost_more() -> void:
	var b := HostBudget.new()
	b.beaten(4.0)
	expect_near(b.most, HostBudget.START + 2.0, 0.001)


func when_less_than_half_stands_then_he_wants_a_fresh_wave() -> void:
	var b := HostBudget.new()
	expect_near(b.most, 4.0, 0.001, "he starts small")
	expect_false(b.wants_more(2.0), "half still stands")
	expect(b.wants_more(1.9))


func when_the_pressure_rises_then_he_may_field_that_much_more() -> void:
	var b := HostBudget.new()
	b.grow(RaidHost.TICK_GROWS)
	expect_near(b.most, HostBudget.START + 6.0, 0.001)
	b.grow(RaidHost.FIGHT_GROWS)
	expect_near(b.most, HostBudget.START + 7.0, 0.001)


func when_a_wave_is_sent_then_no_party_costs_more_than_a_third_and_it_fills_no_more_than_the_most() -> void:
	var b := HostBudget.new(15.0)
	for i in 40:
		var picks := b.wave(_templates(), 6.0, Dice.new(i))
		var cost := 0.0
		for t: Dictionary in picks:
			expect(HostBudget.cost_of(t) <= 5.0, str(t.id))
			cost += HostBudget.cost_of(t)
		expect(cost <= 9.0 + 0.001, "%.0f of 9" % cost)
		expect(cost > 9.0 - 2.0, "filled as near as the cheapest allows: %.0f" % cost)


func when_the_duke_has_lost_much_then_his_parties_are_stronger_and_more() -> void:
	var small := HostBudget.new(12.0)
	var big := HostBudget.new(60.0)
	var dearest_small := 0.0
	var dearest_big := 0.0
	var many := 0
	for i in 30:
		for t: Dictionary in small.wave(_templates(), 0.0, Dice.new(i)):
			dearest_small = maxf(dearest_small, HostBudget.cost_of(t))
		var picks := big.wave(_templates(), 0.0, Dice.new(i))
		many = maxi(many, picks.size())
		for t: Dictionary in picks:
			dearest_big = maxf(dearest_big, HostBudget.cost_of(t))
	expect(dearest_small <= 4.0, "at 12, nothing dearer than 4")
	expect(dearest_big >= 12.0, "at 60, a captain's squad or a lance: %.0f" % dearest_big)
	expect(many >= 3, "and more of them")


func when_a_party_is_to_be_avenged_then_the_hunting_party_goes_first() -> void:
	var b := HostBudget.new(12.0)
	var picks := b.wave(_templates(), 0.0, Dice.new(1), "hunting")
	expect_eq(str(picks[0].id), "hunting")
	expect_eq(picks.filter(func(t: Dictionary) -> bool: return t.id == "hunting").size(), 1, "one")


func when_a_party_stands_half_cut_down_then_it_counts_for_half_its_cost() -> void:
	expect_near(HostBudget.standing_worth(4.0, 2, 4), 2.0, 0.001)
