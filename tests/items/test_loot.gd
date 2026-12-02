extends TestCase


func when_rolled_twice_with_the_same_seed_then_the_loot_matches() -> void:
	var a := LootRoller.roll("chest", 1, Dice.new(42))
	var b := LootRoller.roll("chest", 1, Dice.new(42))
	expect_eq(_ids(a), _ids(b))


func when_rolled_with_different_seeds_then_the_loot_usually_differs() -> void:
	var differ := 0
	for s in 20:
		if _ids(LootRoller.roll("chest", 1, Dice.new(s))) != _ids(LootRoller.roll("chest", 1, Dice.new(s + 100))):
			differ += 1
	expect(differ > 10, "rolls should vary with the seed (%d/20 differed)" % differ)


func when_loot_is_rolled_then_every_item_is_found_in_raid() -> void:
	for it in LootRoller.roll("crate", 1, Dice.new(3)):
		expect(it.found_in_raid, it.id)


func when_a_tier_one_map_rolls_then_tier_three_items_never_appear() -> void:
	for s in 200:
		for it in LootRoller.roll("armoury", 1, Dice.new(s)):
			expect_ne(it.id, "greatsword", "greatsword is tier 3 only")


func when_abundance_is_zero_then_nothing_is_drawn() -> void:
	expect(LootRoller.roll("coffer", 1, Dice.new(9), 0.0).is_empty())


func when_a_table_is_unknown_then_nothing_is_drawn() -> void:
	expect(LootRoller.roll("dragon_hoard", 1, Dice.new(9)).is_empty())


func when_every_table_entry_is_checked_then_each_names_a_real_item() -> void:
	for table_id in LootTables.TABLES:
		for e in LootTables.TABLES[table_id].items:
			if str(e[0]) != "":
				expect(ItemDb.has(str(e[0])), "%s lists unknown item %s" % [table_id, e[0]])


func when_a_grid_is_too_small_then_fill_returns_the_spill() -> void:
	var g := ItemGrid.new(1, 1)
	var spill := LootRoller.fill(g, [Item.make("goblet"), Item.make("silver_ring")])
	expect_eq(spill.size(), 1)


func _ids(items: Array[Item]) -> Array:
	return items.map(func(it: Item) -> String: return "%s×%d" % [it.id, it.count])


func when_a_store_stands_in_the_smithy_then_it_may_hold_iron_but_never_bread() -> void:
	var rows := LootTables.rows_in("crate", "smithy").map(func(r: Array) -> String: return str(r[0]))
	expect_has(rows, "iron_ingot")
	expect_lacks(rows, "bread")


func when_a_store_stands_in_a_house_then_it_holds_food_and_firewood_but_never_iron() -> void:
	var rows := LootTables.rows_in("crate", "house").map(func(r: Array) -> String: return str(r[0]))
	expect_has(rows, "bread")
	expect_has(rows, "timber")
	expect_lacks(rows, "iron_ingot")


func when_a_container_is_no_store_then_it_holds_what_it_is_wherever_it_stands() -> void:
	expect_has(LootTables.rows_in("woodpile", "wild").map(func(r: Array) -> String: return str(r[0])), "timber")
	expect_eq(LootTables.rows_in("rack", "camp"), LootTables.TABLES.rack.items, "an arms rack holds arms")


func when_you_ask_where_things_lie_then_iron_is_at_the_smithy_and_silver_plate_in_the_church() -> void:
	expect_eq(LootTables.found_at("iron_ingot"), "in the smithy")
	expect(LootTables.found_at("goblet").begins_with("in the church"))
	expect(LootTables.found_at("timber").contains("the houses"))
	expect_eq(LootTables.found_at("silk"), "", "kept nowhere in particular")


func when_dunmere_is_rolled_then_the_smithy_always_has_iron_and_the_church_silver() -> void:
	for s in 8:
		var raid := RaidSetup.create({"map_id": "dunmere", "seed": 300 + s})
		var iron := 0
		var goblets := 0
		var stray_iron := 0
		for c: RaidContainer in raid.containers.values():
			var n := c.grid.count("iron_ingot")
			if c.place == "smithy":
				iron += n
			elif c.kind in LootTables.STORES:
				stray_iron += n
			if c.place == "church":
				goblets += c.grid.count("goblet")
		expect(iron >= 1, "iron at the smithy, seed %d" % s)
		expect(goblets >= 1, "silver in the church, seed %d" % s)
		expect_eq(stray_iron, 0, "no iron in a store elsewhere, seed %d" % s)
