extends TestCase
## The right-click menu's rules in the camp: what may be done with an item, from where it lies.


func _camp() -> Campaign:
	var c := Campaign.new_game(1)
	c.stash = ItemGrid.new(Campaign.STASH_W, Campaign.STASH_H)
	c.loadout = Loadout.new()
	return c


func _ids(actions: Array[Dictionary]) -> Array:
	return actions.map(func(a: Dictionary) -> String: return a.id)


func _why(actions: Array[Dictionary], id: String) -> String:
	for a in actions:
		if a.id == id:
			return a.why
	return "no such action: " + id


func when_an_item_is_worn_then_the_only_action_is_taking_it_off() -> void:
	var c := _camp()
	var sword := Item.make("arming_sword")
	c.loadout.equip(sword, "weapon")
	expect_eq(_ids(ItemActions.list(c, sword, null, "weapon")), [ItemActions.TAKE_OFF])


func when_a_weapon_lies_in_the_stash_then_it_can_be_equipped_or_carried_but_not_stashed() -> void:
	var c := _camp()
	var sword := Item.make("arming_sword")
	c.stash.add(sword)
	var ids := _ids(ItemActions.list(c, sword, c.stash))
	expect_has(ids, ItemActions.EQUIP)
	expect_has(ids, ItemActions.CARRY)
	expect_lacks(ids, ItemActions.STASH)


func when_an_item_is_carried_then_it_can_go_to_the_stash_but_not_be_carried() -> void:
	var c := _camp()
	c.loadout.equip(Item.make("rope_belt"), "belt")
	var bandage := Item.make("bandage")
	c.loadout.add_carried(bandage)
	var ids := _ids(ItemActions.list(c, bandage, c.loadout.item_in("belt").contents))
	expect_has(ids, ItemActions.STASH)
	expect_lacks(ids, ItemActions.CARRY)


func when_a_two_hander_would_meet_a_shield_then_equipping_says_why_not_in_the_loadouts_words() -> void:
	var c := _camp()
	c.loadout.equip(Item.make("heater_shield"), "shield")
	var big := Item.make("greatsword")
	c.stash.add(big)
	var why := _why(ItemActions.list(c, big, c.stash), ItemActions.EQUIP)
	expect_ne(why, "", "a shield is up")
	expect_eq(why, c.loadout.why_not_equip(big, "weapon"))


func when_an_item_is_not_wearable_then_equipping_is_not_offered() -> void:
	var c := _camp()
	var bread := Item.make("bread")
	c.stash.add(bread)
	expect_lacks(_ids(ItemActions.list(c, bread, c.stash)), ItemActions.EQUIP)


func when_food_lies_in_a_grid_then_the_larder_is_offered_with_its_portions() -> void:
	var c := _camp()
	var bread := Item.make("bread")
	c.stash.add(bread)
	var larder := ItemActions.list(c, bread, c.stash).filter(func(a: Dictionary) -> bool: return a.id == ItemActions.LARDER)
	expect_eq(larder.size(), 1, "one larder action")
	expect(str(larder[0].label).contains("%.1f" % c.portions_for(bread)), "the label names the portions")


func when_a_tool_is_no_food_then_the_larder_is_not_offered() -> void:
	var c := _camp()
	var stone := Item.make("whetstone")
	c.stash.add(stone)
	expect_lacks(_ids(ItemActions.list(c, stone, c.stash)), ItemActions.LARDER)


func when_every_edge_is_sharp_then_the_whetstone_offers_nothing_to_sharpen_and_is_greyed() -> void:
	var c := _camp()
	var stone := Item.make("whetstone")
	c.stash.add(stone)
	var actions := ItemActions.list(c, stone, c.stash)
	expect_has(_ids(actions), ItemActions.EDGES_GOOD)
	expect_ne(_why(actions, ItemActions.EDGES_GOOD), "", "greyed out")


func when_an_edge_is_dull_then_the_whetstone_offers_to_sharpen_it_and_does() -> void:
	var c := _camp()
	var sword := Item.make("arming_sword")
	sword.condition = 0.5
	c.loadout.equip(sword, "weapon")
	var stone := Item.make("whetstone")
	c.stash.add(stone)
	expect_has(_ids(ItemActions.list(c, stone, c.stash)), ItemActions.SHARPEN)
	var said := ItemActions.run(c, stone, ItemActions.SHARPEN, c.stash)
	expect_eq(said.tone, ItemActions.GOOD, "it worked: " + str(said.text))
	expect(sword.condition > 0.5, "the edge came back")


func when_a_trader_would_buy_it_then_selling_is_offered_and_pays_the_offer() -> void:
	var c := _camp()
	var bread := Item.make("bread")
	c.stash.add(bread)
	var offer := c.trade.best_offer(bread, c)
	expect(not offer.is_empty(), "somebody buys bread")
	expect_has(_ids(ItemActions.list(c, bread, c.stash)), ItemActions.SELL)
	var before := c.coin
	var said := ItemActions.run(c, bread, ItemActions.SELL, c.stash)
	expect_eq(c.coin, before + int(offer.price), "paid the offer")
	expect_eq(said.tone, ItemActions.GOLD)
	expect_eq(c.stash.count("bread"), 0, "gone from the stash")


func when_nobody_buys_what_it_is_then_selling_is_not_offered() -> void:
	var c := _camp()
	for id in ItemDb.ITEMS:
		var it := Item.make(id)
		if c.trade.best_offer(it, c).is_empty():
			c.stash.add(it)
			expect_lacks(_ids(ItemActions.list(c, it, c.stash)), ItemActions.SELL, id)
			return
	expect(false, "every item has a buyer: nothing to test")


func when_an_item_is_equipped_then_it_leaves_the_grid_and_what_was_worn_goes_to_the_stash() -> void:
	var c := _camp()
	c.loadout.equip(Item.make("arming_sword"), "weapon")
	var fresh := Item.make("longsword")
	c.stash.add(fresh)
	var said := ItemActions.run(c, fresh, ItemActions.EQUIP, c.stash)
	expect_eq(said, {}, "nothing to report")
	expect_eq(c.loadout.item_in("weapon"), fresh, "worn now")
	expect_eq(c.stash.count("longsword"), 0, "left the stash")
	expect_eq(c.stash.count("arming_sword"), 1, "the old one is stashed")


func when_equipping_is_refused_then_nothing_moves_and_the_reason_is_told() -> void:
	var c := _camp()
	c.loadout.equip(Item.make("heater_shield"), "shield")
	var big := Item.make("greatsword")
	c.stash.add(big)
	var said := ItemActions.run(c, big, ItemActions.EQUIP, c.stash)
	expect_eq(said.tone, ItemActions.BAD)
	expect_eq(c.stash.count("greatsword"), 1, "still in the stash")


func when_there_is_no_room_to_carry_then_the_item_stays_in_the_stash_and_the_player_is_told() -> void:
	var c := _camp()
	var bread := Item.make("bread")
	c.stash.add(bread)
	var said := ItemActions.run(c, bread, ItemActions.CARRY, c.stash)
	expect_eq(said.tone, ItemActions.BAD)
	expect_eq(c.stash.count("bread"), 1, "back in the stash")


func when_an_item_is_taken_off_then_it_goes_to_the_stash() -> void:
	var c := _camp()
	var sword := Item.make("arming_sword")
	c.loadout.equip(sword, "weapon")
	ItemActions.run(c, sword, ItemActions.TAKE_OFF, null, "weapon")
	expect_eq(c.loadout.item_in("weapon"), null, "no longer worn")
	expect_eq(c.stash.count("arming_sword"), 1, "in the stash")


func when_food_goes_to_the_larder_then_the_larder_grows_and_the_player_is_told() -> void:
	var c := _camp()
	var bread := Item.make("bread")
	c.stash.add(bread)
	var before := c.larder
	var said := ItemActions.run(c, bread, ItemActions.LARDER, c.stash)
	expect(c.larder > before, "the larder grew")
	expect_eq(said.tone, ItemActions.GOOD)
