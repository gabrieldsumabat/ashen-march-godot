class_name WorksTab
extends VBoxContainer
## The cellar: the works you have built in it, each with its picture, what its next level does, and
## the materials it needs as pictures (how many handed over of how many: green when all are in,
## amber when the stash has some to give, red when not). Hand materials over as you find them; the
## level is built once all are in. Each work is also a trader's level of trade. Below, what can be
## made at the works you have.

const PICTURE := 64.0

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", 8)
	add_child(_heading("Works", "Hand over materials as you find them; a level is built once all are in. Each work raises a trader's barters."))
	for id in CampWorks.ORDER:
		add_child(_work(id))
	add_child(_heading("Make", "At the works you have built, from what is in the stash."))
	for r in CampWorks.RECIPES:
		add_child(_recipe(r))


func _heading(title: String, sub: String) -> Control:
	var v := UiKit.vbox(0)
	v.add_child(UiKit.label(title, 19, Palette.EMBER))
	v.add_child(UiKit.label(sub, 12, Palette.TEXT_FAINT, true))
	return v


func _work(id: String) -> Control:
	var def: Dictionary = CampWorks.MODULES[id]
	var lvl := camp.works.level(id)
	var total: int = def.levels.size()
	var next := camp.works.next_level(id)
	var giving := camp.works.could_give(id, camp)
	var stripe := Palette.GOOD if lvl == total else (Palette.WARN if giving > 0 else Palette.BORDER)
	var card := UiKit.panel(Palette.PANEL, Palette.BORDER, stripe)
	var h := UiKit.hbox(12)
	card.add_child(h)
	h.add_child(CampPictures.Picture.new(id, PICTURE))
	var v := UiKit.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var top := UiKit.hbox(10)
	top.add_child(UiKit.label(def.name, 17, Palette.TEXT))
	top.add_child(UiKit.Pips.new(lvl, total, Palette.GOOD))
	var trader := _trader_of(id)
	if trader != "":
		top.add_child(UiKit.label("%s trades at level %d" % [TraderDb.get_trader(trader).name, TradeBook.level(trader, camp)], 12, Palette.trader(trader)))
	top.add_child(UiKit.spacer())
	v.add_child(top)
	for i in lvl:
		v.add_child(UiKit.label("✓ " + def.levels[i].text, 13, Palette.GOOD, true))
	if next.is_empty():
		return card
	v.add_child(UiKit.label(("Next: " if lvl > 0 else "") + next.text, 13, Palette.TEXT_DIM, true))
	var row := UiKit.hbox(10)
	var works := camp.works
	var needs := NeedsView.of_needs(next.need, camp.stash.count, next.get("tool", []), func(item_id: String) -> int: return works.handed(id, item_id))
	needs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(needs)
	var b := UiKit.button("Hand over (%d)" % giving if giving > 0 else "Nothing to hand over", Palette.GOOD if giving > 0 else Palette.BORDER, 13)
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
	var h := UiKit.hbox(10)
	row.add_child(h)
	h.add_child(TradersTab.ItemTile.new(Item.make(r.out, int(r.n))))
	var v := UiKit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.label(ItemDb.display_name(r.out) + (" ×%d" % int(r.n) if int(r.n) > 1 else ""), 15, Palette.TEXT))
	v.add_child(NeedsView.of_needs(r.need, camp.stash.count, r.get("tool", [])))
	if camp.works.level(r.module) < int(r.level):
		v.add_child(UiKit.label(why, 12, Palette.COLD))
	h.add_child(v)
	var b := UiKit.button("Make", Palette.GOOD if why == "" else Palette.BORDER, 13)
	b.disabled = why != ""
	b.tooltip_text = why
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void:
		if camp.works.craft(r, camp):
			screen.toast("Made %s." % ItemDb.display_name(r.out), Palette.GOOD)
			Game.save()
		screen.refresh())
	h.add_child(b)
	return row
