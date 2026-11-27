extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func _index_of(trader_id: String, item_id: String, opened_by_quest := false) -> int:
	var stock := TraderDb.stock(trader_id)
	for i in stock.size():
		if stock[i].item == item_id and stock[i].has("quest") == opened_by_quest:
			return i
	return -1


func _goods(c: Campaign, pairs: Dictionary) -> void:
	for id in pairs:
		c.stash.add(Item.make(id, int(pairs[id])))
func when_the_game_starts_then_only_maud_is_trading() -> void:
	var c := _camp()
	expect(c.trade.is_unlocked("maud", c))
	for tid in ["ysolde", "osric", "anselm", "brand"]:
		expect_false(c.trade.is_unlocked(tid, c), tid)


func when_day_three_comes_then_ysolde_arrives() -> void:
	var c := _camp()
	c.day = 3
	expect(c.trade.is_unlocked("ysolde", c))


# Each quest-unlocked trader is tied to a quest of the matching kind.
func when_a_trader_is_unlocked_by_a_quest_then_that_quest_has_the_matching_objective() -> void:
	var expect_kind := {"rescue": "rescue", "ransom": "ransom", "boss": "kill_boss"}
	for tid in TraderDb.TRADERS:
		var u: Dictionary = TraderDb.get_trader(tid).unlock
		if u.kind == "time":
			continue
		var q := QuestDb.find(u.quest)
		expect_eq(q.objectives[0].kind, expect_kind[u.kind], tid)


func when_the_unlocking_quest_is_done_then_the_trader_opens() -> void:
	var c := _camp()
	c.quests.done["m_free_osric"] = true
	expect(c.trade.is_unlocked("osric", c))


func when_bread_is_bartered_then_the_goods_go_and_the_bread_comes() -> void:
	var c := _camp()
	_goods(c, {"grain": 1})
	var bread := c.stash.count("bread")
	var silver := c.coin
	expect(c.trade.buy("maud", _index_of("maud", "bread"), c))
	expect_eq(c.stash.count("grain"), 0)
	expect_eq(c.stash.count("bread"), bread + 2)
	expect_eq(c.coin, silver, "no silver changes hands")


func when_the_goods_are_missing_then_the_barter_says_what_is_needed() -> void:
	var c := _camp()
	expect_eq(c.trade.why_not_buy("maud", _index_of("maud", "satchel"), c), "Needs 6 Linen Scraps")


func when_a_barter_is_used_up_for_the_day_then_it_comes_back_tomorrow() -> void:
	var c := _camp()
	var i := _index_of("maud", "satchel")
	_goods(c, {"cloth": 6, "rope": 1})
	expect(c.trade.buy("maud", i, c))
	_goods(c, {"cloth": 6, "rope": 1})
	expect_eq(c.trade.why_not_buy("maud", i, c), "None left today")
	c.trade.new_day()
	expect_eq(c.trade.why_not_buy("maud", i, c), "")


func when_a_traders_work_in_the_cellar_is_built_then_their_trade_rises() -> void:
	var c := _camp()
	expect_eq(TradeBook.level("maud", c), 1)
	c.works.levels["kitchen"] = 1
	expect_eq(TradeBook.level("maud", c), 2)
	c.works.levels["kitchen"] = 2
	expect_eq(TradeBook.level("maud", c), 3)


func when_trade_rises_then_new_barters_open_and_old_ones_cost_less() -> void:
	var c := _camp()
	var cheese := _index_of("maud", "cheese")
	expect_false(TradeBook.is_open("maud", cheese, c), "cheese wants Maud's Pot built")
	expect_eq(c.trade.shut_because("maud", cheese, c), "Build Maud's Pot")
	var satchel := _index_of("maud", "satchel")
	var at_one := TradeBook.cost("maud", satchel, c)
	c.works.levels["kitchen"] = 2
	expect(TradeBook.is_open("maud", cheese, c))
	var at_three := TradeBook.cost("maud", satchel, c)
	expect(int(at_three.cloth) < int(at_one.cloth), "%s then %s" % [at_one, at_three])
	expect(int(at_three.rope) >= 1, "never below one")


func when_a_barter_is_opened_by_a_quest_then_it_waits_for_that_quest() -> void:
	var c := _camp()
	c.quests.done["m_free_osric"] = true
	var helm := _index_of("osric", "kettle_helm", true)
	expect_false(TradeBook.is_open("osric", helm, c))
	expect_eq(c.trade.shut_because("osric", helm, c), "Finish the quest My Forge")
	c.quests.done["o_forge"] = true
	expect(TradeBook.is_open("osric", helm, c))
	expect_eq(TraderDb.opened_by("o_forge"), [["osric", helm]])


func when_every_trader_is_checked_then_their_work_is_a_real_cellar_work() -> void:
	for tid in TraderDb.TRADERS:
		expect(CampWorks.MODULES.has(str(TraderDb.get_trader(tid).works)), tid)


func when_a_trader_does_not_deal_in_a_category_then_they_offer_nothing() -> void:
	expect_eq(_camp().trade.sell_price("maud", Item.make("goblet")), 0)


func when_a_quest_item_is_offered_then_no_one_will_buy_it() -> void:
	expect_eq(_camp().trade.sell_price("ysolde", Item.make("tithe_ledger")), 0)


func when_selling_then_the_item_leaves_and_silver_arrives() -> void:
	var c := _camp()
	var cheese := Item.make("cheese")
	c.stash.add(cheese)
	var paid := c.trade.sell("maud", cheese, c.stash, c)
	expect(paid > 0)
	expect_eq(c.coin, 150 + paid)
	expect_false(c.stash.has_item(cheese))


func when_several_traders_buy_an_item_then_best_offer_picks_the_highest() -> void:
	var c := _camp()
	c.day = 3
	var best := c.trade.best_offer(Item.make("bandage"), c)
	expect_eq(best.trader, "maud", "Maud's rate beats Ysolde's")


func when_every_stock_entry_is_checked_then_it_names_real_goods_and_a_real_level() -> void:
	for tid in TraderDb.TRADERS:
		for e in TraderDb.stock(tid):
			expect(ItemDb.has(e.item), "%s barters unknown %s" % [tid, e.item])
			expect(int(e.level) >= 1 and int(e.level) <= TradeBook.MOST_LEVEL, "%s %s level" % [tid, e.item])
			expect(not (e.for as Dictionary).is_empty(), "%s %s costs nothing" % [tid, e.item])
			for id in e.for:
				expect(ItemDb.has(id), "%s %s wants unknown %s" % [tid, e.item, id])
			if e.has("quest"):
				expect(not QuestDb.find(str(e.quest)).is_empty(), "%s %s opened by unknown quest" % [tid, e.item])
		for id in TraderDb.get_trader(tid).wants:
			expect(ItemDb.has(id), "%s wants unknown %s" % [tid, id])


func when_valuables_are_sold_then_each_goes_to_whoever_pays_most_and_nothing_else_is_sold() -> void:
	var c := Campaign.new_game(3)
	c.day = 10   # Ysolde, who buys anything, is here
	c.stash.add(Item.make("goblet"))
	c.stash.add(Item.make("silver_dish"))
	var bread := c.stash.count("bread")
	var worth := c.valuables_worth()
	var before := c.coin
	var res := c.sell_valuables()
	expect(int(res.sold) >= 2, str(res))
	expect_eq(c.coin, before + int(res.silver))
	expect_eq(int(res.silver), int(worth.silver), "the estimate is what is paid")
	expect_eq(c.stash.count("goblet"), 0)
	expect_eq(c.stash.count("bread"), bread, "food is not sold")


func when_an_open_barter_takes_a_valuable_then_selling_all_keeps_enough_for_it() -> void:
	var c := Campaign.new_game(3)
	c.day = 10
	var before := c.stash.count("silver_ring")
	c.stash.add(Item.make("silver_ring"))
	c.sell_valuables()
	expect_eq(c.stash.count("silver_ring"), maxi(1, before), "Ysolde's undercroft key takes a ring")


func when_more_of_a_barter_good_is_held_than_any_open_barter_takes_then_the_rest_is_sold() -> void:
	var c := Campaign.new_game(3)
	c.day = 10
	for i in 3:
		c.stash.add(Item.make("silver_ring"))
	c.sell_valuables()
	expect_eq(c.stash.count("silver_ring"), 1, "one kept for the undercroft key")


func when_no_open_barter_takes_a_valuable_then_it_is_sold() -> void:
	var c := Campaign.new_game(3)
	c.day = 10
	c.stash.add(Item.make("candlestick"))
	c.sell_valuables()
	expect_eq(c.stash.count("candlestick"), 0, "the saw it buys is not open before Ysolde's second level")


func when_a_valuable_is_carried_in_your_kit_then_it_is_sold_too() -> void:
	var c := Campaign.new_game(3)
	c.day = 10
	c.loadout.pouch.add(Item.make("goblet"))
	expect(int(c.valuables_worth().count) >= 1)
	c.sell_valuables()
	expect_eq(c.loadout.count_carried("goblet"), 0)
func when_a_quest_wants_a_valuable_then_selling_all_keeps_it() -> void:
	var c := Campaign.new_game(3)
	var wanted := c.quests.wanted(c)
	for id: String in wanted:
		if ItemDb.def(id).cat == "valuable":
			c.stash.add(Item.make(id))
			c.sell_valuables()
			expect(c.stash.count(id) > 0, id)
			return




func _silver_index(trader_id: String, item_id: String) -> int:
	var goods := TradeBook.silver_goods(trader_id)
	for i in goods.size():
		if goods[i].item == item_id:
			return i
	return -1


func when_cloth_is_bought_for_silver_then_the_silver_goes_and_the_cloth_comes() -> void:
	var c := _camp()
	var i := _silver_index("maud", "cloth")
	var price := TradeBook.silver_price("maud", i, c)
	expect_eq(price, 10, "twice what linen is worth")
	var cloth := c.stash.count("cloth")
	var silver := c.coin
	expect(c.trade.buy_for_silver("maud", i, c))
	expect_eq(c.coin, silver - price)
	expect_eq(c.stash.count("cloth"), cloth + 1)


func when_the_silver_is_short_then_the_good_cannot_be_bought() -> void:
	var c := _camp()
	c.coin = 3
	var i := _silver_index("maud", "cloth")
	expect_eq(c.trade.why_not_buy_for_silver("maud", i, c), "Needs 10 silver")
	expect_false(c.trade.buy_for_silver("maud", i, c))
	expect_eq(c.coin, 3)


func when_a_good_is_bought_out_for_the_day_then_there_is_more_the_next_morning() -> void:
	var c := _camp()
	c.quests.done["m_free_osric"] = true
	c.coin = 500
	var i := _silver_index("osric", "iron_ingot")
	expect(c.trade.buy_for_silver("osric", i, c))
	expect_eq(c.trade.why_not_buy_for_silver("osric", i, c), "None left today")
	c.trade.new_day()
	expect(c.trade.buy_for_silver("osric", i, c))


func when_the_trade_level_rises_then_goods_for_silver_cost_less() -> void:
	var c := _camp()
	c.quests.done["m_free_osric"] = true
	var i := _silver_index("osric", "iron_ingot")
	expect_eq(TradeBook.silver_price("osric", i, c), 60)
	c.works.levels["bench"] = 2
	expect_eq(TradeBook.silver_price("osric", i, c), 36)


func when_a_good_is_bought_for_silver_then_no_trader_buys_it_back_for_as_much() -> void:
	var c := _camp()
	c.works.levels = {"kitchen": 2, "door": 2, "shelves": 2, "garden": 2, "bench": 2}
	for tid in TraderDb.ORDER:
		var goods := TradeBook.silver_goods(tid)
		for i in goods.size():
			var it := Item.make(goods[i].item, int(goods[i].n))
			for buyer in TraderDb.ORDER:
				expect(c.trade.sell_price(buyer, it) < TradeBook.silver_price(tid, i, c), "%s from %s" % [it.id, tid])


func when_you_search_the_traders_then_every_barter_and_good_by_that_name_is_found() -> void:
	var hits := TradeBook.find("ROPE")
	var found := hits.map(func(h: Dictionary) -> String: return "%s %s" % [h.trader, h.kind])
	expect(found.has("ysolde barter"), str(found))
	expect(found.has("maud silver"), str(found))
	for h in hits:
		var e: Dictionary = (TraderDb.stock(h.trader) if h.kind == "barter" else TradeBook.silver_goods(h.trader))[h.index]
		expect(ItemDb.display_name(e.item).to_lower().contains("rope"), str(e))


func when_the_search_is_empty_or_matches_nothing_then_nothing_is_found() -> void:
	expect(TradeBook.find("  ").is_empty())
	expect(TradeBook.find("unicorn").is_empty())


func when_traders_are_asked_what_else_they_do_then_their_entries_say() -> void:
	expect_eq(TraderDb.services("anselm"), ["tending", "church"])
	expect_eq(TraderDb.services("osric"), ["mending"])
	expect_eq(TraderDb.services("brand"), ["retraining"])
	expect(TraderDb.services("maud").is_empty())


func when_a_trader_who_comes_by_time_arrives_then_the_morning_says_so() -> void:
	var arriving := TraderDb.arriving_on(int(TraderDb.get_trader("ysolde").unlock.day))
	expect(arriving.size() == 1 and arriving[0].contains("Ysolde"), str(arriving))
	expect(TraderDb.arriving_on(5).is_empty())


func when_a_trader_is_not_home_then_their_goods_name_the_quest_that_brings_them() -> void:
	var c := _camp()
	expect_eq(c.trade.shut_because("osric", 0, c), "Finish the quest The Smith")
	expect_eq(c.trade.why_not_buy("osric", 0, c), "Finish the quest The Smith")
	expect_eq(TradeBook.arrival("ysolde"), "Arrives on day 3")


func when_a_barter_wants_a_work_built_up_then_it_names_the_level() -> void:
	var c := _camp()
	var at_three := -1
	var stock := TraderDb.stock("maud")
	for i in stock.size():
		if int(stock[i].level) == 3 and not stock[i].has("quest"):
			at_three = i
	expect(at_three >= 0, "Maud has a barter that opens at trade level 3")
	expect_eq(c.trade.shut_because("maud", at_three, c), "Build Maud's Pot to level 2")


func when_the_rough_hatchet_is_offered_then_no_trader_pays_for_it() -> void:
	var c := _camp()
	var asked := 0
	for tid: String in TraderDb.ORDER:
		if "weapon" in TraderDb.get_trader(tid).buys:
			asked += 1
			expect_eq(c.trade.sell_price(tid, Item.make("rough_hatchet")), 0, tid)
			expect(c.trade.sell_price(tid, Item.make("hatchet")) > 0, "a real hatchet sells to " + tid)
	expect(asked > 0, "someone buys arms")
