class_name BuildTab
extends VBoxContainer
## What you build at the camp from what you bring back. First the cart, stage by stage, each saying
## the deeper place it opens (MapDb "opens_with_cart"). Then the cellar's works, each with its picture, what its next level does, and
## the materials it needs as pictures (how many handed over of how many: green when all are in,
## amber when the stash has some to give, red when not). Hand materials over as you find them; the
## level is built once all are in. Each work is also a trader's level of trade, and its next level
## says what it opens at the Market. Below, what can be made at the works you have.

const PICTURE := 64.0

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", UiSpace.GAP)
	add_child(_heading("The cart", "Built in stages from the stash. Each stage opens a deeper place to raid, with richer pickings."))
	add_child(_cart())
	add_child(_heading("Works", "Hand over materials as you find them; a level is built once all are in. Each work raises a trader's barters."))
	for id in CampWorks.ORDER:
		add_child(_work(id))
	add_child(_heading("Make", "At the works you have built, from what is in the stash."))
	for r in CampWorks.RECIPES:
		add_child(_recipe(r))


func _heading(title: String, sub: String) -> Control:
	var v := UiKit.vbox(UiSpace.FLUSH)
	v.add_child(UiKit.label(title, TextSize.SECTION, Palette.EMBER))
	v.add_child(UiKit.label(sub, TextSize.FINE, Palette.TEXT_FAINT, true))
	return v


func _work(id: String) -> Control:
	var def: Dictionary = CampWorks.MODULES[id]
	var lvl := camp.works.level(id)
	var total: int = def.levels.size()
	var next := camp.works.next_level(id)
	var giving := camp.works.could_give(id, camp)
	var stripe := Palette.GOOD if lvl == total else (Palette.WARN if giving > 0 else Palette.BORDER)
	var card := UiKit.panel(Palette.PANEL, Palette.BORDER, stripe)
	var h := UiKit.hbox(UiSpace.WIDE)
	card.add_child(h)
	h.add_child(CampPictures.Picture.new(id, PICTURE))
	var v := UiKit.vbox(UiSpace.TIGHT)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var top := UiKit.hbox(UiSpace.ROOMY)
	top.add_child(UiKit.label(def.name, TextSize.SUBHEAD, Palette.TEXT))
	top.add_child(UiKit.Pips.new(lvl, total, Palette.GOOD))
	var trader := _trader_of(id)
	if trader != "":
		top.add_child(UiKit.label("%s trades at level %d" % [TraderDb.get_trader(trader).name, TradeBook.level(trader, camp)], TextSize.FINE, Palette.trader(trader)))
	top.add_child(UiKit.spacer())
	v.add_child(top)
	for i in lvl:
		v.add_child(UiKit.label("✓ " + def.levels[i].text, TextSize.SMALL, Palette.GOOD, true))
	if next.is_empty():
		return card
	v.add_child(UiKit.label(("Next: " if lvl > 0 else "") + next.text, TextSize.SMALL, Palette.TEXT_DIM, true))
	var opens := _opens_at_market(id)
	if opens != "":
		v.add_child(UiKit.label(opens, TextSize.FINE, Palette.GOLD, true))
	var row := UiKit.hbox(UiSpace.ROOMY)
	var works := camp.works
	var needs := NeedsView.of_needs(next.need, camp.stash.count, next.get("tool", []), func(item_id: String) -> int: return works.handed(id, item_id))
	needs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(needs)
	var b := UiKit.button("Hand over (%d)" % giving if giving > 0 else "Nothing to hand over", Palette.GOOD if giving > 0 else Palette.BORDER, TextSize.SMALL)
	b.disabled = giving == 0
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void:
		var res := camp.works.give(id, camp)
		if res.built:
			screen.toast("%s %s." % [def.name, "built" if lvl == 0 else "improved"], Palette.GOOD)
		else:
			screen.toast("%d handed over to %s. %s" % [int(res.given), def.name, camp.works.why_not_build(id, camp)], Palette.TEXT_DIM)
		Sounds.flat(screen, "cloth", -8.0)
		Game.save()
		screen.refresh())
	row.add_child(b)
	v.add_child(row)
	return card


## The trader whose level of trade this work is, or "".
static func _trader_of(work_id: String) -> String:
	for tid in TraderDb.ORDER:
		if str(TraderDb.get_trader(tid).get("works", "")) == work_id:
			return tid
	return ""


func _recipe(r: Dictionary) -> Control:
	var why := camp.works.why_not_craft(r, camp)
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var h := UiKit.hbox(UiSpace.ROOMY)
	row.add_child(h)
	h.add_child(ItemTile.new(Item.make(r.out, int(r.n))))
	var v := UiKit.vbox(UiSpace.TIGHT)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.label(ItemDb.display_name(r.out) + (" ×%d" % int(r.n) if int(r.n) > 1 else ""), TextSize.BODY, Palette.TEXT))
	v.add_child(NeedsView.of_needs(r.need, camp.stash.count, r.get("tool", [])))
	if camp.works.level(r.module) < int(r.level):
		v.add_child(UiKit.label(why, TextSize.FINE, Palette.COLD))
	h.add_child(v)
	var b := UiKit.act("Make", why)
	b.pressed.connect(func() -> void:
		if camp.works.craft(r, camp):
			screen.toast("Made %s." % ItemDb.display_name(r.out), Palette.GOOD)
			Game.save()
		screen.refresh())
	h.add_child(b)
	return row


## The cart's stages: those built, the next with what it needs and its button, and what each opens.
func _cart() -> Control:
	var p := UiKit.panel(Palette.PANEL_HI, Palette.BORDER)
	var v := UiKit.vbox(UiSpace.CLOSE)
	p.add_child(v)
	for i in Journey.CART_STAGES.size():
		var built := i < camp.journey.cart_stage
		var next := i == camp.journey.cart_stage
		var col := Palette.GOOD if built else (Palette.WARN if next else Palette.TEXT_FAINT)
		var row := UiKit.hbox(UiSpace.GAP)
		row.add_child(Icons.Glyph.new("check" if built else "wheel", col, 20))
		row.add_child(UiKit.label("The %s" % str(Journey.CART_STAGES[i].name).to_lower(), TextSize.BODY, col))
		var opens := MapDb.opened_by_cart(i).map(func(id: String) -> String: return str(MapDb.get_map(id).name))
		if not opens.is_empty():
			row.add_child(UiKit.label("opens " + ", ".join(opens), TextSize.SMALL, Palette.GOLD if not built else Palette.TEXT_DIM))
		v.add_child(row)
	var stage := camp.journey.next_stage()
	if stage.is_empty():
		v.add_child(UiKit.label("The cart is built.", TextSize.COMPACT, Palette.GOOD))
		return p
	var build := UiKit.hbox(UiSpace.ROOMY)
	var needs := NeedsView.of_needs(stage.need, camp.stash.count)
	needs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build.add_child(needs)
	var b := UiKit.act("Build the %s" % str(stage.name).to_lower(), camp.journey.why_not_build(camp), Palette.GOOD, TextSize.COMPACT)
	b.pressed.connect(func() -> void:
		if camp.journey.build_next(camp):
			screen.toast("The cart's %s is built." % str(stage.name).to_lower(), Palette.GOOD)
			Game.save()
		screen.refresh())
	build.add_child(b)
	v.add_child(build)
	return p


## What a work's next level opens at the Market: its trader's barters that open at that level.
func _opens_at_market(work_id: String) -> String:
	var trader := _trader_of(work_id)
	if trader == "":
		return ""
	var next_trade := TradeBook.level(trader, camp) + 1
	var stock := TraderDb.stock(trader)
	var names: Array[String] = []
	for e in stock:
		if int(e.level) == next_trade and not e.has("quest"):
			names.append(ItemDb.display_name(str(e.item)))
	return "" if names.is_empty() else "Opens at the Market: %s." % ", ".join(names)
