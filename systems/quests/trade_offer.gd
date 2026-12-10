class_name TradeOffer
extends RefCounted
## One thing a trader sells (TraderDb): a barter, paid in goods ("stock"), or a basic good paid in
## silver ("silver"). What it costs you now, how many are left today, what shuts it to you, and the
## having of it. TradeBook keeps how many of each you have had today.

const BARTER := "barter"
const SILVER := "silver"

var trader: String
var index: int                 # its place in the trader's stock, or in his goods for silver
var pay: String                # BARTER or SILVER
var item: String
var n: int                     # how many of it you get
var entry: Dictionary          # its TraderDb entry


func _init(trader_id: String, at: int, paid_in: String) -> void:
	trader = trader_id
	index = at
	pay = paid_in
	entry = (TraderDb.stock(trader_id) if paid_in == BARTER else TraderDb.silver_goods(trader_id))[at]
	item = str(entry.item)
	n = int(entry.n)


static func barter(trader_id: String, at: int) -> TradeOffer:
	return TradeOffer.new(trader_id, at, BARTER)


static func for_silver(trader_id: String, at: int) -> TradeOffer:
	return TradeOffer.new(trader_id, at, SILVER)


## Every trader's offers, in trader order: each one's barters, then his goods for silver.
static func all() -> Array[TradeOffer]:
	var out: Array[TradeOffer] = []
	for tid: String in TraderDb.ORDER:
		for i in TraderDb.stock(tid).size():
			out.append(barter(tid, i))
		for i in TraderDb.silver_goods(tid).size():
			out.append(for_silver(tid, i))
	return out


## What it costs now. A barter: its goods {item id: n}, a fifth fewer for each level of trade above
## its own (never below one of anything). A good for silver: twice what it is worth, a fifth less
## for each level of trade above the first.
func price(camp: Campaign) -> Variant:
	if pay == BARTER:
		var above := maxi(0, TradeBook.level(trader, camp) - int(entry.level))
		var mult := 1.0 - TradeBook.CHEAPER_PER_LEVEL * above
		var out := {}
		for id in entry.for:
			out[id] = maxi(1, ceili(int(entry.for[id]) * mult))
		return out
	var markup := TradeBook.SILVER_MARKUP * (1.0 - TradeBook.CHEAPER_PER_LEVEL * (TradeBook.level(trader, camp) - 1))
	return maxi(1, ceili(float(ItemDb.def(entry.item).value) * int(entry.n) * markup - 0.001))


## Its price as Campaign.can_afford and Campaign.pay take it.
func cost(camp: Campaign) -> Dictionary:
	return {"stuff": price(camp)} if pay == BARTER else {"silver": price(camp)}


## The key TradeBook.bought counts it by: "trader:index" for a barter, "trader:silver:index" for a
## good for silver.
func key() -> String:
	return "%s:%d" % [trader, index] if pay == BARTER else "%s:silver:%d" % [trader, index]


func left(book: TradeBook) -> int:
	return int(entry.per_day) - int(book.bought.get(key(), 0))


## Whether a barter is open at its trader's: its level of trade reached, its quest done. A good for
## silver always is.
func is_open(camp: Campaign) -> bool:
	return _opens_by(camp) == ""


## What opens it to you, said as what to do: the quest that brings its trader or opens it, or the
## work in the cellar to build up ("" if it is open). Never by the trader's name alone.
func shut_because(camp: Campaign) -> String:
	if not camp.trade.is_unlocked(trader, camp):
		return TradeBook.arrival(trader)
	return _opens_by(camp)


## What opens a barter shut at its trader's ("" if it is open, or it is a good for silver).
func _opens_by(camp: Campaign) -> String:
	if pay == SILVER:
		return ""
	if entry.has("quest") and not camp.quests.is_done(str(entry.quest)):
		return "Finish the quest %s" % QuestDb.find(str(entry.quest)).name
	if TradeBook.level(trader, camp) < int(entry.level):
		return CampWorks.build_to(str(TraderDb.get_trader(trader).works), int(entry.level) - 1)
	return ""


## "" when it can be had now, else why not.
func why_not(camp: Campaign) -> String:
	var shut := shut_because(camp)
	if shut != "":
		return shut
	if left(camp.trade) <= 0:
		return "None left today"
	var short := camp.can_afford(cost(camp))
	if short != "":
		return short
	if camp.stash.find_spot(Item.make(item, n)).is_empty() and not ItemDb.is_stackable(item):
		return "No room in the stash"
	return ""


## You have it: its price goes from the purse or the stash, the thing comes into the stash. A
## barter counts for the quests that want one made. False if it cannot be had now.
func take(camp: Campaign) -> bool:
	if why_not(camp) != "":
		return false
	camp.pay(cost(camp))
	camp.receive(Item.make(item, n))
	camp.trade.bought[key()] = int(camp.trade.bought.get(key(), 0)) + 1
	if pay == BARTER:
		camp.quests.count_at_camp("barter", camp)
	return true
