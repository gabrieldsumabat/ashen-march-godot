extends TestCase


func when_an_item_is_added_to_an_empty_grid_then_it_goes_top_left() -> void:
	var g := ItemGrid.new(4, 4)
	var sword := Item.make("arming_sword")
	expect(g.add(sword))
	expect_eq(g.position_of(sword), Vector2i(0, 0), "where the first item in an empty grid went")


func when_two_items_would_overlap_then_the_second_cannot_be_placed_there() -> void:
	var g := ItemGrid.new(4, 4)
	g.place(Item.make("satchel"), 0, 0, false)
	expect_false(g.fits(Item.make("bread"), 1, 1, false))
	expect(g.fits(Item.make("bread"), 2, 0, false))


func when_an_item_hangs_off_the_edge_then_it_does_not_fit() -> void:
	var g := ItemGrid.new(3, 3)
	expect_false(g.fits(Item.make("spear"), 0, 0, false), "a 1x4 spear in a 3-tall grid")


func when_an_item_only_fits_turned_then_find_spot_turns_it() -> void:
	var g := ItemGrid.new(4, 1)
	var spot := g.find_spot(Item.make("arming_sword"))
	expect_eq(spot.get("rotated"), true, "whether find_spot turned the sword to make it fit")


func when_the_grid_is_full_then_add_fails() -> void:
	var g := ItemGrid.new(1, 1)
	g.add(Item.make("silver_ring"))
	expect_false(g.add(Item.make("goblet")))


func when_a_stackable_item_is_added_then_it_merges_into_an_existing_stack() -> void:
	var g := ItemGrid.new(2, 2)
	g.add(Item.make("bandage", 1))
	g.add(Item.make("bandage", 1))
	expect_eq(g.entries.size(), 1, "stacks after adding two single bandages")
	expect_eq(g.count("bandage"), 2, "bandages after adding two singles")


func when_a_stack_overflows_then_the_rest_starts_a_new_stack() -> void:
	var g := ItemGrid.new(2, 2)
	g.add(Item.make("bandage", 2))
	g.add(Item.make("bandage", 3))
	expect_eq(g.count("bandage"), 5, "bandages after a stack of 2 and a stack of 3")
	expect_eq(g.entries.size(), 2, "stacks after a stack of 2 and a stack of 3 (a stack holds 4)")


# Bought and found stacks stay apart so "found in raid" quests can tell them apart.
func when_found_and_bought_stacks_meet_then_they_do_not_merge() -> void:
	var g := ItemGrid.new(2, 2)
	g.add(Item.make("bandage", 1))
	g.add(Item.found("bandage", 1))
	expect_eq(g.entries.size(), 2, "stacks when a found and a bought bandage meet")
	expect_eq(g.count("bandage", true), 1, "found bandages")


func when_taking_more_than_the_grid_holds_then_nothing_is_taken() -> void:
	var g := ItemGrid.new(3, 3)
	g.add(Item.make("timber", 2))
	expect_false(g.take("timber", 3))
	expect_eq(g.count("timber"), 2, "timber left after taking more than the grid held")


func when_taking_across_stacks_then_the_exact_amount_is_removed() -> void:
	var g := ItemGrid.new(3, 3)
	g.add(Item.make("timber", 4))
	g.add(Item.make("timber", 3))
	expect(g.take("timber", 5))
	expect_eq(g.count("timber"), 2, "timber left after taking 5 of 7")


func when_a_key_ring_is_offered_food_then_it_refuses() -> void:
	var ring := Item.make("keyring")
	expect_false(ring.contents.add(Item.make("bread")))
	expect(ring.contents.add(Item.make("reeve_key")))


func when_a_pack_is_added_into_its_own_grid_then_it_refuses() -> void:
	var sack := Item.make("sack")
	expect_false(sack.contents.add(sack))


func when_an_item_is_moved_onto_free_cells_then_it_moves() -> void:
	var g := ItemGrid.new(4, 4)
	var ring := Item.make("silver_ring")
	g.add(ring)
	expect(g.move(ring, 3, 3, false))
	expect_eq(g.position_of(ring), Vector2i(3, 3), "where the moved ring is")


func when_an_item_is_moved_onto_another_then_it_stays_put() -> void:
	var g := ItemGrid.new(4, 4)
	var ring := Item.make("silver_ring")
	var goblet := Item.make("goblet")
	g.place(ring, 0, 0, false)
	g.place(goblet, 2, 2, false)
	expect_false(g.move(ring, 2, 2, false))
	expect_eq(g.position_of(ring), Vector2i(0, 0), "where the ring is after a move onto another item")


func when_a_grid_is_saved_and_loaded_then_its_items_come_back_in_place() -> void:
	var g := ItemGrid.new(5, 5)
	var sword := Item.make("arming_sword")
	sword.condition = 0.5
	g.place(sword, 2, 1, false)
	g.add(Item.found("bread", 3))
	var copy := ItemGrid.new(5, 5)
	expect_eq(copy.load_from(g.to_dict()), 0, "items lost in loading a good grid")
	expect_eq(copy.position_of(copy.item_at(2, 1)), Vector2i(2, 1), "position of the item loaded at 2,1")
	expect_near(copy.item_at(2, 1).condition, 0.5, 0.001)
	expect_eq(copy.count("bread", true), 3, "found bread after loading")


func when_saved_data_names_an_unknown_item_then_loading_drops_it() -> void:
	var g := ItemGrid.new(3, 3)
	var lost := g.load_from({"entries": [{"item": {"id": "laser_sword"}, "x": 0, "y": 0}]})
	expect_eq(lost, 1, "items lost for an unknown id")
	expect(g.is_empty())


func when_tidied_then_every_item_is_kept() -> void:
	var g := ItemGrid.new(5, 5)
	g.place(Item.make("bread"), 4, 4, false)
	g.place(Item.make("satchel"), 2, 2, false)
	g.place(Item.make("arming_sword"), 0, 0, false)
	g.tidy()
	expect_eq(g.entries.size(), 3, "items after tidying")
	expect_eq(g.item_at(0, 0).id, "satchel", "the biggest goes top-left")


func when_a_pack_is_put_in_another_pack_then_it_will_not_go() -> void:
	var rucksack := Item.make("rucksack")
	expect_false(rucksack.contents.add(Item.make("satchel")), "a pack in a pack")
	expect_false(rucksack.contents.add(Item.make("leather_belt")), "a belt in a pack")
	expect(rucksack.contents.add(Item.make("bandage")), "a bandage goes in")


func when_a_pack_is_put_in_the_secure_pouch_then_it_will_not_go() -> void:
	expect_false(Loadout.new().pouch.add(Item.make("sack")))


func when_a_pack_is_put_in_the_stash_or_a_chest_then_it_goes() -> void:
	expect(ItemGrid.new(10, 10).add(Item.make("rucksack")))


func when_a_save_already_has_a_pack_inside_a_pack_then_it_is_kept() -> void:
	var outer := Item.make("pack_frame")
	outer.contents.holds_gear = true
	expect(outer.contents.add(Item.make("satchel")), "put there before the rule")
	var back := Item.from_dict(outer.to_dict())
	expect_eq(back.contents.items().size(), 1, "nothing lost on loading")
	expect_false(back.contents.add(Item.make("sack")), "but no more go in")


func when_a_saved_grid_has_junk_entries_then_the_good_ones_load() -> void:
	var g := ItemGrid.new(4, 4)
	var lost := g.load_from({"entries": [{"item": {"id": "bread", "n": [2]}, "x": {}, "y": "a"}, 5, {"item": 5}]})
	expect_eq(g.entries.size(), 1, "the bread loaded despite its junk position and count")
	expect_eq(lost, 2, "the two junk entries are counted lost")
	expect_eq(g.load_from({"entries": 5}), 0, "junk entries are no entries")
