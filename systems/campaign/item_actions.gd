class_name ItemActions
extends RefCounted
## What you may do with an item in the cellar, from where it lies: in a slot you wear, or in a
## grid (the stash, or what you carry). `list` is what the right-click menu offers, each action with
## its label and why not if it cannot be done now; `run` does one and says what to tell the player.

const TAKE_OFF := "take_off"
const EQUIP := "equip"
const CARRY := "carry"
const STASH := "stash"
const LARDER := "larder"
const SHARPEN := "sharpen"
const EDGES_GOOD := "edges_good"
const SELL := "sell"

const GOOD := "good"
const BAD := "bad"
const DIM := "dim"
const GOLD := "gold"


## [{"id", "label", "why"}], in the order the menu shows them. `slot` is where it is worn, or ""
## when it lies in `from`.
static func list(camp: Campaign, item: Item, from: ItemGrid, slot := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if slot != "":
		out.append(_action(TAKE_OFF, "Take off (to stash)"))
		return out
	if from == null:
		return out
	var fits := Loadout.slot_for(item)
	if fits != "":
		out.append(_action(EQUIP, "Equip", camp.loadout.why_not_equip(item, fits)))
	if from == camp.stash:
		out.append(_action(CARRY, "Carry it (to belt or pack)"))
	else:
		out.append(_action(STASH, "Put in the stash"))
	if camp.portions_for(item) > 0.0:
		out.append(_action(LARDER, "Put in the larder (+%.1f portions)" % camp.portions_for(item)))
	if item.id == "whetstone":
		var edge := camp.dullest_edge()
		if edge:
			out.append(_action(SHARPEN, "Sharpen your %s (edge %d%%)" % [edge.display_name().to_lower(), roundi(edge.condition * 100.0)]))
		else:
			out.append(_action(EDGES_GOOD, "Every edge you own is good", "Nothing needs sharpening"))
	var offer := camp.trade.best_offer(item, camp)
	if not offer.is_empty():
		out.append(_action(SELL, "Sell to %s for %d" % [TraderDb.get_trader(offer.trader).name, offer.price]))
	return out


## Does one action: {"text": what to tell the player ("" for nothing), "tone": GOOD, BAD, DIM or
## GOLD, "sound": the sound it makes ("" for none)}.
static func run(camp: Campaign, item: Item, action: String, from: ItemGrid, slot := "") -> Dictionary:
	match action:
		TAKE_OFF:
			if camp.loadout.item_in(slot) == item:
				camp.loadout.unequip(slot)
				camp.receive(item)
		EQUIP:
			var fits := Loadout.slot_for(item)
			var why := camp.loadout.why_not_equip(item, fits)
			if why != "":
				return _said(why + ".", BAD)
			from.remove(item)
			var old := camp.loadout.equip(item, fits)
			if old:
				camp.receive(old)
		CARRY:
			if from.remove(item) and not camp.loadout.add_carried(item):
				camp.stash.add(item)
				return _said("No room in your belt or pack.", BAD)
		STASH:
			if from.remove(item):
				camp.receive(item)
		LARDER:
			camp.store_food(item, from)
			return _said("The larder holds %d portions." % int(camp.larder), GOOD)
		SHARPEN:
			var res := camp.sharpen(item, from)
			return _said(str(res.text), GOOD if res.ok else DIM, "whet" if res.ok else "")
		SELL:
			var offer := camp.trade.best_offer(item, camp)
			if offer.is_empty():
				return {}
			var paid := camp.trade.sell(offer.trader, item, from, camp)
			return _said("Sold for %d silver." % paid, GOLD, "coin")
	return {}


static func _action(id: String, label: String, why := "") -> Dictionary:
	return {"id": id, "label": label, "why": why}


static func _said(text: String, tone: String, sound := "") -> Dictionary:
	return {"text": text, "tone": tone, "sound": sound}
