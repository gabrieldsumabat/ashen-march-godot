extends TestCase

const RULES := ["boss_road", "road", "toll", "key", "dusk", "no_heavy"]


func when_any_map_is_checked_then_it_has_a_boss_road_and_at_least_two_roads() -> void:
	for id in MapDb.MAPS:
		var rules: Array = MapDb.get_map(id).exits.map(func(e: Dictionary) -> String: return e.rule)
		expect_eq(rules.count("boss_road"), 1, id + " boss road")
		expect(rules.count("road") >= 2, id + " roads")


func when_any_exit_is_checked_then_its_rule_is_known_and_complete() -> void:
	for id in MapDb.MAPS:
		for e in MapDb.get_map(id).exits:
			expect_has(RULES, e.rule, "%s/%s" % [id, e.id])
			if e.rule == "toll":
				expect(int(e.get("cost", 0)) > 0, e.id + " cost")
			if e.rule == "key":
				expect_eq(ItemDb.category(str(e.get("key", ""))), "key", e.id + " key")


func when_any_container_is_checked_then_its_kind_has_a_size_and_loot_table() -> void:
	for id in MapDb.MAPS:
		for c in MapDb.get_map(id).containers:
			expect(RaidContainer.SIZES.has(c.kind), "%s size for %s" % [id, c.kind])
			expect(LootTables.has(c.get("table", c.kind)), "%s table for %s" % [id, c.kind])
			for extra in c.get("extra", []):
				expect(ItemDb.has(extra), "%s extra %s" % [c.id, extra])


func when_any_position_is_checked_then_it_lies_inside_the_map() -> void:
	for id in MapDb.MAPS:
		var m := MapDb.get_map(id)
		var half: float = m.half_size
		for list_name in ["starts", "exits", "containers", "zones", "captives"]:
			for e in m.get(list_name, []):
				var p: Vector2 = e.pos
				expect(absf(p.x) <= half and absf(p.y) <= half, "%s %s %s" % [id, list_name, str(p)])


func when_container_ids_are_listed_then_none_repeats() -> void:
	for id in MapDb.MAPS:
		var seen := {}
		for c in MapDb.get_map(id).containers:
			expect_false(seen.has(c.id), "%s repeats %s" % [id, c.id])
			seen[c.id] = true


func when_a_point_is_inside_a_zone_then_zone_at_names_it() -> void:
	expect_eq(MapDb.zone_at("dunmere", Vector2(17, 9)), "smithy")
	expect_eq(MapDb.zone_at("dunmere", Vector2(-100, -100)), "", "the deep wood")


func when_a_zone_is_looked_up_then_its_entry_and_name_come_back() -> void:
	expect_eq(MapDb.zone("dunmere", "smithy").id, "smithy")
	expect(MapDb.zone("dunmere", "nowhere").is_empty())
	expect_eq(MapDb.zone_name("dunmere", "nowhere"), "nowhere", "an unknown zone keeps its id")
	expect_eq(MapDb.zone_name("abbey", "church"), "The Abbey Church")
	expect_false(MapDb.church_zone("dunmere").is_empty())
	expect(MapDb.church_zone("hold").is_empty(), "the castle has no church")


func when_a_named_captive_is_looked_up_then_their_name_comes_back() -> void:
	expect_eq(MapDb.captive_name("osric"), "Osric the smith")
	expect_eq(MapDb.captive_name(""), "", "the nameless have no entry")


func when_a_map_names_the_day_the_church_sides_come_then_they_come_to_it() -> void:
	FactionDb.church_war = true
	var w := CampaignDirector.new()
	w.setup(Dice.new(1))
	var day := int(MapDb.get_map("dunmere").church_sides_from)
	for d in range(2, day):
		w.advance_day(d, Dice.new(d))
	expect_eq(w.strength("dunmere", FactionDb.THE_ORDER), 0.0, "not before its day")
	var news := w.advance_day(day, Dice.new(day))
	expect(w.strength("dunmere", FactionDb.THE_ORDER) > 0.0 and w.strength("dunmere", FactionDb.MAMLUKS) > 0.0)
	expect(news.any(func(l: String) -> bool: return l.contains("come to Dunmere")), str(news))


func when_the_cart_has_no_frame_then_the_abbey_is_shut_and_says_why() -> void:
	expect(MapDb.shut_because("abbey", 0).begins_with("Opens with the cart's frame"), MapDb.shut_because("abbey", 0))
	expect_eq(MapDb.shut_because("dunmere", 0), "")


func when_a_map_has_no_ground_yet_then_it_is_not_offered_whatever_the_cart() -> void:
	expect_false("abbey" in MapDb.open_maps(3))
	expect_eq(MapDb.shut_because("abbey", 3), "Not built yet")
	expect_eq(MapDb.open_maps(0), ["dunmere"] as Array[String])


func when_the_cart_gets_its_wheels_then_the_hold_is_what_it_opens() -> void:
	expect_eq(MapDb.opened_by_cart(0), ["abbey"] as Array[String])
	expect_eq(MapDb.opened_by_cart(1), ["hold"] as Array[String])
