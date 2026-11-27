extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func when_the_market_is_listed_then_every_traders_goods_are_in_one_list() -> void:
	var traders := {}
	for o in Market.offers(_camp()):
		traders[o.trader] = true
	for tid in TraderDb.ORDER:
		expect(traders.has(tid), tid)


func when_osric_is_away_then_his_goods_name_the_quest_that_brings_him() -> void:
	for o in Market.offers(_camp()):
		if o.trader == "osric":
			expect_eq(o.shut, "Finish the quest The Smith", o.item)


func when_grouped_then_each_kind_lists_what_is_open_before_what_is_shut() -> void:
	for group in Market.by_kind(_camp()):
		var seen_shut := false
		for o in group.offers:
			if o.shut != "":
				seen_shut = true
			else:
				expect_false(seen_shut, "%s is open but listed after a shut one in %s" % [o.item, group.kind])


func when_searched_then_only_things_named_so_remain() -> void:
	var groups := Market.by_kind(_camp(), "BREAD")
	expect_false(groups.is_empty())
	for group in groups:
		for o in group.offers:
			expect(ItemDb.display_name(o.item).to_lower().contains("bread"), o.item)


func when_an_open_barter_is_taken_then_its_goods_go_and_the_thing_comes() -> void:
	var c := _camp()
	var bread: Dictionary = {}
	for o in Market.offers(c):
		if o.trader == "maud" and o.item == "bread" and o.pay == "barter":
			bread = o
	for id in bread.price:
		c.stash.add(Item.make(id, int(bread.price[id])))
	var before := c.stash.count("bread")
	expect(Market.take(bread, c))
	expect_eq(c.stash.count("bread"), before + int(bread.n))


func when_a_trader_is_away_then_their_services_say_what_brings_them() -> void:
	for s in Market.services(_camp()):
		if s.trader == "anselm":
			expect_eq(s.shut, "Finish the quest The Infirmarer", s.service)
