class_name MarketTab
extends VBoxContainer
## Everything for sale, from every trader, in one list grouped by kind (Market): what each costs,
## how many are left today, and, when it is shut to you, what opens it, said as what to do. Who
## sells it is only a note. Drop anything on the sell box and it goes to whoever pays most; the
## traders' services come last, shut the same way until their trader is here.

static var search := ""   # kept while the camp redraws

var screen: CampScreen
var camp: Campaign
var _body: VBoxContainer


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", UiSpace.GAP)
	add_child(_search_box())
	add_child(SellZone.new(self))
	add_child(_sell_valuables())
	_body = UiKit.vbox(UiSpace.GAP)
	add_child(_body)
	_fill()


func _fill() -> void:
	UiKit.clear(_body)
	var groups := Market.by_kind(camp, search)
	if groups.is_empty():
		_body.add_child(UiKit.label("Nobody sells anything by that name.", TextSize.SMALL, Palette.TEXT_FAINT))
	for group in groups:
		_body.add_child(UiKit.label(group.heading, TextSize.SUBHEAD, Palette.EMBER))
		var shut: Array = group.offers.filter(func(o: Dictionary) -> bool: return o.shut != "")
		for o in group.offers:
			if o.shut == "":
				_body.add_child(_offer(o))
		if not shut.is_empty():
			_body.add_child(UiKit.label("Not yet", TextSize.FINE, Palette.TEXT_FAINT))
			for o in shut:
				_body.add_child(_shut_offer(o))
	if search.strip_edges() == "":
		_body.add_child(UiKit.heading("Services", TextSize.SUBHEAD))
		for sv in Market.services(camp):
			_body.add_child(TraderService.make(sv.service, screen) if sv.shut == "" else _shut_service(sv))


func _search_box() -> Control:
	var box := LineEdit.new()
	box.placeholder_text = "What are you looking for?"
	box.clear_button_enabled = true
	box.text = search
	box.add_theme_font_size_override("font_size", TextSize.BODY)
	box.text_changed.connect(func(t: String) -> void:
		search = t
		_fill())
	return box


## One thing for sale: its picture, how many, what it costs and what you have of it, who sells it,
## and the button.
func _offer(o: Dictionary) -> Control:
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var h := UiKit.hbox(UiSpace.ROOMY)
	row.add_child(h)
	h.add_child(ItemTile.new(Item.make(o.item, int(o.n))))
	var v := UiKit.vbox(UiSpace.TIGHT)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := UiKit.hbox(UiSpace.GAP)
	top.add_child(UiKit.label(ItemDb.display_name(o.item) + (" ×%d" % int(o.n) if int(o.n) > 1 else ""), TextSize.BODY, Palette.TEXT))
	top.add_child(UiKit.label("%d left today" % int(o.left), TextSize.FINE, Palette.TEXT_FAINT))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.label(TraderDb.get_trader(o.trader).name, TextSize.FINE, Palette.trader(o.trader)))
	top.add_child(TraderFace.make(o.trader, 26))
	v.add_child(top)
	if o.pay == "barter":
		var cost := UiKit.hbox(UiSpace.CLOSE)
		cost.add_child(UiKit.label("for", TextSize.FINE, Palette.TEXT_DIM))
		cost.add_child(NeedsView.of_needs(o.price, camp.stash.count))
		v.add_child(cost)
	else:
		v.add_child(NeedsView.of_silver(int(o.price), camp.coin))
	h.add_child(v)
	var b := UiKit.act("Barter" if o.pay == "barter" else "Buy", o.why, Palette.GOOD if o.pay == "barter" else Palette.GOLD)
	b.pressed.connect(func() -> void: _take(o))
	h.add_child(b)
	return row


## A thing not open to you yet, quieter and smaller: its picture and name, who sells it, and on a
## line of its own what opens it.
func _shut_offer(o: Dictionary) -> Control:
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	row.modulate.a = 0.75
	var h := UiKit.hbox(UiSpace.WIDE)
	row.add_child(h)
	var tile := ItemTile.new(Item.make(o.item, int(o.n)))
	tile.custom_minimum_size = Vector2(36, 36)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(tile)
	var v := UiKit.vbox(UiSpace.TIGHT)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := UiKit.hbox(UiSpace.GAP)
	top.add_child(UiKit.label(ItemDb.display_name(o.item) + (" ×%d" % int(o.n) if int(o.n) > 1 else ""), TextSize.COMPACT, Palette.TEXT_DIM))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.label(TraderDb.get_trader(o.trader).name, TextSize.FINE, Palette.trader(o.trader).darkened(0.3)))
	top.add_child(TraderFace.make(o.trader, 22))
	v.add_child(top)
	var why := UiKit.hbox(UiSpace.CLOSE)
	why.add_child(Icons.Glyph.new("lock", Palette.COLD, 13))
	why.add_child(UiKit.label(o.shut, TextSize.SMALL, Palette.COLD, true))
	v.add_child(why)
	h.add_child(v)
	return row


func _take(o: Dictionary) -> void:
	if Market.take(o, camp):
		Sounds.flat(screen, "coin" if o.pay == "silver" else "cloth", -6.0)
		var what := ItemDb.display_name(o.item)
		var done := "Bought %s for %d silver." % [what, int(o.price)] if o.pay == "silver" else "Bartered for %s." % what
		var word := Talk.trade(o.trader, "buy", camp.day + int(o.index))
		screen.toast("%s  %s: “%s”" % [done, TraderDb.get_trader(o.trader).name, word[1]], Palette.GOLD)
		Game.save()
	screen.refresh()


func _shut_service(sv: Dictionary) -> Control:
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	row.modulate.a = 0.65
	var h := UiKit.hbox(UiSpace.GAP)
	row.add_child(h)
	h.add_child(Icons.Glyph.new("lock", Palette.COLD, 16))
	var t := UiKit.label(sv.name, TextSize.BODY, Palette.TEXT_DIM)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(UiKit.label(sv.shut, TextSize.SMALL, Palette.COLD))
	return row


## The browser version's "Sell all valuables, each to whoever pays most": never food, tools,
## building stuff or arms, nor anything a quest asks for or a barter open now takes.
func _sell_valuables() -> Control:
	var worth := camp.valuables_worth()
	var n := int(worth.count)
	var b := UiKit.button("Sell all valuables, each to whoever pays most (%d for %d silver)" % [n, int(worth.silver)] if n > 0 else "No valuables to sell", Palette.GOLD if n > 0 else Palette.BORDER, TextSize.SMALL)
	b.disabled = n == 0
	b.tooltip_text = "Rings, cups, relics and the like. Never food, tools, building stuff or arms, nor anything a quest asks for or a barter takes."
	b.pressed.connect(func() -> void:
		var res := camp.sell_valuables()
		Sounds.flat(screen, "coin", -6.0)
		screen.toast("Sold %d valuables for %d silver." % [int(res.sold), int(res.silver)], Palette.GOLD)
		Game.save()
		screen.refresh())
	return b


## Sells what was dropped on the sell box, from the grid it was dragged out of, to whoever pays most.
func sell(it: Item, from: ItemGrid) -> void:
	var offer := camp.trade.best_offer(it, camp)
	var paid := 0 if offer.is_empty() else camp.trade.sell(offer.trader, it, from, camp)
	if paid > 0:
		Sounds.flat(screen, "coin", -6.0)
		var word := Talk.trade(offer.trader, "sell", paid)
		screen.toast("Sold %s to %s for %d silver.  “%s”" % [it.display_name(), TraderDb.get_trader(offer.trader).name, paid, word[1]], Palette.GOLD)
		Game.save()
	else:
		screen.toast("Nobody here will buy that.", Palette.BAD)
	screen.refresh()


## Where you drop things to sell them (the browser version's "Drag things here"): to whoever pays most.
class SellZone:
	extends PanelContainer
	const RESTING := "Drag things here to sell them to whoever pays most"
	var tab: MarketTab
	var _over := false
	var _label: Label

	func _init(t: MarketTab) -> void:
		tab = t
		custom_minimum_size.y = 46
		_label = UiKit.label(RESTING, TextSize.COMPACT, Palette.TEXT_DIM)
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
			_label.text = tab.screen.offer_text(data.item)
		if ok != _over:
			_over = ok
			_style()
		return ok

	func _drop_data(_at: Vector2, data: Variant) -> void:
		tab.sell(data.item, (data.source as GridView).grid)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
			_over = false
			_label.text = RESTING
			_style()
