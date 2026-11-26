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
	expect_eq(MapDb.zone_at("dunmere", Vector2(-45, 36)), "smithy")
	expect_eq(MapDb.zone_at("dunmere", Vector2(-100, -100)), "", "the deep wood")
