class_name WorksTab
extends HBoxContainer
## The cellar's works on the left (level pips, what the next level does and needs, each need
## green if you have it and red if not), and what can be made on the right.

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", 24)
	add_child(_works())
	add_child(_recipes())


func _works() -> Control:
	var col := UiKit.vbox(8)
	col.custom_minimum_size.x = 720
	col.add_child(UiKit.label("The cellar", 20, Palette.EMBER))
	for id in CampWorks.ORDER:
		var def: Dictionary = CampWorks.MODULES[id]
		var lvl := camp.works.level(id)
		var total: int = def.levels.size()
		var why := camp.works.why_not_build(id, camp)
		var stripe := Palette.GOOD if lvl == total else (Palette.WARN if why == "" else Palette.BORDER)
		var card := UiKit.panel(Palette.PANEL, Palette.BORDER, stripe)
		var v := UiKit.vbox(4)
		card.add_child(v)
		var top := UiKit.hbox(8)
		top.add_child(UiKit.label(def.name, 17, Palette.TEXT))
		top.add_child(UiKit.Pips.new(lvl, total, Palette.GOOD))
		top.add_child(UiKit.spacer())
		v.add_child(top)
		for i in lvl:
			v.add_child(UiKit.label("✓ " + def.levels[i].text, 13, Palette.GOOD, true))
		var next := camp.works.next_level(id)
		if next.is_empty():
			col.add_child(card)
			continue
		v.add_child(UiKit.label(next.text, 13, Palette.TEXT_DIM, true))
		v.add_child(_needs_row(next.need, next.get("tool", [])))
		var b := UiKit.button("Build" if lvl == 0 else "Improve", Palette.GOOD if why == "" else Palette.BAD, 13)
		b.disabled = why != ""
		b.tooltip_text = why
		b.pressed.connect(func() -> void:
			if camp.works.build(id, camp):
				screen.toast("%s %s." % [def.name, "built" if lvl == 0 else "improved"], Palette.GOOD)
				Game.save()
			screen.refresh())
		top.add_child(b)
		col.add_child(card)
	return col


func _recipes() -> Control:
	var col := UiKit.vbox(6)
	col.custom_minimum_size.x = 520
	col.add_child(UiKit.label("Make", 20, Palette.EMBER))
	for r in CampWorks.RECIPES:
		var why := camp.works.why_not_craft(r, camp)
		var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
		var h := UiKit.hbox(10)
		row.add_child(h)
		h.add_child(TradersTab.ItemTile.new(Item.make(r.out, int(r.n))))
		var v := UiKit.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UiKit.label(ItemDb.display_name(r.out), 15, Palette.TEXT))
		v.add_child(_needs_row(r.need, r.get("tool", [])))
		h.add_child(v)
		var b := UiKit.button("Make", Palette.GOOD if why == "" else Palette.BAD, 13)
		b.disabled = why != ""
		b.tooltip_text = why
		b.pressed.connect(func() -> void:
			if camp.works.craft(r, camp):
				screen.toast("Made %s." % ItemDb.display_name(r.out), Palette.GOOD)
				Game.save()
			screen.refresh())
		h.add_child(b)
		if camp.works.level(r.module) < int(r.level):
			v.add_child(UiKit.label(why, 12, Palette.COLD))
		col.add_child(row)
	return col


## Each need as "name have/need", green when there is enough, red when not; tools in blue.
func _needs_row(need: Dictionary, tools: Array) -> Control:
	var h := UiKit.hbox(12)
	for id in need:
		var have := camp.stash.count(id)
		var n := int(need[id])
		h.add_child(UiKit.label("%s %d/%d" % [ItemDb.display_name(id), have, n], 13, Palette.GOOD if have >= n else Palette.BAD))
	for t in tools:
		var has := camp.stash.count(t) > 0
		h.add_child(UiKit.label("tool: %s" % ItemDb.display_name(t), 13, Palette.COLD if has else Palette.BAD))
	return h
