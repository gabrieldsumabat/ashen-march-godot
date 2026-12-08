extends TestCase


func when_a_gang_of_any_kind_has_leaders_then_its_boss_and_lieutenant_each_have_a_kit_and_a_way() -> void:
	for style_id: String in GangStyles.STYLES:
		expect(GangLeaders.called(style_id) != "", style_id)
		for rank in [LeaderRank.BOSS, LeaderRank.LIEUTENANT]:
			var way := GangLeaders.way_of(style_id, rank)
			expect(way.has("kit"), "%s %s" % [style_id, rank])
			for slot: String in way.kit:
				for choice: Array in way.kit[slot]:
					expect(str(choice[0]) == "" or not ItemDb.def(str(choice[0])).is_empty(), "%s: %s" % [style_id, choice[0]])


func when_a_knifemens_boss_is_armed_then_he_carries_the_fine_long_knife_and_no_shield() -> void:
	var b := Warband.of(FactionDb.BANDITS, [Gang.BOSS_UNIT, "bandit_levy"])
	b.style = "knifemen"
	b.leader_rank = LeaderRank.BOSS
	for i in 10:
		var kit := UnitKits.roll(Gang.BOSS_UNIT, Dice.new(i), UnitKits.overrides(b, Gang.BOSS_UNIT, 0))
		expect_eq((kit.weapon as Item).id, "rondel_dagger")
		expect_false(kit.has("shield"))


func when_black_tom_holds_the_hall_then_he_is_a_boss_of_his_own() -> void:
	var b := Warband.of(FactionDb.BANDITS, [Gang.BOSS_UNIT])
	b.style = "deserters"
	b.leader_rank = LeaderRank.BOSS
	expect_false(b.leader_way().is_empty(), "a deserters' boss is the Sergeant")
	b.boss_id = "black_tom"
	expect(b.leader_way().is_empty(), "but not Black Tom")


func _led_party(d: RaidDirector, style_id: String) -> Warband:
	var b := Warband.of(FactionDb.BANDITS, [Gang.BOSS_UNIT, "bandit_levy", "bandit_levy"])
	b.style = style_id
	b.leader_rank = LeaderRank.BOSS
	b.title = "Him"
	b.morale = 0.0
	b.aggression = Aggression.SAVAGE
	b.adopt(StrategyBook.HOLD_POST)
	d.add(b)
	return b


func _raid() -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "south_ford"})
	return RaidDirector.new(raid, {FactionDb.BANDITS: 1.0}, Dice.new(21))


func when_the_sergeant_falls_then_his_line_breaks_at_once() -> void:
	var d := _raid()
	var b := _led_party(d, "deserters")
	d.report_death(b.id, 0, true, b.pos)
	expect(b.breaking)


func when_the_king_of_the_ditch_falls_then_his_men_are_no_longer_sure_to_stand() -> void:
	var d := _raid()
	var b := _led_party(d, "rabble")
	d.report_death(b.id, 0, true, b.pos)
	expect_near(b.morale, float(GangStyles.style("rabble").morale), 0.001)


func when_the_carrion_lord_is_hurt_then_he_slips_away_with_his_party() -> void:
	var d := _raid()
	var b := _led_party(d, "crows")
	d.bandits.leader_hurt(b, 0.7)
	expect_false(b.breaking, "a scratch")
	d.bandits.leader_hurt(b, 0.4)
	expect(b.breaking, "half his health gone: he goes")


func when_a_party_of_no_leader_falls_on_hard_times_then_nothing_of_a_leader_happens() -> void:
	var d := _raid()
	var b := Warband.of(FactionDb.BANDITS, ["bandit_levy", "bandit_levy"])
	b.style = "deserters"
	d.add(b)
	d.report_death(b.id, 0, true, b.pos)
	expect_false(b.breaking, "no Sergeant, no broken line")


func when_the_arena_calls_up_a_gangs_boss_then_he_leads_its_cheapest_party() -> void:
	var b := SandboxParties.band("knifemen_boss", Vector2.ZERO, 1, Dice.new(3))
	expect_eq(b.units[0], Gang.BOSS_UNIT)
	expect_eq(b.units.slice(1), GangBank.parties("knifemen")[0])
	expect_eq(b.leader_rank, LeaderRank.BOSS)
	expect_eq(b.title, "the Quick Knife")


func when_bosses_are_dressed_then_each_has_a_colour_of_his_own_unlike_his_gangs_and_the_others() -> void:
	var seen: Array[Color] = []
	for style_id: String in GangStyles.STYLES:
		var own := GangLeaders.colour(style_id)
		expect(own.a > 0.0, style_id)
		expect(not own.is_equal_approx(GangStyles.colour(style_id)), "%s: his own colour is his gang's" % style_id)
		expect_false(own in seen, "%s shares a colour" % style_id)
		seen.append(own)
	expect_eq(GangLeaders.colour("no_such_style").a, 0.0)


func when_a_bosss_plain_cloth_is_worn_then_it_takes_his_colour_and_his_armour_does_not() -> void:
	expect(WornDb.is_cloth("tunic_plain"))
	expect(WornDb.is_cloth("trousers_shoes"))
	expect_false(WornDb.is_cloth("mail_plain"))
	expect_false(WornDb.is_cloth("great_helm"))


func when_a_boss_is_looked_at_then_the_leaf_under_his_wounds_is_stained_his_colour() -> void:
	expect_eq(Palette.leaf(Color(0, 0, 0, 0)), Palette.VELLUM)
	var red := Palette.leaf(GangLeaders.colour("brutes"))
	expect(not red.is_equal_approx(Palette.VELLUM), "stained")
	expect_eq(red.a, Palette.VELLUM.a)


func when_the_butcher_takes_the_field_then_he_has_more_breath_and_gets_it_back_twice_as_fast() -> void:
	var way := GangLeaders.way_of("brutes", LeaderRank.BOSS)
	var r := Raider.new()
	r.max_stamina = 100.0
	Muster.lead(r, way)
	expect_near(r.max_stamina, 150.0, 0.01)
	expect_near(r.stamina, 150.0, 0.01)
	expect_near(r.breath_back_mult, 2.0, 0.001)
	r.free()


func when_a_gang_has_a_boss_then_he_wears_a_piece_that_is_forged_and_that_no_man_of_his_does() -> void:
	for style: String in GangLeaders.LEADERS:
		var own := GangLeaders.wears(style)
		expect_eq(own.size(), 1, style)
		for slot: String in own:
			var piece := str(own[slot])
			expect(WornDb.PIECES.has(piece), piece)
			expect_eq(str(WornDb.PIECES[piece].slot), slot, piece)
			expect(FileAccess.file_exists("res://assets/people/%s.glb" % piece), piece + " is forged")
			expect(not WornDb.MARKS.values().has(piece), piece)
	expect(GangLeaders.wears("no such gang").is_empty())


func when_a_boss_is_drawn_then_the_king_looms_and_the_carrion_lord_is_slight() -> void:
	expect_near(GangLeaders.drawn_size("rabble"), 1.125, 0.001)
	expect_near(GangLeaders.drawn_size("crows"), 0.9, 0.001)
	expect_near(GangLeaders.drawn_size("deserters"), 1.0, 0.001)
