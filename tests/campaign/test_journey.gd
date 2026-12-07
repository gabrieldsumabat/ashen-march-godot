extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func when_a_survivor_leaves_then_fewer_provisions_are_needed() -> void:
	var c := _camp()
	var before := c.journey.provisions_needed(c)
	c.survivors.pop_back()
	expect_eq(c.journey.provisions_needed(c), before - Journey.DAYS_ON_ROAD)


func when_the_frame_is_in_the_stash_then_it_is_built_into_the_cart() -> void:
	var c := _camp()
	expect(c.journey.why_not_build(c).contains("St Osyth's Abbey"), c.journey.why_not_build(c))
	c.stash.add(Item.make("cart_frame"))
	expect(c.journey.build_next(c))
	expect_eq(c.journey.cart_stage, 1)
	expect_eq(c.stash.count("cart_frame"), 0)


func when_a_later_part_is_home_first_then_the_cart_waits_for_the_part_before_it() -> void:
	var c := _camp()
	c.stash.add(Item.make("cart_wheels"))
	expect_false(c.journey.build_next(c), "the frame comes first")
	expect_eq(c.stash.count("cart_wheels"), 1)


func when_all_four_parts_are_brought_home_then_the_cart_is_built() -> void:
	var c := _camp()
	for stage: Dictionary in Journey.CART_STAGES:
		for part: String in stage.need:
			c.stash.add(Item.make(part))
		expect(c.journey.build_next(c), str(stage.name))
	expect_eq(c.journey.cart_stage, 4)
	expect(c.journey.next_stage().is_empty())


func when_a_part_is_in_the_stash_or_built_in_then_it_is_in_hand() -> void:
	var c := _camp()
	expect(c.journey.parts_in_hand(c).is_empty())
	c.stash.add(Item.make("cart_axle"))
	expect_eq(c.journey.parts_in_hand(c), {"cart_axle": true})
	c.journey.cart_stage = 1
	expect_eq(c.journey.parts_in_hand(c), {"cart_frame": true, "cart_axle": true})


func when_every_part_of_the_cart_is_looked_for_then_the_map_keeps_it_somewhere() -> void:
	var kept := {}
	for id: String in MapDb.get_map("dunmere").extras:
		for item: String in MapDb.get_map("dunmere").extras[id]:
			kept[item] = id
	var stores := {}
	for c: Dictionary in MapDb.get_map("dunmere").containers:
		stores[str(c.id)] = true
	for stage: Dictionary in Journey.CART_STAGES:
		for part: String in stage.need:
			expect(kept.has(part), "%s lies nowhere" % part)
			expect(stores.has(str(kept.get(part, ""))), "%s is kept in a store the map does not have" % part)


func when_any_requirement_is_short_then_you_cannot_depart() -> void:
	var c := _camp()
	c.larder = 10000.0
	c.journey.cart_stage = Journey.CART_STAGES.size()
	expect_false(c.journey.can_depart(c), "the route is still unknown")
	c.flags.route_known = true
	expect(c.journey.can_depart(c))


func when_the_cart_is_finished_then_nothing_more_can_be_built() -> void:
	var c := _camp()
	c.journey.cart_stage = Journey.CART_STAGES.size()
	expect_eq(c.journey.why_not_build(c), "The cart is finished")


func when_cart_stages_are_checked_then_every_material_is_a_real_item() -> void:
	for stage in Journey.CART_STAGES:
		for id in stage.need:
			expect(ItemDb.has(id), id)
