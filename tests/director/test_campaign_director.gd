extends TestCase


func _world() -> CampaignDirector:
	var w := CampaignDirector.new()
	w.setup()
	return w


func _kills(n: int, faction: String) -> RaidResult:
	var r := RaidResult.new()
	r.map_id = "dunmere"
	for i in n:
		r.kills.append({"unit": "levy", "faction": faction, "boss": ""})
	return r


func when_the_campaign_starts_then_each_map_holds_its_usual_factions() -> void:
	var w := _world()
	expect_near(w.strength("dunmere", FactionDb.BANDITS), 0.7, 0.0001)
	expect_near(w.strength("dunmere", FactionDb.THE_ORDER), 0.0, 0.0001)


func when_you_kill_a_faction_on_a_map_then_it_weakens_there() -> void:
	var w := _world()
	w.on_raid(_kills(5, FactionDb.BANDITS), 0)
	expect(w.strength("dunmere", FactionDb.BANDITS) < 0.7)
	expect_near(w.strength("dunmere", FactionDb.HOST), 0.55, 0.0001, "the other factions there are untouched")


func when_days_pass_then_a_thinned_faction_recovers() -> void:
	var w := _world()
	w.on_raid(_kills(10, FactionDb.BANDITS), 0)
	var low := w.strength("dunmere", FactionDb.BANDITS)
	for d in range(2, 8):
		w.advance_day(d)
	expect(w.strength("dunmere", FactionDb.BANDITS) > low)


func when_a_map_is_searched_then_less_is_left_and_it_refills_overnight() -> void:
	var w := _world()
	w.on_raid(_kills(0, FactionDb.HOST), 20)
	var low := w.abundance_of("dunmere")
	expect(low < 1.0)
	w.advance_day(2)
	expect(w.abundance_of("dunmere") > low)


# The bandits' incentive: they go where there is most left to take.
func when_one_map_is_picked_clean_then_bandits_drift_to_the_richer_map() -> void:
	var w := _world()
	w.abundance.dunmere = 0.3
	var abbey_before := w.strength("abbey", FactionDb.BANDITS)
	w.advance_day(2)
	expect(w.strength("abbey", FactionDb.BANDITS) > abbey_before - CampaignDirector.RECOVERY)


func when_the_order_arrives_then_it_holds_part_of_dunmere() -> void:
	FactionDb.church_war = true
	var w := _world()
	for d in range(2, int(MapDb.get_map("dunmere").church_sides_from) + 1):
		w.advance_day(d)
	expect(w.strength("dunmere", FactionDb.THE_ORDER) >= 0.3)


func when_the_host_knows_you_then_it_presses_harder() -> void:
	var w := _world()
	var quiet := float(w.presence_for_raid("dunmere", 20).host)
	w.notice.level = 60.0
	expect(float(w.presence_for_raid("dunmere", 20).host) > quiet)
	expect_eq(CampaignDirector.threat(1), 1)
	expect_eq(CampaignDirector.threat(100), 5)


func when_saved_and_loaded_then_influence_comes_back_clamped() -> void:
	var w := CampaignDirector.new()
	w.load_from({"influence": {"dunmere": {FactionDb.HOST: 9.0}}, "abundance": {"dunmere": -1.0}})
	expect_near(w.strength("dunmere", FactionDb.HOST), 1.0, 0.0001)
	expect_near(w.abundance_of("dunmere"), CampaignDirector.MIN_ABUNDANCE, 0.0001)


func when_a_director_save_has_a_junk_block_then_the_other_blocks_still_load() -> void:
	for key in ["influence", "abundance", "gangs", "church", "notice", "host_blood"]:
		var w := CampaignDirector.new()
		w.load_from({"abundance": {"dunmere": 0.5}, "notice": {"level": 30.0}, key: 5})
		if key != "abundance":
			expect_near(w.abundance_of("dunmere"), 0.5, 0.001, "abundance with %s junk" % key)
		if key != "notice":
			expect_near(w.notice.level, 30.0, 0.001, "notice with %s junk" % key)
	var v := CampaignDirector.new()
	v.load_from({"influence": {"dunmere": 5}, "abundance": {"dunmere": [1]}})
	expect_near(v.abundance_of("dunmere"), 1.0, 0.001, "junk abundance reads as untouched")
