extends TestCase


func _director(factions: Dictionary, seed_value := 3) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "day": 1, "start_id": "south_ford", "minutes": 18.0})
	return RaidDirector.new(raid, factions, Dice.new(seed_value))


func when_a_party_comes_in_by_a_road_then_it_is_never_the_order() -> void:
	var d := _director({FactionDb.THE_ORDER: 1.0})
	for i in 10:
		expect(d.roller.roll_band(true) == null, "roll %d: the Order keeps its church" % i)


func when_a_holder_keeps_the_church_then_neither_side_is_rolled_as_a_roaming_party() -> void:
	var d := _director({FactionDb.THE_ORDER: 1.0, FactionDb.MAMLUKS: 1.0})
	d.church.holder = FactionDb.THE_ORDER
	for i in 10:
		expect(d.roller.roll_band() == null, "roll %d: they come to the church, and only there" % i)


func when_a_faction_has_no_presence_then_it_is_never_rolled() -> void:
	var d := _director({FactionDb.HOST: 1.0, FactionDb.BANDITS: 0.0})
	for i in 20:
		expect_eq(d.roller.roll_band().faction, FactionDb.HOST, "roll %d" % i)


func when_a_party_is_made_then_its_aggression_and_ways_come_from_the_tables() -> void:
	var d := _director({FactionDb.HOST: 1.0})
	for i in 10:
		var b := d.roller.make_band(FactionDb.HOST, "levy_pair")
		expect_eq(b.template, "levy_pair")
		expect_eq(b.units, ["levy", "levy"] as Array[String])
		expect_eq(b.aggression, int(FactionDb.FACTIONS[FactionDb.HOST].aggression))
		expect(StrategyBook.STRATEGIES.has(b.strategy), "%s is a strategy of the playbook" % b.strategy)
		expect_eq(b.tactic, StrategyBook.tactic_of(b.strategy))
		expect_eq(b.objective_kind(), StrategyBook.objective_of(b.strategy))


func when_the_host_does_not_yet_know_you_then_only_its_first_templates_are_sent() -> void:
	var d := _director({FactionDb.HOST: 1.0})
	for i in 30:
		var b := d.roller.make_band(FactionDb.HOST)
		expect_has(["levy", "levy_pair"], b.template, "no squads or knights before it has noticed you")


func when_bandit_templates_are_asked_for_then_each_party_is_its_own_band() -> void:
	var d := _director({FactionDb.BANDITS: 1.0})
	var a := d.roller.make_band(FactionDb.BANDITS, "pickers")
	var b := d.roller.make_band(FactionDb.BANDITS, "pickers")
	expect(a.band_no >= 0 and b.band_no >= 0, "bandits are numbered")
	expect_ne(a.band_no, b.band_no, "two bands that meet will fight")


func when_a_raid_is_populated_then_every_party_stands_on_the_map_and_guards_at_their_posts() -> void:
	for s in 6:
		var d := _director({FactionDb.HOST: 1.0, FactionDb.BANDITS: 1.0}, 10 + s)
		d.populate()
		var half := float(d.raid.map.half_size)
		for b in d.bands:
			expect(absf(b.pos.x) <= half and absf(b.pos.y) <= half, "seed %d: %s stands off the map at %s" % [10 + s, b.display_name(), str(b.pos)])
			if b.objective_kind() == GuardObjective.KIND:
				expect_eq(b.pos, b.post, "seed %d: a guard stands at his post" % [10 + s])


func when_a_raid_has_a_fever_then_every_party_is_ill_and_the_raid_is_told() -> void:
	var d := _director({FactionDb.HOST: 1.0})
	d.raid.event = "fever"
	d.populate()
	expect(d.bands.all(func(b: Warband) -> bool: return b.fever), "everyone you meet is weaker today")
	expect(d.events.any(func(e: Dictionary) -> bool: return str(e.text).begins_with("Camp fever")))
