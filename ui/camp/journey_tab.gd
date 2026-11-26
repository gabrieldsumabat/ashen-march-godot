class_name JourneyTab
extends HBoxContainer
## What the long road south needs, each line green when met and red when short, the cart's
## stages, and the people you are taking.

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", 24)
	add_child(_needs())
	add_child(_people())


func _needs() -> Control:
	var col := UiKit.vbox(12)
	col.custom_minimum_size.x = 760
	col.add_child(UiKit.label("The road south", 22, Palette.EMBER))
	col.add_child(UiKit.label("%d days on the road for %d mouths. Everything must be in store when you set out." % [Journey.DAYS_ON_ROAD, camp.mouths()], 14, Palette.TEXT_DIM, true))
	var r := camp.journey.readiness(camp)
	col.add_child(_need_row("bowl", "Provisions in the larder", r.provisions, "Food from the ruins, stored at camp. Everyone eats from it every night too."))
	col.add_child(_need_row("cross", "Medicine chest", r.medicine, "Bandages, salves and pots, put in the chest from the stash."))
	col.add_child(_need_row("wheel", "The cart", r.cart, "Built in three stages from materials in the stash."))
	col.add_child(_need_row("flag", "A route past the Host's pickets", r.route, "Ysolde knows of a drover's map the Host's courier carries."))
	col.add_child(_cart())
	var go := UiKit.button("Set out for safer lands", Palette.GOOD if camp.journey.can_depart(camp) else Palette.BAD, 18)
	go.disabled = not camp.journey.can_depart(camp)
	go.tooltip_text = "Everything above must be green."
	go.pressed.connect(_depart)
	col.add_child(go)
	return col


func _need_row(icon: String, title: String, v: Vector2i, hint: String) -> Control:
	var met := v.x >= v.y
	var col := Palette.GOOD if met else (Palette.WARN if v.x > 0 else Palette.BAD)
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER, col)
	var h := UiKit.hbox(12)
	row.add_child(h)
	h.add_child(Icons.Glyph.new(icon if not met else "check", col, 30))
	var t := UiKit.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UiKit.label(title, 16, Palette.TEXT))
	t.add_child(UiKit.label(hint, 12, Palette.TEXT_DIM, true))
	h.add_child(t)
	var m := UiKit.Meter.new(220, 18)
	m.colour = col
	m.set_value(v.x, v.y, "%d / %d" % [v.x, v.y])
	h.add_child(m)
	return row


func _cart() -> Control:
	var p := UiKit.panel(Palette.PANEL_HI, Palette.BORDER)
	var v := UiKit.vbox(6)
	p.add_child(v)
	var stages := UiKit.hbox(16)
	for i in Journey.CART_STAGES.size():
		var built := i < camp.journey.cart_stage
		var next := i == camp.journey.cart_stage
		var col := Palette.GOOD if built else (Palette.WARN if next else Palette.TEXT_FAINT)
		var s := UiKit.hbox(4)
		s.add_child(Icons.Glyph.new("wheel", col, 22))
		s.add_child(UiKit.label(Journey.CART_STAGES[i].name, 15, col))
		stages.add_child(s)
	v.add_child(stages)
	var stage := camp.journey.next_stage()
	if stage.is_empty():
		v.add_child(UiKit.label("The cart is built.", 14, Palette.GOOD))
		return p
	var needs := UiKit.hbox(14)
	for id in stage.need:
		var have := camp.stash.count(id)
		var need := int(stage.need[id])
		needs.add_child(UiKit.label("%s %d/%d" % [ItemDb.display_name(id), have, need], 14, Palette.GOOD if have >= need else Palette.BAD))
	v.add_child(needs)
	var why := camp.journey.why_not_build(camp)
	var b := UiKit.button("Build the %s" % str(stage.name).to_lower(), Palette.GOOD if why == "" else Palette.BAD, 14)
	b.disabled = why != ""
	b.tooltip_text = why
	b.pressed.connect(func() -> void:
		camp.journey.build_next(camp)
		Game.save()
		screen.refresh())
	v.add_child(b)
	return p


func _people() -> Control:
	var col := UiKit.vbox(6)
	col.add_child(UiKit.label("Who is coming", 18, Palette.EMBER))
	col.add_child(UiKit.label("You", 15, Palette.TEXT))
	for s in camp.survivors:
		col.add_child(UiKit.label("%s  ·  since day %d" % [s.name, int(s.joined)], 14, Palette.TEXT_DIM))
	col.add_child(UiKit.label("Free captives in the ruins and bring them out: more hands, more mouths.", 12, Palette.TEXT_FAINT, true))
	return col


func _depart() -> void:
	camp.departed = true
	Game.save()
	screen.show_report("You set out on day %d" % camp.day, [
		"%d souls walk out of Dunmere behind a cart you built from its ruins." % camp.mouths(),
		"%d raids. %d times you came back on your own feet, %d times you were carried. %d of the Duke's men and the hill folk will not follow you." % [camp.stats.raids, camp.stats.extracted, camp.stats.died, camp.stats.kills],
		"The drovers' road runs south, past the pickets, toward safer lands.",
		"This is the end of the demo's campaign. Start a new game from the top bar to play again."], Palette.GOOD)
