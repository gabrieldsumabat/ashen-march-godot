extends TestCase


func when_offers_are_counted_for_the_day_then_their_keys_are_those_a_save_keeps() -> void:
	expect_eq(TradeOffer.barter("maud", 2).key(), "maud:2")
	expect_eq(TradeOffer.for_silver("maud", 2).key(), "maud:silver:2")


func when_every_offer_is_listed_then_each_trader_s_barters_come_before_his_goods_for_silver() -> void:
	var all := TradeOffer.all()
	var maud := all.filter(func(o: TradeOffer) -> bool: return o.trader == "maud")
	expect_eq(maud.size(), TraderDb.stock("maud").size() + TraderDb.silver_goods("maud").size())
	expect_eq((maud[0] as TradeOffer).pay, TradeOffer.BARTER)
	expect_eq((maud[-1] as TradeOffer).pay, TradeOffer.SILVER)
	expect_eq((all[0] as TradeOffer).trader, TraderDb.ORDER[0])


func when_a_good_is_had_for_silver_then_it_is_counted_and_no_barter_is() -> void:
	var c := Campaign.new_game(1)
	c.coin = 500
	var good := TradeOffer.for_silver("maud", 0)
	expect(good.take(c))
	expect_eq(int(c.trade.bought.get(good.key(), 0)), 1)
	expect_eq(good.left(c.trade), int(good.entry.per_day) - 1)
