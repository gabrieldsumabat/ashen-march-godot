class_name TradeBook
extends RefCounted
## Bartering with each trader, buying the basic goods for silver (each a TradeOffer), and selling
## them what you do not need for silver.
## A trader's level of trade is their work in the cellar (TraderDb "works", CampWorks): level 1
## before it is built, then one more for each level of it. Each level above a barter's own takes a
## fifth off what it costs (never below one of anything), and opens the barters of that level.
## Some barters a quest opens instead (TraderDb "quest").

const MOST_LEVEL := 3
const CHEAPER_PER_LEVEL := 0.2
const SILVER_MARKUP := 2.0     # a basic good bought for silver costs twice what it is worth

var bought := {}   # TradeOffer.key -> how many of it you have had today


func is_unlocked(trader_id: String, camp: Campaign) -> bool:
	var u: Dictionary = TraderDb.get_trader(trader_id).get("unlock", {})
	if u.is_empty():
		return false
	if u.kind == "time":
		return camp.day >= int(u.day)
	return camp.quests.is_done(str(u.quest))


## What brings a trader who is not here yet, said as what to do: "Finish the quest The Smith", or
## "Arrives on day 3".
static func arrival(trader_id: String) -> String:
	var u: Dictionary = TraderDb.get_trader(trader_id).unlock
	if str(u.kind) == "time":
		return "Arrives on day %d" % int(u.day)
	return "Finish the quest %s" % QuestDb.find(str(u.quest)).name


## The level of trade, 1 to MOST_LEVEL: one more for each level of the trader's work in the cellar.
static func level(trader_id: String, camp: Campaign) -> int:
	var work := str(TraderDb.get_trader(trader_id).get("works", ""))
	return mini(MOST_LEVEL, 1 + (camp.works.level(work) if work != "" else 0))


## What selling valuables keeps back for bartering: each good the barters open now take, as many
## as the dearest of them takes, so any barter open today can still be made. good -> n.
func barter_reserve(camp: Campaign) -> Dictionary:
	var out := {}
	for tid in TraderDb.ORDER:
		if not is_unlocked(tid, camp):
			continue
		for i in TraderDb.stock(tid).size():
			var offer := TradeOffer.barter(tid, i)
			if not offer.is_open(camp):
				continue
			var price: Dictionary = offer.price(camp)
			for id in price:
				out[id] = maxi(int(out.get(id, 0)), int(price[id]))
	return out


func sell_price(trader_id: String, item: Item) -> int:
	if item.id == "coin":
		return item.count
	var t := TraderDb.get_trader(trader_id)
	if not item.category() in t.buys or item.def().get("quest", false) or item.def().get("no_sale", false):
		return 0
	return maxi(1, int(floor(item.value() * float(t.rate))))


## The best offer among the traders who are here: {"trader": id, "price": n}, or {}.
func best_offer(item: Item, camp: Campaign) -> Dictionary:
	var best := {}
	for tid in TraderDb.ORDER:
		if not is_unlocked(tid, camp):
			continue
		var p := sell_price(tid, item)
		if p > 0 and (best.is_empty() or p > int(best.price)):
			best = {"trader": tid, "price": p}
	return best


## Sells an item out of the given grid for silver. Returns the silver paid (0 if refused).
func sell(trader_id: String, item: Item, from: ItemGrid, camp: Campaign) -> int:
	var p := sell_price(trader_id, item)
	if p <= 0 or not is_unlocked(trader_id, camp) or not from.remove(item):
		return 0
	camp.coin += p
	return p


func new_day() -> void:
	bought.clear()


func to_dict() -> Dictionary:
	return {"bought": bought.duplicate()}


func load_from(d: Dictionary) -> void:
	bought = {}
	var raw_bought := SaveRead.dict_at(d, "bought")
	for k in raw_bought:
		bought[str(k)] = maxi(0, SaveRead.whole(raw_bought[k]))
