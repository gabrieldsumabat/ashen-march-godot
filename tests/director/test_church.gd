extends TestCase

const NOBODY: Array[Vector2] = [Vector2(69, 69)]


func _name(map_id: String) -> String:
	return map_id


func when_the_campaign_begins_then_nobody_fights_over_the_abbey_church_yet() -> void:
	FactionDb.church_war = true
	var w := CampaignDirector.new()
	w.setup(Dice.new(1))
	expect_eq(w.church_holder("dunmere"), "", "the church sides come on their day")
	expect_eq(MapDb.church_zone("dunmere").id, "abbey_church", "and what they fight over is the abbey church")


func when_the_order_reaches_dunmere_then_the_sultans_men_come_with_it() -> void:
	FactionDb.church_war = true
	var w := CampaignDirector.new()
	w.setup(Dice.new(1))
	for day in range(2, int(MapDb.get_map("dunmere").church_sides_from) + 1):
		w.advance_day(day, Dice.new(day))
	expect(w.strength("dunmere", FactionDb.MAMLUKS) > 0.0)
	expect_ne(w.church_holder("dunmere"), "")


func when_a_clash_in_a_raid_is_won_then_the_power_moves_to_the_winner() -> void:
	var c := ChurchWar.new()
	c.contest("dunmere")
	var before := float(c.power.dunmere)
	c.apply("dunmere", [{"kind": "clash", "winner": FactionDb.MAMLUKS}])
	expect(float(c.power.dunmere) < before - 0.2)
	c.apply("dunmere", [{"kind": "death", "faction": FactionDb.MAMLUKS}, {"kind": "death", "faction": FactionDb.MAMLUKS}])
	expect(float(c.power.dunmere) > before - 0.25, "their dead count against them")


func when_the_power_turns_then_the_other_side_holds_the_church() -> void:
	var c := ChurchWar.new()
	c.contest("dunmere")
	expect_eq(c.holder("dunmere"), FactionDb.THE_ORDER)
	c.apply("dunmere", [{"kind": "clash", "winner": FactionDb.MAMLUKS}])
	expect_eq(c.holder("dunmere"), FactionDb.MAMLUKS)


## As you asked: it swings, but both sides stand on equal footing over a campaign.
func when_many_campaigns_run_then_each_side_holds_the_church_about_half_the_days() -> void:
	var held := {FactionDb.THE_ORDER: 0, FactionDb.MAMLUKS: 0}
	var turned := 0
	var seeds := 30
	for s in seeds:
		var c := ChurchWar.new()
		c.contest("dunmere")
		var first := c.holder("dunmere")
		var changed := false
		for day in 20:
			c.advance_day(Dice.new(hash([s, day])), _name)
			held[c.holder("dunmere")] += 1
			changed = changed or c.holder("dunmere") != first
		if changed:
			turned += 1
	var share := float(held.order) / float(held.order + held.mamluks)
	expect(share > 0.35 and share < 0.65, "the Order held it %d%% of the days" % roundi(share * 100.0))
	expect(turned >= int(seeds * 0.8), "it changed hands in %d of %d campaigns" % [turned, seeds])


func when_the_casket_goes_to_the_sultans_men_then_they_leave_the_march() -> void:
	var w := CampaignDirector.new()
	w.setup(Dice.new(1))
	FactionDb.church_war = true
	w.church.casket_with = FactionDb.MAMLUKS
	for day in range(2, int(MapDb.get_map("dunmere").church_sides_from) + 6):
		w.advance_day(day, Dice.new(day))
	expect_eq(w.strength("dunmere", FactionDb.MAMLUKS), 0.0)
	expect_eq(w.church_holder("dunmere"), "", "nobody left to fight over it")


func when_the_casket_goes_back_to_the_order_then_the_sultans_men_win_more_often() -> void:
	var wins := {"": 0, FactionDb.THE_ORDER: 0}
	for with in ["", FactionDb.THE_ORDER]:
		for s in 200:
			var c := ChurchWar.new()
			c.contest("dunmere")
			c.power.dunmere = 0.0
			c.casket_with = with
			c.advance_day(Dice.new(s), _name)
			if c.holder("dunmere") == FactionDb.MAMLUKS:
				wins[with] += 1
	expect(wins.order > wins[""], "%d against %d" % [wins.order, wins[""]])


func when_the_war_is_saved_then_it_loads_the_same() -> void:
	var c := ChurchWar.new()
	c.contest("dunmere")
	c.apply("dunmere", [{"kind": "clash", "winner": FactionDb.MAMLUKS}])
	c.casket_with = FactionDb.THE_ORDER
	var back := ChurchWar.new()
	back.load_from(JSON.parse_string(JSON.stringify(c.to_dict())))
	expect_eq(back.holder("dunmere"), FactionDb.MAMLUKS)
	expect_eq(back.casket_with, FactionDb.THE_ORDER)


# ------------------------------------------------------------------ in the raid

func _raid(holder := FactionDb.THE_ORDER) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "cellar"})
	var d := RaidDirector.new(raid, {FactionDb.BANDITS: 0.0, FactionDb.THE_ORDER: 0.3, FactionDb.MAMLUKS: 0.3}, Dice.new(21))
	d.church.holder = holder
	d.populate()
	return d


func _run(d: RaidDirector, seconds: int) -> void:
	for i in seconds:
		d.tick(1.0, NOBODY)
		d.raid.advance(1.0)


func when_the_order_holds_the_church_then_its_men_guard_it_and_no_sultans_men_are_about_yet() -> void:
	var d := _raid()
	var holders := d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.THE_ORDER)
	expect(not holders.is_empty())
	for b: Warband in holders:
		expect_eq(b.objective_kind(), GuardObjective.KIND)
		expect(b.pos.distance_to(d.church.pos()) < 10.0, "party %d stands %.1f m from the church" % [b.id, b.pos.distance_to(d.church.pos())])
	expect(d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.MAMLUKS).is_empty())


func when_the_sultans_men_hold_it_then_the_order_comes_against_them() -> void:
	var d := _raid(FactionDb.MAMLUKS)
	d.church.assault_at = 1.0
	_run(d, 3)
	var orders := d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.THE_ORDER)
	expect_eq(orders.size(), 1)
	expect_eq((orders[0] as Warband).objective_kind(), AssaultObjective.KIND)


func when_the_assault_reaches_the_holders_far_from_you_then_it_goes_at_them_and_nothing_is_settled_on_paper() -> void:
	var d := _raid()
	d.church.assault_at = 1.0
	_run(d, 400)
	expect_false(d.church.decided, "only a fight on the map settles it")
	expect(d.chronicle.filter(func(e: Dictionary) -> bool: return e.kind in ["clash", "death"]).is_empty())
	var holders := d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.THE_ORDER)
	for b: Warband in d.bands:
		if b.faction == FactionDb.MAMLUKS and b.objective_kind() == AssaultObjective.KIND:
			expect(holders.any(func(h: Warband) -> bool: return b.dest.distance_to(h.pos) <= AssaultObjective.CLOSE * 0.5), "it makes for the holders")


func when_parties_are_rolled_then_the_church_sides_only_come_to_the_church() -> void:
	var d := _raid()
	for i in 40:
		var b := d.roller.roll_band(true)
		if b:
			expect_lacks(FactionDb.CHURCH_SIDES, b.faction)


# ------------------------------------------------------------------ how they fight

func when_the_order_fights_then_its_first_man_captains_a_line() -> void:
	var b := Warband.new()
	b.faction = FactionDb.THE_ORDER
	b.units = ["halberdier", "raider", "marauder"]
	b.alive = [true, true, true]
	b.tactic = StrategyBook.LINE
	expect_eq(b.roles(), ["captain", "line", "line"] as Array[String])


func when_the_sultans_men_fight_then_the_heavy_break_and_the_light_harry() -> void:
	var roles := StrategyBook.roles_for(StrategyBook.HARRY, ["marauder", "raider", "thrall", "thrall"], [true, true, true, true])
	expect_eq(roles[0], "break")
	expect(roles.count("harry") >= 2, str(roles))


func when_the_order_picks_a_way_to_fight_then_it_is_always_a_line() -> void:
	for s in 20:
		var strategy := StrategyBook.choose(FactionDb.THE_ORDER, ["halberdier", "marauder"], Dice.new(s))
		expect_eq(StrategyBook.tactic_of(strategy), StrategyBook.LINE)


func when_any_kit_of_the_sultans_men_is_rolled_then_it_fits_his_hands() -> void:
	for unit in UnitKits.FACTION_KITS.mamluks:
		var kit := UnitKits.roll(unit, Dice.new(3), UnitKits.faction_kit(FactionDb.MAMLUKS, unit))
		expect(kit.has("weapon"), unit)
		expect_eq(bool((kit.weapon as Item).def().get("two_hand", false)), str(RaiderRoster.TYPES[unit].weapon) in RaiderRoster.TWO_HANDED, unit)


func when_a_church_save_names_an_unknown_map_or_a_wrong_side_then_they_are_dropped() -> void:
	var c := ChurchWar.new()
	c.load_from({"power": {"dunmere": 0.5, "atlantis": 0.9}, "casket_with": "pirates"})
	expect_eq(c.power.keys(), ["dunmere"], "only maps the game knows are kept")
	expect_eq(c.casket_with, "", "a casket with nobody the game knows is nowhere")
	c.load_from({"power": 5, "casket_with": FactionDb.MAMLUKS})
	expect_eq(c.casket_with, FactionDb.MAMLUKS, "the casket after a junk power")
