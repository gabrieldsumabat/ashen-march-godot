extends TestCase

const RULES := ["cellar", "boss_road", "road", "toll", "key", "dusk", "no_heavy"]


func when_the_maps_are_listed_then_dunmere_is_the_only_one() -> void:
	expect_eq(MapDb.ORDER, ["dunmere"])
	expect_eq(MapDb.MAPS.keys(), ["dunmere"])
	expect_eq(MapDb.built(), ["dunmere"] as Array[String])
	expect_eq(int(MapDb.MAPS.dunmere.minutes), 30, "a raid is half an hour")


func when_dunmere_is_checked_then_the_alehouse_cellar_is_its_only_start_and_only_way_out() -> void:
	var m := MapDb.get_map("dunmere")
	expect_eq(m.starts.size(), 1)
	expect_eq(str(m.starts[0].id), "cellar")
	expect_eq(m.exits.size(), 1)
	expect_eq(str(m.exits[0].id), "cellar")
	expect_eq(str(m.exits[0].rule), "cellar")
	expect_eq(MapDb.exit_def("dunmere", "cellar").name, "The Alehouse Cellar")


func when_dunmere_is_checked_then_its_roads_in_are_never_the_cellar() -> void:
	var ids: Array = MapDb.get_map("dunmere").roads_in.map(func(r: Dictionary) -> String: return r.id)
	expect_eq(ids, ["heath_road", "west_road", "north_road", "south_road"])
	for r: Dictionary in MapDb.get_map("dunmere").roads_in:
		expect(r.pos is Vector2, str(r.id) + " is placed")


func when_a_hold_is_looked_up_then_it_has_its_place_gate_and_income() -> void:
	var m := MapDb.get_map("dunmere")
	var incomes := {"rock_woods": 400, "forest_camp": 300, "outpost": 500, "refugee_camp": 200}
	for id: String in incomes:
		var h := MapDb.hold_in(m, id)
		expect_eq(int(h.income), incomes[id], id)
		expect(h.pos is Vector2 and h.gate is Vector2, id + " placed")
		expect(float(h.radius) > 0.0, id + " radius")
		expect_false(MapDb.zone_in(m, id).is_empty(), id + " is a zone")
	expect(MapDb.hold_in(m, "nowhere").is_empty())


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
	expect_eq(MapDb.zone_at("dunmere", Vector2(-100, -100)), "rock_woods")
	expect_eq(MapDb.zone_at("dunmere", Vector2(1000, 1000)), "", "beyond the map")


func when_a_zone_is_looked_up_then_its_entry_and_name_come_back() -> void:
	expect_eq(MapDb.zone("dunmere", "smithy").id, "smithy")
	expect(MapDb.zone("dunmere", "nowhere").is_empty())
	expect_eq(MapDb.zone_name("dunmere", "nowhere"), "nowhere", "an unknown zone keeps its id")
	expect_eq(MapDb.church_zone("dunmere").id, "abbey_church", "the abbey church is fought over, not the village's")
	expect_eq(MapDb.church_zone_in(MapDb.get_map("dunmere")).id, "abbey_church")
	expect(MapDb.church_zone_in({"zones": []}).is_empty(), "a map without a church has none")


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
	expect(news.any(func(l: String) -> bool: return l.contains("come to St Osyth's Abbey")), str(news))
	w.advance_day(day + 1, Dice.new(day + 1), [FactionDb.MAMLUKS])
	expect_eq(w.strength("dunmere", FactionDb.MAMLUKS), 0.0, "a side that has left the March is not there")
	expect(w.strength("dunmere", FactionDb.THE_ORDER) > 0.0)
