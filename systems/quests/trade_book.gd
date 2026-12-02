class_name TradeBook
extends RefCounted
## Bartering with each trader, buying the basic goods for silver, and selling them what you do
## not need for silver.
## A trader's level of trade is their work in the cellar (TraderDb "works", CampWorks): level 1
## before it is built, then one more for each level of it. Each level above a barter's own takes a
## fifth off what it costs (never below one of anything), and opens the barters of that level.
## Some barters a quest opens instead (TraderDb "quest").

const MOST_LEVEL := 3
const CHEAPER_PER_LEVEL := 0.2
const SILVER_MARKUP := 2.0     # a basic good bought for silver costs twice what it is worth

var bought := {}   # "trader:index" -> bartered today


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


## What a barter costs now: its goods, a fifth fewer for each level of trade above its own.
static func cost(trader_id: String, index: int, camp: Campaign) -> Dictionary:
	var e: Dictionary = TraderDb.stock(trader_id)[index]
	var above := maxi(0, level(trader_id, camp) - int(e.level))
	var mult := 1.0 - CHEAPER_PER_LEVEL * above
	var out := {}
	for id in e.for:
		out[id] = maxi(1, ceili(int(e.for[id]) * mult))
	return out


func stock_left(trader_id: String, index: int) -> int:
	var e: Dictionary = TraderDb.stock(trader_id)[index]
	return int(e.per_day) - int(bought.get("%s:%d" % [trader_id, index], 0))


## Whether a barter is open to you at all: its level of trade reached, its quest done.
static func is_open(trader_id: String, index: int, camp: Campaign) -> bool:
	var e: Dictionary = TraderDb.stock(trader_id)[index]
	if e.has("quest") and not camp.quests.is_done(str(e.quest)):
		return false
	return level(trader_id, camp) >= int(e.level)


## What opens a barter shut to you, said as what to do: the quest that brings its trader or opens
## it, or the work in the cellar to build up ("" if it is open). Never by the trader's name alone.
func shut_because(trader_id: String, index: int, camp: Campaign) -> String:
	if not is_unlocked(trader_id, camp):
		return arrival(trader_id)
	var e: Dictionary = TraderDb.stock(trader_id)[index]
	if e.has("quest") and not camp.quests.is_done(str(e.quest)):
		return "Finish the quest %s" % QuestDb.find(str(e.quest)).name
	if level(trader_id, camp) < int(e.level):
		return CampWorks.build_to(str(TraderDb.get_trader(trader_id).works), int(e.level) - 1)
	return ""


## "" when the barter can go ahead, else why not.
func why_not_buy(trader_id: String, index: int, camp: Campaign) -> String:
	var e: Dictionary = TraderDb.stock(trader_id)[index]
	var shut := shut_because(trader_id, index, camp)
	if shut != "":
		return shut
	if stock_left(trader_id, index) <= 0:
		return "None left today"
	var price := cost(trader_id, index, camp)
	for id in price:
		if camp.stash.count(id) < int(price[id]):
			return "Needs %d %s" % [int(price[id]), ItemDb.display_name(id)]
	if camp.stash.find_spot(Item.make(e.item, int(e.n))).is_empty() and not ItemDb.is_stackable(e.item):
		return "No room in the stash"
	return ""


## Barters: the goods go from the stash, the thing comes into it.
func buy(trader_id: String, index: int, camp: Campaign) -> bool:
	if why_not_buy(trader_id, index, camp) != "":
		return false
	var e: Dictionary = TraderDb.stock(trader_id)[index]
	var price := cost(trader_id, index, camp)
	for id in price:
		camp.stash.take(id, int(price[id]))
	camp.receive(Item.make(e.item, int(e.n)))
	var key := "%s:%d" % [trader_id, index]
	bought[key] = int(bought.get(key, 0)) + 1
	camp.quests.count_at_camp("barter", camp)
	return true


## Barters and goods for silver whose thing matches a search (part of its name, any case), every
## trader's, in trader order: [{"trader", "kind": "barter" or "silver", "index"}].
static func find(query: String) -> Array[Dictionary]:
	var q := query.strip_edges().to_lower()
	var out: Array[Dictionary] = []
	if q == "":
		return out
	for tid in TraderDb.ORDER:
		var stock := TraderDb.stock(tid)
		for i in stock.size():
			if ItemDb.display_name(str(stock[i].item)).to_lower().contains(q):
				out.append({"trader": tid, "kind": "barter", "index": i})
		var goods := silver_goods(tid)
		for i in goods.size():
			if ItemDb.display_name(str(goods[i].item)).to_lower().contains(q):
				out.append({"trader": tid, "kind": "silver", "index": i})
	return out


## Basic goods a trader also sells for silver (TraderDb "silver"), so silver has somewhere to go.
static func silver_goods(trader_id: String) -> Array:
	return TraderDb.get_trader(trader_id).get("silver", [])


## Twice what the good is worth, a fifth less for each level of trade above the first.
static func silver_price(trader_id: String, index: int, camp: Campaign) -> int:
	var e: Dictionary = silver_goods(trader_id)[index]
	var mult := SILVER_MARKUP * (1.0 - CHEAPER_PER_LEVEL * (level(trader_id, camp) - 1))
	return maxi(1, ceili(float(ItemDb.def(e.item).value) * int(e.n) * mult - 0.001))


func silver_left(trader_id: String, index: int) -> int:
	var e: Dictionary = silver_goods(trader_id)[index]
	return int(e.per_day) - int(bought.get(_silver_key(trader_id, index), 0))


## "" when the good can be bought for silver now, else why not.
func why_not_buy_for_silver(trader_id: String, index: int, camp: Campaign) -> String:
	var e: Dictionary = silver_goods(trader_id)[index]
	if not is_unlocked(trader_id, camp):
		return arrival(trader_id)
	if silver_left(trader_id, index) <= 0:
		return "None left today"
	if camp.coin < silver_price(trader_id, index, camp):
		return "Needs %d silver" % silver_price(trader_id, index, camp)
	if camp.stash.find_spot(Item.make(e.item, int(e.n))).is_empty() and not ItemDb.is_stackable(e.item):
		return "No room in the stash"
	return ""


func buy_for_silver(trader_id: String, index: int, camp: Campaign) -> bool:
	if why_not_buy_for_silver(trader_id, index, camp) != "":
		return false
	var e: Dictionary = silver_goods(trader_id)[index]
	camp.coin -= silver_price(trader_id, index, camp)
	camp.receive(Item.make(e.item, int(e.n)))
	var key := _silver_key(trader_id, index)
	bought[key] = int(bought.get(key, 0)) + 1
	return true


static func _silver_key(trader_id: String, index: int) -> String:
	return "%s:silver:%d" % [trader_id, index]


## What selling valuables keeps back for bartering: each good the barters open now take, as many
## as the dearest of them takes, so any barter open today can still be made. good -> n.
func barter_reserve(camp: Campaign) -> Dictionary:
	var out := {}
	for tid in TraderDb.ORDER:
		if not is_unlocked(tid, camp):
			continue
		var stock := TraderDb.stock(tid)
		for i in stock.size():
			if not is_open(tid, i, camp):
				continue
			var price := cost(tid, i, camp)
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
