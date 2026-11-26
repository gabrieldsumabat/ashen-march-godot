class_name WorksTab
extends VBoxContainer
## The cellar: the works you have built in it and what each would take next (every need green
## when the stash holds enough of it, red when not, tools in blue), and below, what can be made
## at the works you have.

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", 8)
	add_child(_heading("Works", "Built from what is in the stash. Each one changes life in the cellar."))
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
	var why := camp.works.why_not_build(id, camp)
	var next := camp.works.next_level(id)
	var stripe := Palette.GOOD if lvl == total else (Palette.WARN if why == "" else Palette.BORDER)
	var card := UiKit.panel(Palette.PANEL, Palette.BORDER, stripe)
	var v := UiKit.vbox(3)
	card.add_child(v)
	var top := UiKit.hbox(10)
	top.add_child(UiKit.label(def.name, 16, Palette.TEXT))
	top.add_child(UiKit.label(_level_text(lvl, total), 12, Palette.GOOD if lvl > 0 else Palette.TEXT_FAINT))
	top.add_child(UiKit.spacer())
	if not next.is_empty():
		var b := UiKit.button("Build" if lvl == 0 else "Improve", Palette.GOOD if why == "" else Palette.BORDER, 13)
		b.disabled = why != ""
		b.tooltip_text = why
		b.pressed.connect(func() -> void:
			if camp.works.build(id, camp):
				screen.toast("%s %s." % [def.name, "built" if lvl == 0 else "improved"], Palette.GOOD)
				Game.save()
			screen.refresh())
		top.add_child(b)
	v.add_child(top)
	for i in lvl:
		v.add_child(UiKit.label("✓ " + def.levels[i].text, 13, Palette.GOOD, true))
	if not next.is_empty():
		v.add_child(UiKit.label(("Next: " if lvl > 0 else "") + next.text, 13, Palette.TEXT_DIM, true))
		v.add_child(_needs(next.need, next.get("tool", [])))
	return card


static func _level_text(lvl: int, total: int) -> String:
	if lvl == 0:
		return "not built"
	if total == 1:
		return "built"
	return "level %d of %d" % [lvl, total]


func _recipe(r: Dictionary) -> Control:
	var why := camp.works.why_not_craft(r, camp)
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var h := UiKit.hbox(10)
	row.add_child(h)
	h.add_child(TradersTab.ItemTile.new(Item.make(r.out, int(r.n))))
	var v := UiKit.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.label(ItemDb.display_name(r.out) + (" ×%d" % int(r.n) if int(r.n) > 1 else ""), 15, Palette.TEXT))
	v.add_child(_needs(r.need, r.get("tool", [])))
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


## Each need as "name have/need", green when there is enough, red when not; tools in blue. They
## wrap onto a second line rather than run off the side.
func _needs(need: Dictionary, tools: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 2)
	for id in need:
		var have := camp.stash.count(id)
		var n := int(need[id])
		flow.add_child(UiKit.label("%s %d/%d" % [ItemDb.display_name(id), have, n], 13, Palette.GOOD if have >= n else Palette.BAD))
	for t in tools:
		var has := camp.stash.count(t) > 0
		flow.add_child(UiKit.label("tool: %s" % ItemDb.display_name(t), 13, Palette.COLD if has else Palette.BAD))
	return flow
