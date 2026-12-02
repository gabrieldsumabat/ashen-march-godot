extends TestCase


func _camp() -> Campaign:
	var c := Campaign.new_game(1)
	c.stash = ItemGrid.new(Campaign.STASH_W, Campaign.STASH_H)
	return c


func _give(c: Campaign, pairs: Array) -> void:
	for p in pairs:
		var left := int(p[1])
		while left > 0:
			var n := mini(left, ItemDb.stack_size(p[0]))
			c.stash.add(Item.make(p[0], n))
			left -= n


func when_the_materials_are_missing_then_a_work_cannot_be_built() -> void:
	var c := _camp()
	expect(c.works.why_not_build("door", c).begins_with("Still needs"))
	expect_false(c.works.build("door", c))


func when_everything_is_handed_over_then_the_work_is_built_and_its_materials_are_spent() -> void:
	var c := _camp()
	_give(c, [["timber", 6], ["nails", 4]])
	expect(c.works.give("door", c).built)
	expect_eq(c.works.level("door"), 1)
	expect_eq(c.stash.count("timber"), 0)


func when_a_level_needs_a_tool_then_the_tool_is_needed_but_not_spent() -> void:
	var c := _camp()
	c.works.levels["shelves"] = 1
	_give(c, [["timber", 8], ["nails", 6]])
	expect_false(c.works.give("shelves", c).built, "everything handed over, but no saw")
	expect_eq(c.works.why_not_build("shelves", c), "Needs a Frame Saw at hand")
	_give(c, [["saw", 1]])
	expect(c.works.build("shelves", c))
	expect_eq(c.stash.count("saw"), 1)


func when_every_level_is_built_then_nothing_more_can_be() -> void:
	var c := _camp()
	c.works.levels["door"] = 2
	expect_eq(c.works.why_not_build("door", c), "Fully built")


func when_the_kitchen_is_built_then_food_goes_further_in_the_larder() -> void:
	var c := _camp()
	c.works.levels["kitchen"] = 1
	var pork := Item.make("salt_pork")
	c.stash.add(pork)
	var before := c.larder
	expect_near(c.store_food(pork, c.stash), 2.5, 0.001)
	expect_near(c.larder, before + 2.5, 0.001)


func when_the_door_is_barred_twice_then_night_raids_stop() -> void:
	var w := CampWorks.new()
	expect_near(w.night_raid_mult(), 1.0, 0.0001)
	w.levels["door"] = 2
	expect_near(w.night_raid_mult(), 0.0, 0.0001)


func when_shelves_are_built_then_the_stash_grows_and_stays_grown_after_loading() -> void:
	var c := _camp()
	_give(c, [["timber", 4], ["nails", 4]])
	c.works.give("shelves", c)
	expect_eq(c.stash.height, Campaign.STASH_H + CampWorks.ROWS_PER_SHELF)
	c.stash.place(Item.make("goblet"), 0, Campaign.STASH_H + 2, false)
	var copy := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	expect_eq(copy.stash.height, Campaign.STASH_H + CampWorks.ROWS_PER_SHELF)
	expect_eq(copy.stash.count("goblet"), 1, "an item on the new rows survives loading")


func when_the_herb_bed_is_planted_then_it_gives_a_bandage_every_second_morning() -> void:
	var w := CampWorks.new()
	w.levels["garden"] = 1
	expect_eq(w.morning_yield(2).size(), 1)
	expect_eq(w.morning_yield(3).size(), 0)
	w.levels["garden"] = 2
	expect_eq(w.morning_yield(6).size(), 2, "day 6: a bandage and a salve")


func when_the_bench_is_not_built_then_nothing_can_be_made_on_it() -> void:
	var c := _camp()
	_give(c, [["cloth", 2]])
	var bandage: Dictionary = CampWorks.RECIPES[0]
	expect(c.works.why_not_craft(bandage, c).contains("Osric's Bench"))


func when_a_recipe_is_made_then_materials_go_and_the_item_arrives() -> void:
	var c := _camp()
	c.works.levels["bench"] = 1
	_give(c, [["cloth", 2]])
	expect(c.works.craft(CampWorks.RECIPES[0], c))
	expect_eq(c.stash.count("cloth"), 0)
	expect_eq(c.stash.count("bandage"), 1)


func when_every_work_and_recipe_is_checked_then_it_names_real_items() -> void:
	for id in CampWorks.MODULES:
		for lv in CampWorks.MODULES[id].levels:
			for item_id in lv.need:
				expect(ItemDb.has(item_id), "%s needs %s" % [id, item_id])
			for t in lv.get("tool", []):
				expect(ItemDb.has(t), "%s tool %s" % [id, t])
	for r in CampWorks.RECIPES:
		expect(ItemDb.has(r.out), r.id)
		expect(CampWorks.MODULES.has(r.module), r.id)


func when_a_saved_level_is_too_high_then_it_is_clamped() -> void:
	var w := CampWorks.new()
	w.load_from({"door": 99, "bogus": 3})
	expect_eq(w.level("door"), 2)
	expect_false(w.levels.has("bogus"))


func when_only_some_of_the_materials_are_found_then_they_can_be_handed_over_now_and_kept() -> void:
	var c := _camp()
	_give(c, [["timber", 4]])
	var res := c.works.give("door", c)
	expect_eq(int(res.given), 4)
	expect_false(res.built)
	expect_eq(c.stash.count("timber"), 0, "handed over")
	expect_eq(c.works.still_needs("door"), {"timber": 2, "nails": 4})
	var copy := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	expect_eq(copy.works.handed("door", "timber"), 4, "kept through saving")
	_give(copy, [["timber", 3], ["nails", 4]])
	expect(copy.works.give("door", copy).built, "the rest completes it")
	expect_eq(copy.stash.count("timber"), 1, "only what was still needed is taken")


func when_an_old_save_lists_only_levels_then_they_load() -> void:
	var w := CampWorks.new()
	w.load_from({"door": 1, "shelves": 2})
	expect_eq(w.level("door"), 1)
	expect_eq(w.level("shelves"), 2)


func when_a_works_save_has_a_junk_value_then_the_rest_still_loads() -> void:
	var w := CampWorks.new()
	var id: String = CampWorks.MODULES.keys()[0]
	w.load_from({"levels": {id: 1}, "given": 5})
	expect_eq(w.levels[id], 1, "level after junk given")
	w.load_from({"levels": 5, "given": {id: {"flint": 2}}})
	expect_eq(w.levels[id], 0, "junk levels read as none")
	expect_eq(int(w.given.get(id, {}).get("flint", 0)), 2, "given after junk levels")
	w.load_from({"levels": {id: 1}, "given": {id: 5}})
	expect_eq(w.levels[id], 1, "level after a junk given list")
