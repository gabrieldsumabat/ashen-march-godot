class_name MendingService
extends TraderService
## Osric mends armour at his bench (Mending): each worn piece you have, with the materials it takes.


func _init(s: CampScreen) -> void:
	super(s)
	add_child(UiKit.label("Mending", TextSize.SUBHEAD, Palette.trader("osric")))
	var bench: String = CampWorks.MODULES.bench.name
	if camp.works.level("bench") < Mending.BENCH_LEVEL:
		add_child(UiKit.label("Build %s in the cellar and he will mend your armour, for materials." % bench, TextSize.FINE, Palette.WARN, true))
		return
	var worn := Mending.worn(camp)
	if worn.is_empty():
		add_child(UiKit.label("Your armour is sound.", TextSize.FINE, Palette.TEXT_DIM))
		return
	for it in worn:
		add_child(_mend_row(it))


func _mend_row(it: Item) -> Control:
	var why := Mending.why_not(it, camp)
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var h := UiKit.hbox(UiSpace.ROOMY)
	row.add_child(h)
	h.add_child(ItemTile.new(it))
	var v := UiKit.vbox(UiSpace.TIGHT)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_row := UiKit.hbox(UiSpace.GAP)
	name_row.add_child(UiKit.label(it.display_name(), TextSize.BODY, Palette.TEXT))
	name_row.add_child(UiKit.label("%d%%" % roundi(it.condition * 100.0), TextSize.FINE, Palette.meter(it.condition)))
	v.add_child(name_row)
	var cost := UiKit.hbox(UiSpace.CLOSE)
	cost.add_child(UiKit.label("for", TextSize.FINE, Palette.TEXT_DIM))
	cost.add_child(NeedsView.of_needs(Mending.cost(it), camp.stash.count))
	v.add_child(cost)
	h.add_child(v)
	var b := UiKit.act("Mend", why)
	b.pressed.connect(func() -> void:
		if Mending.mend(it, camp):
			Sounds.flat(screen, "metal_ring", -10.0)
			screen.done("Osric mends your %s." % it.display_name().to_lower(), Palette.GOOD)
		else:
			screen.refresh())
	h.add_child(b)
	return row
