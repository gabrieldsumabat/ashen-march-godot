extends TestCase


func _camp() -> Campaign:
	var c := Campaign.new_game(1)
	c.stash = ItemGrid.new(Campaign.STASH_W, Campaign.STASH_H)
	c.loadout = Loadout.new()
	c.quests.done["m_free_osric"] = true
	c.works.levels["bench"] = 1
	return c


func _worn(id: String, condition: float) -> Item:
	var it := Item.make(id)
	it.condition = condition
	return it


func _give(c: Campaign, pairs: Array) -> void:
	for p in pairs:
		var left := int(p[1])
		while left > 0:
			var n := mini(left, ItemDb.stack_size(p[0]))
			c.stash.add(Item.make(p[0], n))
			left -= n


func when_any_armour_wears_then_osric_knows_what_mends_it() -> void:
	for id in ItemDb.ITEMS:
		if Mending.is_armour(Item.make(id)):
			expect(Mending.STUFF.has(id), "%s has its mending materials" % id)


func when_a_piece_is_half_worn_then_it_takes_half_its_materials() -> void:
	var cost := Mending.cost(_worn("mail_hauberk", 0.5))
	expect_eq(int(cost.iron_ingot), 1, "iron ingots to mend a half-worn hauberk")
	expect_eq(int(cost.nails), 2, "nails to mend a half-worn hauberk")


func when_a_piece_is_barely_worn_then_it_still_takes_one_of_each() -> void:
	var cost := Mending.cost(_worn("plate_harness", 0.95))
	expect_eq(cost, {"iron_ingot": 1, "charcoal": 1, "leather": 1}, "the cost of mending barely worn plate")


func when_osric_mends_a_piece_then_it_is_whole_and_its_materials_are_spent() -> void:
	var c := _camp()
	var coif := _worn("coif", 0.4)
	c.stash.add(coif)
	_give(c, [["cloth", 3]])
	expect(Mending.mend(coif, c))
	expect_near(coif.condition, 1.0, 0.001)
	expect_eq(c.stash.count("cloth"), 1, "cloth left in the stash after the mending")


func when_the_materials_are_short_then_the_piece_stays_worn() -> void:
	var c := _camp()
	var helm := _worn("bascinet", 0.2)
	c.stash.add(helm)
	_give(c, [["iron_ingot", 2], ["charcoal", 1]])
	expect_eq(Mending.why_not(helm, c), "Needs 2 Charcoal", "why a helm cannot be mended with 1 of the 2 charcoal it needs")
	expect_false(Mending.mend(helm, c))
	expect_near(helm.condition, 0.2, 0.001)
	expect_eq(c.stash.count("iron_ingot"), 2, "iron ingots left after the failed mending")


func when_the_bench_is_not_built_then_osric_cannot_mend() -> void:
	var c := _camp()
	c.works.levels["bench"] = 0
	var coif := _worn("coif", 0.4)
	_give(c, [["cloth", 3]])
	expect(Mending.why_not(coif, c).begins_with("Needs Osric's Bench"))
	expect_false(Mending.mend(coif, c))


func when_osric_is_not_home_then_nothing_is_mended() -> void:
	var c := _camp()
	c.quests.done.erase("m_free_osric")
	expect_eq(Mending.why_not(_worn("coif", 0.4), c), "Osric is not home", "why nothing is mended while Osric is away")


func when_armour_is_worn_on_you_or_in_the_stash_then_it_is_listed_the_most_worn_first() -> void:
	var c := _camp()
	var jacket := _worn("gambeson", 0.6)
	c.loadout.equip(jacket, "body")
	var coif := _worn("coif", 0.3)
	c.stash.add(coif)
	c.stash.add(_worn("arming_sword", 0.2))
	c.stash.add(Item.make("nasal_helm"))
	expect_eq(Mending.worn(c), [coif, jacket] as Array[Item], "the worn armour listed, the most worn first")
