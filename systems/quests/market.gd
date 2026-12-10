class_name Market
extends RefCounted
## Everything the traders sell, in one list: every barter and every good for silver, grouped by
## what kind of thing it is. Each offer says its price, how many are left today, why you cannot have
## it now, and, when it is shut to you, what opens it, said as what to do (TradeOffer.shut_because).
## Who sells it is only a note: you shop by what you want, not by whom to ask. The traders'
## services are listed the same way.
##   offer: {"offer": its TradeOffer, "trader", "index", "pay": "barter" or "silver", "item", "n",
##           "kind", "price": {good: n} for a barter or silver for a good, "left", "why", "shut"}

## Kinds of thing, in the order the Market shows them: [id, heading, item categories].
const KINDS := [
	["food", "Food and drink", ["food"]],
	["med", "Medicine", ["med"]],
	["arms", "Arms", ["weapon", "shield"]],
	["armour", "Armour", ["head", "body", "legs"]],
	["gear", "Gear", ["pack", "belt", "case"]],
	["goods", "Materials and tools", ["mat", "tool", "valuable", "key", "quest"]],
]
const SERVICE_NAMES := {"tending": "Tend your wounds", "church": "Word of the holy war's two sides",
	"mending": "Mend your armour", "retraining": "Unlearn your talents"}


## Every offer, in trader order.
static func offers(camp: Campaign) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for offer in TradeOffer.all():
		out.append({"offer": offer, "trader": offer.trader, "index": offer.index, "pay": offer.pay, "item": offer.item, "n": offer.n,
			"kind": kind_of(offer.item), "price": offer.price(camp), "left": offer.left(camp.trade), "why": offer.why_not(camp),
			"shut": offer.shut_because(camp)})
	return out


## The offers by kind, in KINDS order, those open to you first in each: [{"kind", "heading",
## "offers"}]. A search keeps only things whose name holds it (any case); kinds with nothing left
## are dropped.
static func by_kind(camp: Campaign, search := "") -> Array[Dictionary]:
	var q := search.strip_edges().to_lower()
	var all := offers(camp).filter(func(o: Dictionary) -> bool:
		return q == "" or ItemDb.display_name(o.item).to_lower().contains(q))
	var out: Array[Dictionary] = []
	for k in KINDS:
		var list: Array = all.filter(func(o: Dictionary) -> bool: return o.kind == k[0])
		var open := list.filter(func(o: Dictionary) -> bool: return o.shut == "")
		var shut := list.filter(func(o: Dictionary) -> bool: return o.shut != "")
		if not list.is_empty():
			out.append({"kind": k[0], "heading": k[1], "offers": open + shut})
	return out


## Which of the Market's kinds an item is.
static func kind_of(item_id: String) -> String:
	var cat := str(ItemDb.def(item_id).get("cat", ""))
	for k in KINDS:
		if cat in k[2]:
			return k[0]
	return "goods"


## Makes an offer: the barter or the purchase. False if it cannot be had now.
static func take(offer: Dictionary, camp: Campaign) -> bool:
	return (offer.offer as TradeOffer).take(camp)


## Every trader's services: [{"trader", "service", "name", "shut"}], shut saying what brings the
## trader who offers it.
static func services(camp: Campaign) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for tid in TraderDb.ORDER:
		for s in TraderDb.services(tid):
			out.append({"trader": tid, "service": str(s), "name": str(SERVICE_NAMES.get(s, s)),
				"shut": "" if camp.trade.is_unlocked(tid, camp) else TradeBook.arrival(tid)})
	return out
