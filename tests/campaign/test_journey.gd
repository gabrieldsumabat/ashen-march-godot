extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func when_more_survivors_join_then_more_provisions_are_needed() -> void:
	var c := _camp()
	var before := c.journey.provisions_needed(c)
	c.survivors.append({"name": "Agnes", "joined": 2})
	expect_eq(c.journey.provisions_needed(c), before + Journey.DAYS_ON_ROAD)


func when_the_frame_materials_are_in_the_stash_then_the_frame_is_built() -> void:
	var c := _camp()
	expect_ne(c.journey.why_not_build(c), "")
	c.stash.add(Item.make("timber", 4))
	c.stash.add(Item.make("timber", 4))
	c.stash.add(Item.make("nails", 6))
	expect(c.journey.build_next(c))
	expect_eq(c.journey.cart_stage, 1)
	expect_eq(c.stash.count("timber"), 0)


func when_any_requirement_is_short_then_you_cannot_depart() -> void:
	var c := _camp()
	c.larder = 10000.0
	c.medicine = 1000.0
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
