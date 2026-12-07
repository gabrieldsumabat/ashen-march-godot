extends TestCase


func _templates() -> Array:
	return FactionDb.FACTIONS[FactionDb.HOST].templates


func when_a_party_is_beaten_then_the_duke_may_field_half_its_cost_more() -> void:
	var b := HostBudget.new()
	b.beaten(4.0)
	expect_near(b.most, HostBudget.START + 2.0, 0.001)


func when_less_than_half_stands_then_he_wants_a_fresh_wave() -> void:
	var b := HostBudget.new()
	expect_near(b.most, HostBudget.START, 0.001)
	expect_false(b.wants_more(HostBudget.START * 0.5), "half still stands")
	expect(b.wants_more(HostBudget.START * 0.5 - 0.1))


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


## Two parties standing on every rung of his ladder: every rung is open to him.
func _every_rung() -> Dictionary:
	var out := {}
	for t: Dictionary in _templates():
		out[HostBudget.rung_of(t)] = HostBudget.RUNG_NEEDS
	return out


func when_the_duke_has_lost_much_then_his_parties_are_stronger_and_more() -> void:
	var small := HostBudget.new(12.0)
	var big := HostBudget.new(60.0)
	var dearest_small := 0.0
	var dearest_big := 0.0
	var many := 0
	for i in 30:
		for t: Dictionary in small.wave(_templates(), 0.0, Dice.new(i), "", -1, _every_rung()):
			dearest_small = maxf(dearest_small, HostBudget.cost_of(t))
		var picks := big.wave(_templates(), 0.0, Dice.new(i), "", -1, _every_rung())
		many = maxi(many, picks.size())
		for t: Dictionary in picks:
			dearest_big = maxf(dearest_big, HostBudget.cost_of(t))
	expect(dearest_small <= 4.0, "at 12, nothing dearer than 4")
	expect(dearest_big >= 12.0, "at 60, a captain's squad or a lance: %.0f" % dearest_big)
	expect(many >= 3, "and more of them")


func when_a_party_is_to_be_avenged_then_the_hunting_party_goes_first() -> void:
	var b := HostBudget.new(12.0)
	var picks := b.wave(_templates(), 0.0, Dice.new(1), "hunting", -1, {1: 2})
	expect_eq(str(picks[0].id), "hunting")
	expect_eq(picks.filter(func(t: Dictionary) -> bool: return t.id == "hunting").size(), 1, "one")


func when_a_party_is_to_be_avenged_and_fewer_than_two_patrols_stand_then_patrols_come_before_any_hunting_party() -> void:
	var b := HostBudget.new(12.0)
	var picks := b.wave(_templates(), 0.0, Dice.new(1), "hunting", -1, {1: 1})
	expect_eq(str(picks[0].id), "patrol")


func when_none_of_his_parties_stand_then_a_wave_begins_with_two_patrols() -> void:
	for i in 30:
		var picks := HostBudget.new(40.0).wave(_templates(), 0.0, Dice.new(i))
		expect_eq(str(picks[0].id), "patrol", "seed %d" % i)
		expect_eq(str(picks[1].id), "patrol", "seed %d" % i)


func when_two_parties_stand_on_a_rung_then_the_rung_above_is_open_and_no_higher() -> void:
	var patrols := {1: 2}
	for t: Dictionary in _templates():
		expect_eq(HostBudget.rung_open(t, patrols), HostBudget.rung_of(t) <= 2, str(t.id))
	expect_false(HostBudget.rung_open(_templates()[1], {1: 1}), "one patrol is not enough for a guarding party")
	expect(HostBudget.rung_open(_templates()[0], {}), "a patrol he may always buy")


func when_a_wave_is_bought_then_no_party_in_it_is_of_a_rung_whose_lower_rung_held_fewer_than_two_before_it() -> void:
	for i in 40:
		var on := {}
		for t: Dictionary in HostBudget.new(80.0).wave(_templates(), 0.0, Dice.new(i)):
			expect(HostBudget.rung_open(t, on), "seed %d: %s bought with %s standing" % [i, t.id, str(on)])
			on[HostBudget.rung_of(t)] = int(on.get(HostBudget.rung_of(t), 0)) + 1


func when_every_template_is_weighed_then_a_dearer_one_never_stands_on_a_lower_rung() -> void:
	var by_cost := _templates().duplicate()
	by_cost.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return HostBudget.cost_of(a) < HostBudget.cost_of(b))
	for i in by_cost.size() - 1:
		expect(HostBudget.rung_of(by_cost[i]) <= HostBudget.rung_of(by_cost[i + 1]), "%s under %s" % [by_cost[i].id, by_cost[i + 1].id])


func when_a_party_stands_half_cut_down_then_it_counts_for_half_its_cost() -> void:
	expect_near(HostBudget.standing_worth(4.0, 2, 4), 2.0, 0.001)
