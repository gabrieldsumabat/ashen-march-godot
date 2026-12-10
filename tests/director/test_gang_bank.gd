extends TestCase


func when_a_man_is_priced_then_it_is_his_rank_and_the_worth_of_his_kit() -> void:
	var levy := GangBank.man_price("bandit_levy", "rabble")
	expect(levy > GangBank.RANK_PRICE, "a levy with a cudgel: %.0f" % levy)
	expect(GangBank.man_price("bandit_raider", "deserters") > levy * 3.0, "a raider in mail costs far more")


func when_a_style_fields_parties_then_they_are_its_sizes_and_roster_cheapest_first() -> void:
	var all := GangBank.parties("fenmen")
	expect_eq(all.size(), 1, "always three marauders")
	expect_eq(all[0], ["bandit_marauder", "bandit_marauder", "bandit_marauder"])
	var deserters := GangBank.parties("deserters")
	for p: Array in deserters:
		var ranks := 0
		for u in p:
			ranks += CombatRank.of(str(u))
		expect(ranks <= 5, "%s keeps within the deserters' ranks" % str(p))
	for i in range(1, deserters.size()):
		expect(GangBank.party_cost(deserters[i], "deserters") >= GangBank.party_cost(deserters[i - 1], "deserters"))


func when_a_gang_is_rich_then_it_spends_a_third_at_most_and_buys_better() -> void:
	var cheap := GangBank.cheapest("deserters")
	var poor := GangBank.choose("deserters", cheap * 3.0, Dice.new(1))
	var rich := GangBank.choose("deserters", cheap * 30.0, Dice.new(1))
	expect(GangBank.party_cost(rich, "deserters") > GangBank.party_cost(poor, "deserters"), "richer, better")
	expect(GangBank.party_cost(rich, "deserters") <= cheap * 30.0 / 3.0 + 0.01, "a third of its bank at most")


func when_a_gang_has_two_parties_or_fewer_left_then_it_sends_its_cheapest() -> void:
	var cheap := GangBank.cheapest("rabble")
	expect_eq(GangBank.choose("rabble", cheap * 2.5, Dice.new(1)), GangBank.parties("rabble")[0])
	expect_eq(GangBank.choose("rabble", cheap * 1.5, Dice.new(1)), GangBank.parties("rabble")[0])
	expect(GangBank.choose("rabble", cheap * 0.5, Dice.new(1)).is_empty(), "nothing at all")


func when_a_night_passes_then_a_rich_gang_pays_its_upkeep_but_never_below_a_new_gangs_bank() -> void:
	var start := GangBank.start("crows")
	expect_near(GangBank.after_upkeep(start * 10.0, "crows"), start * 10.0 * (1.0 - GangBank.UPKEEP), 0.01)
	expect_near(GangBank.after_upkeep(start, "crows"), start, 0.01)
	expect_near(GangBank.after_upkeep(start * 0.5, "crows"), start * 0.5, 0.01, "nor does it take a poor gang lower")


func when_a_gang_cannot_pay_for_a_party_overnight_then_it_drifts_apart_and_a_new_band_takes_its_hold() -> void:
	var gangs := Gangs.fresh(Dice.new(4))
	var g: Gang = gangs.list[0]
	g.bank = 0.0
	var lines := gangs.advance_day(Dice.new(4))
	expect_false(gangs.list.has(g))
	var risen := gangs.at_hold(g.hold)
	expect(risen != null and risen != g, "a new band keeps its hold")
	expect_near(risen.bank, GangBank.start(risen.style), 0.01)
	expect(lines.any(func(l: String) -> bool: return l.contains("can no longer pay")), str(lines))


func when_a_gang_is_saved_then_its_bank_comes_back() -> void:
	var g := Gangs.fresh(Dice.new(2)).list[1]
	g.bank = 1234.5
	expect_near(Gang.from_dict(g.to_dict()).bank, 1234.5, 0.01)
	var old := g.to_dict()
	old.erase("bank")
	expect_near(Gang.from_dict(old).bank, GangBank.start(g.style), 0.01, "a save from before the banks")


func when_two_gangs_buy_the_same_man_in_the_same_kit_then_neither_pays_less_for_him() -> void:
	var kitless := "bandit_thrall"
	var prices := {}
	for kind: String in GangStyles.STYLES:
		if GangStyles.kit_for(kind, kitless).is_empty():
			prices[GangBank.man_price(kitless, kind)] = kind
	expect_eq(prices.size(), 1, "one price for a man armed alike, whatever gang buys him: %s" % str(prices))
	for kind: String in GangStyles.STYLES:
		expect_false(GangStyles.style(kind).has("discount"), kind)


func when_a_gang_starts_then_its_bank_is_six_of_its_cheapest_parties() -> void:
	for kind: String in GangStyles.STYLES:
		expect_near(GangBank.start(kind), GangBank.START_PARTIES * GangBank.cheapest(kind), 0.01, kind)
		expect_eq(GangBank.parties_left(GangBank.start(kind), kind), GangBank.START_PARTIES, kind)
