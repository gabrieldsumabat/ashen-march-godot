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
		expect(it.found_in_raid)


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
