class_name TradersTab
extends VBoxContainer
## The traders, beside your stash as in the browser version: a row of them across the top (locked
## ones say how they come to you), then the chosen one: their level of trade (their work in the
## cellar), what they want, the basic goods they sell for silver, and their barters, each costing
## goods shown as pictures (open ones first). Osric mends armour; Brother Anselm tends wounds. Drag
## anything from your stash or kit onto the trader to sell it for silver, or right-click it for
## the best offer. The search at the top finds a thing among every trader's barters and goods.

const UNLOCK_ICON := {"time": "hourglass", "rescue": "chain", "ransom": "coin", "boss": "crown"}

static var chosen := "maud"
static var search := ""        # kept while the camp redraws
var screen: CampScreen
var camp: Campaign
var _body: VBoxContainer


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", 8)
	if not camp.trade.is_unlocked(chosen, camp):
		chosen = "maud"
	add_child(_search_box())
	add_child(_choices())
	_body = UiKit.vbox(8)
	add_child(_body)
	_fill()


## The chosen trader, or what the search finds among them all.
func _fill() -> void:
	UiKit.clear(_body)
	if search.strip_edges() != "":
		for c in _found():
			_body.add_child(c)
		return
	_body.add_child(_trader())
	if chosen == "anselm":
		_body.add_child(_tending())
		_body.add_child(_church())
	if chosen == "osric":
		_body.add_child(_mending())
	if chosen == "brand":
		_body.add_child(_retraining())
	_body.add_child(SellZone.new(self))
	_body.add_child(_sell_valuables())
	if not TradeBook.silver_goods(chosen).is_empty():
		_body.add_child(_for_silver())
	for e in _stock_entries():
		_body.add_child(e)


func _search_box() -> Control:
	var box := LineEdit.new()
	box.placeholder_text = "Search every trader: what are you looking for?"
	box.clear_button_enabled = true
	box.text = search
	box.add_theme_font_size_override("font_size", 15)
	box.text_changed.connect(func(t: String) -> void:
		search = t
		_fill())
	return box


## Each trader with something by that name: their name (and how they come, if not here yet), then
## their open barters, their goods for silver, and the barters still closed.
func _found() -> Array[Control]:
	var out: Array[Control] = []
	var hits := TradeBook.find(search)
	if hits.is_empty():
		out.append(UiKit.label("No trader has anything called \"%s\"." % search.strip_edges(), 14, Palette.TEXT_DIM, true))
		return out
	for tid in TraderDb.ORDER:
		var open: Array[Control] = []
		var silver: Array[Control] = []
		var closed: Array[Control] = []
		for h in hits:
			if h.trader != tid:
				continue
			if h.kind == "silver":
				silver.append(_silver_good(tid, h.index, TradeBook.silver_goods(tid)[h.index]))
			elif camp.trade.is_unlocked(tid, camp) and TradeBook.is_open(tid, h.index, camp):
				open.append(_stock_row(tid, h.index, TraderDb.stock(tid)[h.index]))
			else:
				closed.append(_stock_row(tid, h.index, TraderDb.stock(tid)[h.index]))
		if open.is_empty() and silver.is_empty() and closed.is_empty():
			continue
		out.append(_found_heading(tid))
		out.append_array(open)
		if not silver.is_empty():
			var flow := HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 8)
			flow.add_theme_constant_override("v_separation", 8)
			for c in silver:
				flow.add_child(c)
			out.append(flow)
		out.append_array(closed)
	return out


func _found_heading(tid: String) -> Control:
	var h := UiKit.hbox(8)
	var here := camp.trade.is_unlocked(tid, camp)
	h.add_child(UiKit.label(TraderDb.get_trader(tid).name, 16, Palette.trader(tid) if here else Palette.TEXT_FAINT))
	if here:
		h.add_child(UiKit.label("trades at level %d" % TradeBook.level(tid, camp), 12, Palette.TEXT_DIM))
	else:
		h.add_child(UiKit.label("Not here yet: " + camp.trade.unlock_hint(tid), 12, Palette.WARN))
	return h


func _choices() -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	for tid in TraderDb.ORDER:
		var t := TraderDb.get_trader(tid)
		var open := camp.trade.is_unlocked(tid, camp)
		var colour := Palette.trader(tid) if open else Palette.TEXT_FAINT
		var b := UiKit.button(t.name, colour if tid == chosen else Palette.BORDER, 14)
		b.add_theme_color_override("font_color", colour)
		b.disabled = not open
		if open:
			b.pressed.connect(func() -> void:
				chosen = tid
				search = ""
				screen.refresh())
		else:
			b.tooltip_text = camp.trade.unlock_hint(tid)
		row.add_child(b)
	return row


func _trader() -> Control:
	var t := TraderDb.get_trader(chosen)
	var colour := Palette.trader(chosen)
	var card := UiKit.panel(Palette.PANEL_HI, colour.darkened(0.3), colour)
	var h := UiKit.hbox(12)
	card.add_child(h)
	var work := str(t.works)
	h.add_child(CampPictures.Picture.new(work, 56))
	var v := UiKit.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var top := UiKit.hbox(8)
	top.add_child(UiKit.label(t.name, 19, colour))
	top.add_child(UiKit.label(t.title, 14, Palette.TEXT_DIM))
	top.add_child(UiKit.spacer())
	var lvl := TradeBook.level(chosen, camp)
	top.add_child(UiKit.label("Trade", 12, Palette.TEXT_DIM))
	top.add_child(UiKit.Pips.new(lvl, TradeBook.MOST_LEVEL, colour))
	v.add_child(top)
	v.add_child(UiKit.label(t.blurb, 13, Palette.TEXT_DIM, true))
	var work_name: String = CampWorks.MODULES[work].name
	if lvl < TradeBook.MOST_LEVEL:
		v.add_child(UiKit.label("Build up %s in the cellar for better barters and new ones." % work_name, 12, Palette.WARN, true))
	else:
		v.add_child(UiKit.label("%s is built up: every barter of %s's is at its best." % [work_name, t.name], 12, colour))
	var wants := UiKit.hbox(6)
	wants.add_child(UiKit.label("Wants", 12, Palette.TEXT_DIM))
	var gifts := []
	for id in t.wants:
		gifts.append([id, 1])
	wants.add_child(NeedsView.of_gifts(gifts))
	v.add_child(wants)
	var locked := []
	for tid in TraderDb.ORDER:
		if not camp.trade.is_unlocked(tid, camp):
			locked.append("%s: %s" % [TraderDb.get_trader(tid).name, camp.trade.unlock_hint(tid)])
	if not locked.is_empty():
		v.add_child(UiKit.label("Not here yet. " + " · ".join(locked), 12, Palette.WARN, true))
	return card


## Open barters first, then those a work or a quest will open.
func _stock_entries() -> Array[Control]:
	var open: Array[Control] = []
	var closed: Array[Control] = []
	var stock := TraderDb.stock(chosen)
	for i in stock.size():
		(open if TradeBook.is_open(chosen, i, camp) else closed).append(_stock_row(chosen, i, stock[i]))
	return open + closed


## Brother Anselm tends your wounds, as in the browser version: all of them, for silver by the
## health he mends.
func _tending() -> Control:
	var cost := camp.tending_cost()
	var b := UiKit.button("Have your wounds tended (%d silver)" % cost if cost > 0 else "You are whole", Palette.GOOD if cost > 0 and camp.coin >= cost else Palette.TEXT_FAINT, 14)
	b.disabled = cost <= 0 or camp.coin < cost
	b.pressed.connect(func() -> void:
		if camp.tend_all():
			screen.toast("He works in silence. It hurts, and then it does not.", Palette.GOOD)
			Game.save()
			screen.refresh())
	return b


## Sergeant Brand drills the habits out of you, for silver by your level: every talent point back.
func _retraining() -> Control:
	var p := camp.progress
	var cost := p.retrain_cost()
	var b := UiKit.button("Be drilled out of your habits (%d silver): every talent point back to spend again" % cost if p.spent() > 0 else "You have no habits for him to drill out yet", Palette.GOLD if p.spent() > 0 and camp.coin >= cost else Palette.BORDER, 13)
	b.disabled = p.spent() == 0 or camp.coin < cost
	b.tooltip_text = "Old habits die hard: the price is %d silver a level." % Progress.RETRAIN_PER_LEVEL
	b.pressed.connect(func() -> void:
		if camp.coin >= cost and p.spent() > 0:
			camp.coin -= cost
			p.retrain()
			screen.toast("A week of drill in a day. Your talents are yours to choose again.", Palette.GOOD)
			Game.save()
		screen.refresh())
	return b

## Brother Anselm has the ear of both sides at the church: where you stand with each and what each
## wants of you, the relics he can carry to either, and the casket (Standing).
func _church() -> Control:
	var v := UiKit.vbox(6)
	v.add_child(UiKit.label("The church", 17, Palette.trader("anselm")))
	v.add_child(UiKit.label("The Order of the White Hart and the Sultan's men both hear him out. He will carry word, and relics, to either.", 12, Palette.TEXT_DIM, true))
	for map_id in MapDb.ORDER:
		var holder := camp.world.church_holder(map_id)
		if holder != "":
			v.add_child(UiKit.label("%s holds the church at %s." % [Wording.sentence(FactionDb.called(holder)), MapDb.get_map(map_id).name], 12, Palette.faction(holder)))
	for side in Standing.SIDES:
		var band := camp.standing.band(side)
		var col := Palette.BAD if band == "hostile" else (Palette.GOOD if band in ["friendly", "sworn"] else Palette.WARN)
		v.add_child(UiKit.label("%s: %s (%d)" % [FactionDb.FACTIONS[side].name, STANDING_SAYS[band], int(camp.standing.score[side])], 14, col))
		v.add_child(UiKit.label(camp.standing.errand_text(side), 12, Palette.TEXT_DIM, true))
	if camp.owned("gilded_casket") > 0:
		v.add_child(_casket_row())
	for it in camp.stash.items() + camp.loadout.all_items():
		if int(it.def().get("relic", 0)) > 0:
			v.add_child(_relic_row(it))
	return v


const STANDING_SAYS := {"hostile": "their men set on you on sight", "wary": "they warn you off", "friendly": "they let you be", "sworn": "they will fight at your side"}


func _relic_row(it: Item) -> Control:
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var h := UiKit.hbox(10)
	row.add_child(h)
	h.add_child(ItemTile.new(it))
	var label := UiKit.label("%s: worth %d with whichever side has it, and half that against the other." % [it.display_name(), int(it.def().relic)], 13, Palette.TEXT, true)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(label)
	for side in Standing.SIDES:
		var b := UiKit.button("To %s" % Standing.name_of(side), Palette.faction(side), 13)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void:
			if camp.send_relic(it, side):
				screen.toast("Brother Anselm takes the %s to %s." % [it.display_name().to_lower(), Standing.name_of(side)], Palette.GOOD)
				Game.save()
			screen.refresh())
		h.add_child(b)
	return row


func _casket_row() -> Control:
	var row := UiKit.panel(Palette.PANEL, Palette.GOLD)
	var v := UiKit.vbox(6)
	row.add_child(v)
	v.add_child(UiKit.label("The Gilded Casket. Whoever has it owes you a great deal, and the other side will not forgive you. Given to the Sultan's men, their errand is done and they go home; given back to the Order, the Sultan's men come on harder.", 13, Palette.TEXT, true))
	var h := UiKit.hbox(10)
	v.add_child(h)
	for side in Standing.SIDES:
		var b := UiKit.button("Give it to %s" % Standing.name_of(side), Palette.faction(side), 14)
		b.pressed.connect(func() -> void:
			if camp.give_casket(side):
				screen.toast("Brother Anselm takes the casket to %s himself." % Standing.name_of(side), Palette.GOLD)
				Game.save()
			screen.refresh())
		h.add_child(b)
	return row


## The basic goods this trader sells for silver, each a picture with its price and a Buy button.
func _for_silver() -> Control:
	var v := UiKit.vbox(6)
	var top := UiKit.hbox(8)
	top.add_child(UiKit.label("For silver", 15, Palette.GOLD))
	top.add_child(UiKit.label("You have %d" % camp.coin, 12, Palette.TEXT_DIM))
	v.add_child(top)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	var goods := TradeBook.silver_goods(chosen)
	for i in goods.size():
		flow.add_child(_silver_good(chosen, i, goods[i]))
	v.add_child(flow)
	return v


func _silver_good(tid: String, i: int, e: Dictionary) -> Control:
	var why := camp.trade.why_not_buy_for_silver(tid, i, camp)
	var price := TradeBook.silver_price(tid, i, camp)
	var card := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var h := UiKit.hbox(8)
	card.add_child(h)
	h.add_child(ItemTile.new(Item.make(e.item, int(e.n))))
	var v := UiKit.vbox(2)
	v.add_child(NeedsView.of_silver(price, camp.coin))
	v.add_child(UiKit.label("%d left" % camp.trade.silver_left(tid, i), 11, Palette.TEXT_FAINT))
	h.add_child(v)
	var b := UiKit.button("Buy", Palette.GOLD if why == "" else Palette.BORDER, 13)
	b.disabled = why != ""
	b.tooltip_text = why if why != "" else "%s for %d silver" % [ItemDb.display_name(e.item), price]
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void:
		if camp.trade.buy_for_silver(tid, i, camp):
			Sounds.flat(screen, "coin", -6.0)
			screen.toast("Bought %s for %d silver." % [ItemDb.display_name(e.item), price], Palette.GOLD)
			Game.save()
		screen.refresh())
	h.add_child(b)
	return card


## Osric mends armour at his bench (Mending): each worn piece you have, with the materials it takes.
func _mending() -> Control:
	var v := UiKit.vbox(6)
	v.add_child(UiKit.label("Mending", 17, Palette.trader("osric")))
	var bench: String = CampWorks.MODULES.bench.name
	if camp.works.level("bench") < Mending.BENCH_LEVEL:
		v.add_child(UiKit.label("Build %s in the cellar and he will mend your armour, for materials." % bench, 12, Palette.WARN, true))
		return v
	var worn := Mending.worn(camp)
	if worn.is_empty():
		v.add_child(UiKit.label("Your armour is sound.", 12, Palette.TEXT_DIM))
		return v
	for it in worn:
		v.add_child(_mend_row(it))
	return v


func _mend_row(it: Item) -> Control:
	var why := Mending.why_not(it, camp)
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var h := UiKit.hbox(10)
	row.add_child(h)
	h.add_child(ItemTile.new(it))
	var v := UiKit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_row := UiKit.hbox(8)
	name_row.add_child(UiKit.label(it.display_name(), 15, Palette.TEXT))
	name_row.add_child(UiKit.label("%d%%" % roundi(it.condition * 100.0), 12, Palette.meter(it.condition)))
	v.add_child(name_row)
	var cost := UiKit.hbox(6)
	cost.add_child(UiKit.label("for", 12, Palette.TEXT_DIM))
	cost.add_child(NeedsView.of_needs(Mending.cost(it), camp.stash.count))
	v.add_child(cost)
	h.add_child(v)
	var b := UiKit.button("Mend", Palette.GOOD if why == "" else Palette.BORDER, 13)
	b.disabled = why != ""
	b.tooltip_text = why
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void:
		if Mending.mend(it, camp):
			Sounds.flat(screen, "metal_ring", -10.0)
			screen.toast("Osric mends your %s." % it.display_name().to_lower(), Palette.GOOD)
			Game.save()
		screen.refresh())
	h.add_child(b)
	return row


## The browser version's "Sell all valuables, each to whoever pays most": never food, tools,
## building stuff or arms, nor anything a quest asks for.
func _sell_valuables() -> Control:
	var worth := camp.valuables_worth()
	var n := int(worth.count)
	var b := UiKit.button("Sell all valuables, each to whoever pays most (%d for %d silver)" % [n, int(worth.silver)] if n > 0 else "No valuables to sell", Palette.GOLD if n > 0 else Palette.BORDER, 13)
	b.disabled = n == 0
	b.tooltip_text = "Rings, cups, relics and the like. Never food, tools, building stuff or arms, nor anything a quest asks for or a trader here barters for."
	b.pressed.connect(func() -> void:
		var res := camp.sell_valuables()
		Sounds.flat(screen, "coin", -6.0)
		screen.toast("Sold %d valuables for %d silver." % [int(res.sold), int(res.silver)], Palette.GOLD)
		Game.save()
		screen.refresh())
	return b


## Sells what was dropped on the trader: from the grid it was dragged out of.
func sell(it: Item, from: ItemGrid) -> void:
	var name: String = TraderDb.get_trader(chosen).name
	var paid := camp.trade.sell(chosen, it, from, camp)
	if paid > 0:
		Sounds.flat(screen, "coin", -6.0)
		screen.toast("Sold %s to %s for %d silver." % [it.display_name(), name, paid], Palette.GOLD)
		Game.save()
	else:
		screen.toast("%s won't buy that." % name, Palette.BAD)
	screen.refresh()


func _stock_row(tid: String, i: int, e: Dictionary) -> Control:
	var open := TradeBook.is_open(tid, i, camp) and camp.trade.is_unlocked(tid, camp)
	var why := camp.trade.why_not_buy(tid, i, camp)
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	if not open:
		row.modulate.a = 0.6
	var h := UiKit.hbox(10)
	row.add_child(h)
	h.add_child(ItemTile.new(Item.make(e.item, int(e.n))))
	var v := UiKit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_row := UiKit.hbox(8)
	name_row.add_child(UiKit.label(ItemDb.display_name(e.item) + (" ×%d" % int(e.n) if int(e.n) > 1 else ""), 15, Palette.TEXT))
	if open:
		name_row.add_child(UiKit.label("%d left today" % camp.trade.stock_left(tid, i), 12, Palette.TEXT_FAINT))
	v.add_child(name_row)
	var cost := UiKit.hbox(6)
	cost.add_child(UiKit.label("for", 12, Palette.TEXT_DIM))
	cost.add_child(NeedsView.of_needs(TradeBook.cost(tid, i, camp), camp.stash.count))
	v.add_child(cost)
	var because := TradeBook.closed_because(tid, i, camp)
	if because != "":
		v.add_child(UiKit.label(because, 12, Palette.COLD))
	h.add_child(v)
	var buy := UiKit.button("Barter", Palette.GOOD if why == "" else Palette.BORDER, 13)
	buy.disabled = why != ""
	buy.tooltip_text = why
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.pressed.connect(func() -> void:
		if camp.trade.buy(tid, i, camp):
			Sounds.flat(screen, "cloth", -6.0)
			screen.toast("Bartered for %s." % ItemDb.display_name(e.item), Palette.GOOD)
			Game.save()
		screen.refresh())
	h.add_child(buy)
	return row


## A single item drawn as a tile, for lists.
class ItemTile:
	extends Control
	var item: Item

	func _init(it: Item) -> void:
		item = it
		custom_minimum_size = Vector2(48, 48)
		tooltip_text = " "

	func _draw() -> void:
		ItemArt.draw_item(self, item, Rect2(Vector2.ZERO, size), false, false, true)

	func _make_custom_tooltip(_t: String) -> Object:
		return ItemArt.tooltip(item)


## Where you drop things to sell them to the trader (the browser version's "Drag things here").
class SellZone:
	extends PanelContainer
	var tab: TradersTab
	var _over := false
	var _label: Label

	func _init(t: TradersTab) -> void:
		tab = t
		custom_minimum_size.y = 46
		_label = UiKit.label("Drag things here to sell them to %s" % TraderDb.get_trader(TradersTab.chosen).name, 14, Palette.TEXT_DIM)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(_label)
		_style()

	func _style() -> void:
		var sb := UiKit.panel_style(Palette.PANEL if not _over else Palette.PANEL_HI, Palette.GOLD if _over else Palette.BORDER)
		sb.set_border_width_all(1 if not _over else 2)
		add_theme_stylebox_override("panel", sb)

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		var ok: bool = data is Dictionary and data.get("item") is Item and data.get("source") is GridView
		if ok:
			var p := tab.camp.trade.sell_price(TradersTab.chosen, data.item)
			_label.text = "%s pays %d" % [TraderDb.get_trader(TradersTab.chosen).name, p] if p > 0 else "%s won't buy this" % TraderDb.get_trader(TradersTab.chosen).name
		if ok != _over:
			_over = ok
			_style()
		return ok

	func _drop_data(_at: Vector2, data: Variant) -> void:
		tab.sell(data.item, (data.source as GridView).grid)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
			_over = false
			_label.text = "Drag things here to sell them to %s" % TraderDb.get_trader(TradersTab.chosen).name
			_style()
