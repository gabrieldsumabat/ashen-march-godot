class_name TradersTab
extends HBoxContainer
## The traders: cards on the left (locked ones show how they come to you), the chosen trader's
## goods in the middle, your stash on the right to sell from (double-click to sell to them).

const UNLOCK_ICON := {"time": "hourglass", "rescue": "chain", "ransom": "coin", "boss": "crown"}

static var chosen := "maud"
var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", 16)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not camp.trade.is_unlocked(chosen, camp):
		chosen = "maud"
	add_child(_cards())
	add_child(_stock())
	add_child(_sell_column())


func _cards() -> Control:
	var col := UiKit.vbox(8)
	col.custom_minimum_size.x = 330
	for tid in TraderDb.ORDER:
		var t := TraderDb.get_trader(tid)
		var open := camp.trade.is_unlocked(tid, camp)
		var colour := Palette.trader(tid) if open else Palette.TEXT_FAINT
		var card := UiKit.panel(Palette.PANEL_HI if tid == chosen else Palette.PANEL, colour if tid == chosen else Palette.BORDER, colour)
		var v := UiKit.vbox(3)
		card.add_child(v)
		var top := UiKit.hbox(6)
		top.add_child(UiKit.label(t.name, 17, colour))
		top.add_child(UiKit.label(t.title, 13, Palette.TEXT_DIM))
		top.add_child(UiKit.spacer())
		if open:
			top.add_child(UiKit.Pips.new(camp.trade.level(tid), 4, colour))
		else:
			top.add_child(Icons.Glyph.new("lock", Palette.COLD, 16))
		v.add_child(top)
		if open:
			v.add_child(UiKit.label(t.blurb, 12, Palette.TEXT_DIM, true))
		else:
			var hint := UiKit.hbox(5)
			hint.add_child(Icons.Glyph.new(UNLOCK_ICON.get(t.unlock.kind, "dot"), Palette.WARN, 16))
			hint.add_child(UiKit.label(camp.trade.unlock_hint(tid), 13, Palette.WARN))
			v.add_child(hint)
		if open:
			var b := Button.new()
			b.flat = true
			b.set_anchors_preset(Control.PRESET_FULL_RECT)
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.pressed.connect(func() -> void:
				chosen = tid
				screen.refresh())
			card.add_child(b)
		col.add_child(card)
	return col


func _stock() -> Control:
	var col := UiKit.vbox(6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := TraderDb.get_trader(chosen)
	col.add_child(UiKit.label("%s sells" % t.name, 18, Palette.trader(chosen)))
	if chosen == "anselm":
		col.add_child(_tending())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(560, 640)
	var list := UiKit.vbox(4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var stock := TraderDb.stock(chosen)
	for i in stock.size():
		list.add_child(_stock_row(i, stock[i]))
	col.add_child(scroll)
	return col


## Brother Anselm tends your wounds, as in the browser version: all of them, for silver by the
## health he mends.
func _tending() -> Control:
	var cost := camp.tending_cost()
	var b := UiKit.button("Have your wounds tended (%d silver)" % cost if cost > 0 else "You are whole", Palette.GOOD if cost > 0 and camp.coin >= cost else Palette.TEXT_FAINT, 14)
	b.disabled = cost <= 0 or camp.coin < cost
	b.pressed.connect(func() -> void:
		if camp.tend_all():
			screen.toast("He works in silence. It hurts, and then it does not.", Palette.GOOD)
			screen.refresh())
	return b


func _stock_row(i: int, e: Array) -> Control:
	var why := camp.trade.why_not_buy(chosen, i, camp)
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var h := UiKit.hbox(10)
	row.add_child(h)
	var art := ItemTile.new(Item.make(e[0], int(e[2])))
	h.add_child(art)
	var v := UiKit.vbox(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.label(ItemDb.display_name(e[0]) + (" ×%d" % int(e[2]) if int(e[2]) > 1 else ""), 15, Palette.TEXT))
	var barter := camp.trade.barter_cost(chosen, i)
	var price := UiKit.hbox(5)
	if barter.is_empty():
		price.add_child(Icons.Glyph.new("coin", Palette.GOLD, 14))
		price.add_child(UiKit.label("%d" % camp.trade.buy_price(chosen, i), 14, Palette.GOLD if camp.coin >= camp.trade.buy_price(chosen, i) else Palette.BAD))
	else:
		price.add_child(Icons.Glyph.new("hand", Palette.WARN, 14))
		var parts := []
		for id in barter:
			parts.append("%d %s" % [int(barter[id]), ItemDb.display_name(id)])
		price.add_child(UiKit.label("Barter: " + ", ".join(parts), 13, Palette.WARN))
	price.add_child(UiKit.label("· %d left today" % camp.trade.stock_left(chosen, i), 12, Palette.TEXT_FAINT))
	v.add_child(price)
	h.add_child(v)
	var need := int(e[1])
	h.add_child(UiKit.Pips.new(need, need, Palette.GOOD if camp.trade.level(chosen) >= need else Palette.BAD))
	var buy := UiKit.button("Buy", Palette.GOOD if why == "" else Palette.BAD, 13)
	buy.disabled = why != ""
	buy.tooltip_text = why
	buy.pressed.connect(func() -> void:
		if camp.trade.buy(chosen, i, camp):
			Sounds.flat(screen, "coin", -6.0)
			screen.toast("Bought %s." % ItemDb.display_name(e[0]), Palette.GOOD)
			Game.save()
		screen.refresh())
	h.add_child(buy)
	if why != "":
		h.add_child(UiKit.label(why, 12, Palette.BAD))
	return row


func _sell_column() -> Control:
	var col := UiKit.vbox(6)
	col.add_child(UiKit.label("Sell to %s: double-click" % TraderDb.get_trader(chosen).name, 15, Palette.trader(chosen)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(10 * 32 + 16, 640)
	var gv := GridView.new().setup(camp.stash, 32)
	gv.wanted = screen.wanted_ids()
	gv.offer_for = func(it: Item) -> String:
		var p := camp.trade.sell_price(chosen, it)
		return "%s pays %d" % [TraderDb.get_trader(chosen).name, p] if p > 0 else "%s won't buy this" % TraderDb.get_trader(chosen).name
	gv.item_activated.connect(func(it: Item, _v: GridView) -> void:
		var paid := camp.trade.sell(chosen, it, camp.stash, camp)
		if paid > 0:
			Sounds.flat(screen, "coin", -6.0)
			screen.toast("Sold %s for %d silver." % [it.display_name(), paid], Palette.GOLD)
			Game.save()
		else:
			screen.toast("%s won't buy that." % TraderDb.get_trader(chosen).name, Palette.BAD)
		screen.refresh())
	gv.item_context.connect(func(it: Item, v: GridView) -> void: screen.item_menu(it, v))
	scroll.add_child(gv)
	col.add_child(scroll)
	return col


## A single item drawn as a tile, for lists.
class ItemTile:
	extends Control
	var item: Item

	func _init(it: Item) -> void:
		item = it
		custom_minimum_size = Vector2(52, 52)
		tooltip_text = " "

	func _draw() -> void:
		ItemArt.draw_item(self, item, Rect2(Vector2.ZERO, size), false, false, true)

	func _make_custom_tooltip(_t: String) -> Object:
		return ItemArt.tooltip(item)
