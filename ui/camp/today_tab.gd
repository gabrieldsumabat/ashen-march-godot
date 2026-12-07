class_name TodayTab
extends VBoxContainer
## The page the camp opens on: what to do next. The road south and how far along it is; the guided
## path's next step in its giver's own words and what it teaches; what you can do right now, each
## with its button; what you are nearly able to do and what it lacks; and what to bring back from
## the ruins (CampAgenda).

const KIND_ICONS := {"claim": "check", "cart": "wheel", "work": "hand", "talent": "star", "tend": "cross"}
const KIND_VERBS := {"claim": "Claim", "cart": "Build", "work": "Build", "talent": "Learn", "tend": "Tend"}

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", UiSpace.APART)
	add_child(_road())
	add_child(_greeting())
	var step := CampAgenda.next_step(camp)
	if not step.is_empty():
		add_child(_next_step(step))
	add_child(_ready_now())
	var nearly := CampAgenda.nearly(camp)
	if not nearly.is_empty():
		add_child(_nearly(nearly))
	add_child(_bring_back())
	add_child(_company())


# ------------------------------------------------------------------ the road south

## The three things the road needs, each a small meter, and the way out once all three are met.
func _road() -> Control:
	var v := UiKit.vbox(UiSpace.GAP)
	var top := UiKit.hbox(UiSpace.ROOMY)
	top.add_child(UiKit.title("The road south", TextSize.TITLE))
	top.add_child(UiKit.label("%d days for %d mouths" % [Journey.DAYS_ON_ROAD, camp.mouths()], TextSize.SMALL, Palette.TEXT_DIM))
	v.add_child(top)
	var r := camp.journey.readiness(camp)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", UiSpace.APART)
	grid.add_theme_constant_override("v_separation", UiSpace.CLOSE)
	for need in [["bowl", "Provisions", r.provisions], ["wheel", "The cart", r.cart], ["flag", "A route south", r.route]]:
		grid.add_child(_need(need[0], need[1], need[2]))
	v.add_child(grid)
	if camp.journey.can_depart(camp):
		var go := UiKit.button("The last mission (not made yet): set out", Palette.GOOD, TextSize.HEADING)
		go.pressed.connect(_depart)
		v.add_child(go)
	return v


func _need(icon: String, title: String, have: Vector2i) -> Control:
	var met := have.x >= have.y
	var col := Palette.GOOD if met else (Palette.WARN if have.x > 0 else Palette.BAD)
	var h := UiKit.hbox(UiSpace.GAP)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(Icons.Glyph.new("check" if met else icon, col, 20))
	var title_label := UiKit.label(title, TextSize.COMPACT, Palette.TEXT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(title_label)
	var m := UiKit.Meter.new(110, 14)
	m.colour = col
	m.set_value(have.x, have.y, "%d / %d" % [have.x, have.y])
	h.add_child(m)
	return h


func _depart() -> void:
	if not camp.set_out():
		return
	Game.save()
	screen.overlays.show_report("You set out on day %d" % camp.day, [
		"PLACEHOLDER: the last mission is not made yet. With the cart built, the larder full and the route known, a final mission will be played here before anyone leaves Dunmere. Until it is made, setting out ends the campaign.",
		"%d souls walk out of Dunmere behind a cart you built from its ruins." % camp.mouths(),
		"%d raids. %d times you came back on your own feet, %d times you were carried. %d of the Duke's men and the hill folk will not follow you." % [camp.stats.raids, camp.stats.extracted, camp.stats.died, camp.stats.kills],
		"The drovers' road runs south, past the pickets, toward safer lands.",
		"This is the end of the demo's campaign. Start a new game from the top bar to play again."], Palette.GOOD)


## Whoever has most reason to speak to you today, and what they say (Talk.greeting).
func _greeting() -> Control:
	var g := Talk.greeting(camp)
	var who := str(g.who)
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER, Palette.trader(who))
	var h := UiKit.hbox(UiSpace.ROOMY)
	row.add_child(h)
	h.add_child(TraderFace.make(who, 44))
	var v := UiKit.vbox(UiSpace.HAIR)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.label(TraderDb.get_trader(who).name, TextSize.SMALL, Palette.trader(who)))
	v.add_child(UiKit.label("“%s”" % g.text, TextSize.COMPACT, Palette.TEXT, true))
	h.add_child(v)
	return row


# ------------------------------------------------------------------ the next step

## The guided path's step: its giver's words, what it asks, what it teaches; claimed here when met.
func _next_step(step: Dictionary) -> Control:
	var q: Dictionary = step.quest
	var giver := Palette.trader(q.by)
	var card := UiKit.panel(Palette.PANEL_HI, Palette.GOLD, giver)
	var v := UiKit.vbox(UiSpace.CLOSE)
	card.add_child(v)
	var top := UiKit.hbox(UiSpace.GAP)
	top.add_child(Icons.Glyph.new("star", Palette.GOLD, 18))
	top.add_child(UiKit.label("Next", TextSize.SMALL, Palette.GOLD))
	top.add_child(UiKit.label(q.name, TextSize.SECTION, Palette.TEXT))
	top.add_child(UiKit.spacer())
	var talk := UiKit.button("Talk to %s" % TraderDb.get_trader(q.by).name, giver.darkened(0.2), TextSize.SMALL)
	talk.pressed.connect(func() -> void: screen.talks.talk_quest(q))
	top.add_child(talk)
	v.add_child(top)
	v.add_child(UiKit.label("“%s”" % q.text, TextSize.COMPACT, Palette.TEXT_DIM, true))
	if step.state == "locked":
		var why := UiKit.hbox(UiSpace.CLOSE)
		why.add_child(Icons.Glyph.new("lock", Palette.COLD, 16))
		why.add_child(UiKit.label(str(step.why), TextSize.SMALL, Palette.COLD, true))
		v.add_child(why)
		return card
	v.add_child(QuestsTab.objectives(q, camp))
	v.add_child(UiKit.label(str(q.get("teaches", "")), TextSize.FINE, Palette.COLD, true))
	if step.state == "ready":
		v.add_child(_claim_button(str(q.id)))
	return card


func _claim_button(quest_id: String) -> Button:
	var b := UiKit.act("Claim", "", Palette.GOLD, TextSize.BODY)
	b.pressed.connect(func() -> void: _do({"kind": "claim", "id": quest_id}))
	return b


# ------------------------------------------------------------------ what to do now

func _ready_now() -> Control:
	var v := UiKit.vbox(UiSpace.CLOSE)
	v.add_child(UiKit.heading("Ready now", TextSize.SUBHEAD))
	var list := CampAgenda.ready_now(camp)
	if list.is_empty():
		v.add_child(UiKit.label("Nothing waits on you down here. Go up and find what is wanted.", TextSize.SMALL, Palette.TEXT_FAINT, true))
	for e in list:
		var row := UiKit.panel(Palette.PANEL, Palette.BORDER, Palette.GOOD)
		var h := UiKit.hbox(UiSpace.ROOMY)
		row.add_child(h)
		h.add_child(Icons.Glyph.new(str(KIND_ICONS.get(e.kind, "dot")), Palette.GOOD, 20))
		var text := UiKit.label(e.text, TextSize.COMPACT, Palette.TEXT, true)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(text)
		var b := UiKit.act(str(KIND_VERBS.get(e.kind, "Do it")), "")
		b.pressed.connect(func() -> void: _do(e))
		h.add_child(b)
		v.add_child(row)
	return v


## Does one thing from Ready now, says so, saves and redraws.
func _do(e: Dictionary) -> void:
	match str(e.kind):
		"claim":
			screen.talks.claim_quest(str(e.id))
			return
		"cart":
			var stage := str(camp.journey.next_stage().get("name", "")).to_lower()
			if camp.journey.build_next(camp):
				screen.toast("The cart's %s is built." % stage, Palette.GOOD)
		"work":
			var res := camp.works.give(str(e.id), camp)
			if res.built:
				Sounds.flat(screen, "cloth", -8.0)
				screen.toast("%s: built." % CampWorks.MODULES[e.id].name, Palette.GOOD)
		"talent":
			screen.tab = "you"
		"tend":
			if camp.tend_all():
				screen.toast("Brother Anselm tends your wounds.", Palette.GOOD)
	Game.save()
	screen.refresh()


func _nearly(list: Array[Dictionary]) -> Control:
	var v := UiKit.vbox(UiSpace.CLOSE)
	v.add_child(UiKit.label("Nearly", TextSize.BODY, Palette.WARN))
	for e in list:
		var row := UiKit.panel(Palette.PANEL, Palette.BORDER, Palette.WARN)
		var h := UiKit.hbox(UiSpace.ROOMY)
		row.add_child(h)
		h.add_child(Icons.Glyph.new(str(KIND_ICONS.get(e.kind, "dot")), Palette.WARN, 20))
		var text := UiKit.label("%s: short of" % e.text, TextSize.COMPACT, Palette.TEXT)
		h.add_child(text)
		var gifts := []
		for id in e.missing:
			gifts.append([id, int(e.missing[id])])
		h.add_child(NeedsView.of_gifts(gifts))
		v.add_child(row)
	return v


# ------------------------------------------------------------------ up there

## What the quests, the cart and the cellar's works still want from the ruins, and the quests'
## errands up there.
func _bring_back() -> Control:
	var v := UiKit.vbox(UiSpace.CLOSE)
	v.add_child(UiKit.heading("To bring back from the ruins", TextSize.SUBHEAD))
	var list := CampAgenda.to_bring_back(camp)
	if list.is_empty():
		v.add_child(UiKit.label("Nothing is wanted from up there just now.", TextSize.SMALL, Palette.TEXT_FAINT))
	for e in list:
		var row := UiKit.hbox(UiSpace.ROOMY)
		if e.has("errand"):
			row.add_child(Icons.Glyph.new(str(e.icon), Palette.WARN, 22))
			var what := UiKit.label(str(e.errand), TextSize.COMPACT, Palette.TEXT, true)
			what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(what)
		else:
			row.add_child(ItemTile.new(Item.make(str(e.item), 1)))
			var what := UiKit.vbox(UiSpace.FLUSH)
			what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			what.add_child(UiKit.label(ItemDb.display_name(str(e.item)) + (" (found up there)" if e.found else ""), TextSize.COMPACT, Palette.TEXT))
			what.add_child(UiKit.label("for " + ", ".join(e["for"]), TextSize.FINE, Palette.TEXT_FAINT, true))
			if str(e.where) != "":
				what.add_child(UiKit.label("Look " + str(e.where), TextSize.FINE, Palette.COLD, true))
			row.add_child(what)
		if e.has("errand"):
			row.add_child(UiKit.label("for " + ", ".join(e["for"]), TextSize.FINE, Palette.TEXT_FAINT))
		row.add_child(UiKit.Pips.new(int(e.have), int(e.need), Palette.GOLD) if int(e.need) <= 8 else UiKit.label("%d of %d" % [int(e.have), int(e.need)], TextSize.SMALL, Palette.GOLD))
		v.add_child(row)
	return v


func _company() -> Control:
	var names := camp.survivors.map(func(s: Dictionary) -> String: return str(s.name))
	return UiKit.label("You, and %d down here with you: %s." % [names.size(), ", ".join(names)], TextSize.FINE, Palette.TEXT_FAINT, true)
