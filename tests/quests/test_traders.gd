extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func _index_of(trader_id: String, item_id: String, barter := false) -> int:
	var stock := TraderDb.stock(trader_id)
	for i in stock.size():
		if stock[i][0] == item_id and (stock[i].size() > 4) == barter:
			return i
	return -1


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


func when_bread_is_bought_then_silver_goes_and_bread_arrives() -> void:
	var c := _camp()
	var i := _index_of("maud", "bread")
	var price := c.trade.buy_price("maud", i)
	var before := c.stash.count("bread")
	expect(c.trade.buy("maud", i, c))
	expect_eq(c.coin, 150 - price)
	expect_eq(c.stash.count("bread"), before + 1)


func when_bought_out_for_the_day_then_the_next_purchase_is_refused() -> void:
	var c := _camp()
	c.coin = 10000
	var i := _index_of("maud", "waterskin")
	expect(c.trade.buy("maud", i, c))
	expect(c.trade.buy("maud", i, c))
	expect_eq(c.trade.why_not_buy("maud", i, c), "Sold out today")
	c.trade.new_day()
	expect_eq(c.trade.why_not_buy("maud", i, c), "")


func when_standing_is_too_low_then_the_item_is_refused() -> void:
	var c := _camp()
	c.coin = 10000
	expect_eq(c.trade.why_not_buy("maud", _index_of("maud", "pack_frame"), c), "Needs standing 4")


func when_rep_and_spending_both_pass_a_threshold_then_standing_rises() -> void:
	var c := _camp()
	c.trade.add_rep("maud", 0.2)
	expect_eq(c.trade.level("maud"), 1, "rep alone is not enough")
	c.trade.spent["maud"] = 300
	expect_eq(c.trade.level("maud"), 2)


func when_standing_rises_then_buying_is_cheaper() -> void:
	var c := _camp()
	var i := _index_of("maud", "bandage")
	var at_one := c.trade.buy_price("maud", i)
	c.trade.add_rep("maud", 0.2)
	c.trade.spent["maud"] = 300
	expect(c.trade.buy_price("maud", i) <= at_one)


func when_bartering_then_goods_are_paid_instead_of_silver() -> void:
	var c := _camp()
	c.stash.add(Item.make("cloth", 6))
	c.stash.add(Item.make("rope", 1))
	var i := _index_of("maud", "satchel", true)
	expect(c.trade.buy("maud", i, c))
	expect_eq(c.coin, 150)
	expect_eq(c.stash.count("cloth"), 0)
	expect_eq(c.stash.count("satchel"), 1)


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


func when_every_stock_entry_is_checked_then_it_names_a_real_item_and_level() -> void:
	for tid in TraderDb.TRADERS:
		for e in TraderDb.stock(tid):
			expect(ItemDb.has(e[0]), "%s sells unknown %s" % [tid, e[0]])
			expect(int(e[1]) >= 1 and int(e[1]) <= 4, "%s %s level" % [tid, e[0]])
			if e.size() > 4:
				for id in e[4]:
					expect(ItemDb.has(id), "%s barter %s" % [tid, id])


func when_valuables_are_sold_then_each_goes_to_whoever_pays_most_and_nothing_else_is_sold() -> void:
	var c := Campaign.new_game(3)
	c.day = 10   # Ysolde, who buys anything, is here
	c.stash.add(Item.make("silver_ring"))
	c.stash.add(Item.make("rosary"))
	var bread := c.stash.count("bread")
	var worth := c.valuables_worth()
	var before := c.coin
	var res := c.sell_valuables()
	expect(int(res.sold) >= 2, str(res))
	expect_eq(c.coin, before + int(res.silver))
	expect_eq(int(res.silver), int(worth.silver), "the estimate is what is paid")
	expect_eq(c.stash.count("silver_ring"), 0)
	expect_eq(c.stash.count("bread"), bread, "food is not sold")


func when_a_quest_wants_a_valuable_then_selling_all_keeps_it() -> void:
	var c := Campaign.new_game(3)
	var wanted := c.quests.wanted(c)
	for id: String in wanted:
		if ItemDb.def(id).cat == "valuable":
			c.stash.add(Item.make(id))
			c.sell_valuables()
			expect(c.stash.count(id) > 0, id)
			return


func when_a_quest_is_claimed_then_the_standing_it_shows_is_what_the_trader_gains() -> void:
	var t := TradeBook.new()
	t.add_rep("maud", 0.1)
	expect_eq(TradeBook.points(0.1), 10)
	var next := t.next_level("maud")
	expect_eq(next.points, [10, 15])
	expect_eq(next.traded, [0, 250])
