class_name TradeBook
extends RefCounted
## Standing with each trader, what they will sell you today and at what price.
## Standing has four levels, earned by reputation (from quests) and silver traded together.

const LEVELS := [{}, {"rep": 0.15, "spent": 250}, {"rep": 0.4, "spent": 1200}, {"rep": 0.75, "spent": 4000}]
const LEVEL_DISCOUNT := 0.03   # per level above the first, off buying and onto selling

var rep := {}
var spent := {}
var bought := {}   # "trader:index" -> bought today


func is_unlocked(trader_id: String, camp: Campaign) -> bool:
	var u: Dictionary = TraderDb.get_trader(trader_id).get("unlock", {})
	if u.is_empty():
		return false
	if u.kind == "time":
		return camp.day >= int(u.day)
	return camp.quests.is_done(str(u.quest))


## A short line for a locked trader's card: how they become available.
func unlock_hint(trader_id: String) -> String:
	var u: Dictionary = TraderDb.get_trader(trader_id).unlock
	match str(u.kind):
		"time":
			return "Arrives on day %d" % int(u.day)
		"rescue":
			return "Rescue: " + QuestDb.find(u.quest).name
		"ransom":
			return "Ransom: " + QuestDb.find(u.quest).name
		"boss":
			return "Defeat: " + QuestDb.find(u.quest).name
	return ""


func level(trader_id: String) -> int:
	var lvl := 1
	for i in range(1, LEVELS.size()):
		if float(rep.get(trader_id, 0.0)) >= float(LEVELS[i].rep) and float(spent.get(trader_id, 0)) >= float(LEVELS[i].spent):
			lvl = i + 1
		else:
			break
	return lvl


func add_rep(trader_id: String, amount: float) -> void:
	rep[trader_id] = float(rep.get(trader_id, 0.0)) + amount


## Reputation as the points it is shown in (a quest gives 8 to 20; the levels need 15, 40 and 75).
static func points(amount: float) -> int:
	return roundi(amount * 100.0)


## What the next level of standing with a trader still needs: {"points": [have, need], "traded":
## [have, need]} in standing points and silver traded, or {} at the top.
func next_level(trader_id: String) -> Dictionary:
	var lvl := level(trader_id)
	if lvl >= LEVELS.size():
		return {}
	var need: Dictionary = LEVELS[lvl]
	return {"points": [points(float(rep.get(trader_id, 0.0))), points(float(need.rep))],
		"traded": [int(spent.get(trader_id, 0)), int(need.spent)]}


func buy_price(trader_id: String, index: int) -> int:
	var e: Array = TraderDb.stock(trader_id)[index]
	var t := TraderDb.get_trader(trader_id)
	var base := float(ItemDb.def(e[0]).value) * int(e[2]) * float(t.markup)
	return int(ceil(base * (1.0 - LEVEL_DISCOUNT * (level(trader_id) - 1))))


func barter_cost(trader_id: String, index: int) -> Dictionary:
	var e: Array = TraderDb.stock(trader_id)[index]
	return e[4] if e.size() > 4 else {}


func stock_left(trader_id: String, index: int) -> int:
	var e: Array = TraderDb.stock(trader_id)[index]
	return int(e[3]) - int(bought.get("%s:%d" % [trader_id, index], 0))


## "" when the purchase can go ahead, else why not.
func why_not_buy(trader_id: String, index: int, camp: Campaign) -> String:
	var e: Array = TraderDb.stock(trader_id)[index]
	if not is_unlocked(trader_id, camp):
		return "Not here yet"
	if level(trader_id) < int(e[1]):
		return "Needs standing %d" % int(e[1])
	if stock_left(trader_id, index) <= 0:
		return "Sold out today"
	var barter := barter_cost(trader_id, index)
	if barter.is_empty():
		if camp.coin < buy_price(trader_id, index):
			return "Not enough silver"
	else:
		for id in barter:
			if camp.stash.count(id) < int(barter[id]):
				return "Needs %d %s" % [int(barter[id]), ItemDb.display_name(id)]
	if camp.stash.find_spot(Item.make(e[0], int(e[2]))).is_empty() and not ItemDb.is_stackable(e[0]):
		return "No room in the stash"
	return ""


func buy(trader_id: String, index: int, camp: Campaign) -> bool:
	if why_not_buy(trader_id, index, camp) != "":
		return false
	var e: Array = TraderDb.stock(trader_id)[index]
	var barter := barter_cost(trader_id, index)
	if barter.is_empty():
		var price := buy_price(trader_id, index)
		camp.coin -= price
		spent[trader_id] = int(spent.get(trader_id, 0)) + price
	else:
		for id in barter:
			camp.stash.take(id, int(barter[id]))
		# a barter earns standing as if it were paid at a little over half the item's worth
		spent[trader_id] = int(spent.get(trader_id, 0)) + int(round(float(ItemDb.def(e[0]).value) * 0.6))
	camp.receive(Item.make(e[0], int(e[2])))
	var key := "%s:%d" % [trader_id, index]
	bought[key] = int(bought.get(key, 0)) + 1
	return true


func sell_price(trader_id: String, item: Item) -> int:
	if item.id == "coin":
		return item.count
	var t := TraderDb.get_trader(trader_id)
	if not item.category() in t.buys or item.def().get("quest", false):
		return 0
	return maxi(1, int(floor(item.value() * float(t.rate) * (1.0 + LEVEL_DISCOUNT * (level(trader_id) - 1)))))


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


## Sells an item out of the given grid. Returns the silver paid (0 if refused).
func sell(trader_id: String, item: Item, from: ItemGrid, camp: Campaign) -> int:
	var p := sell_price(trader_id, item)
	if p <= 0 or not is_unlocked(trader_id, camp) or not from.remove(item):
		return 0
	camp.coin += p
	spent[trader_id] = int(spent.get(trader_id, 0)) + p
	return p


func new_day() -> void:
	bought.clear()


func to_dict() -> Dictionary:
	return {"rep": rep.duplicate(), "spent": spent.duplicate(), "bought": bought.duplicate()}


func load_from(d: Dictionary) -> void:
	rep = {}
	spent = {}
	bought = {}
	for tid in TraderDb.TRADERS:
		rep[tid] = clampf(float(d.get("rep", {}).get(tid, 0.0)), 0.0, 10.0)
		spent[tid] = maxi(0, int(d.get("spent", {}).get(tid, 0)))
	for k in d.get("bought", {}):
		bought[str(k)] = maxi(0, int(d.bought[k]))
