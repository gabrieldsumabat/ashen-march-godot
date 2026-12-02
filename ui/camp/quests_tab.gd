class_name QuestsTab
extends VBoxContainer
## Every quest, in the order that helps you most: the guided path's steps still to walk (gold), then
## the quests off the path you can work on (ready ones first, the day's contracts marked "today"),
## then those waiting on something (saying what), and last the ones done, folded into one line.
## Each card is icon first: each objective an icon in its state's colour with progress pips.

const ORDER := {"ready": 0, "active": 1, "locked": 2, "done": 3}

static var show_done := false   # the done quests unfolded (kept while the camp redraws)

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", UiSpace.ROOMY)
	var path: Array = QuestDb.PATH.map(func(id: String) -> Dictionary: return QuestDb.find(id)).filter(func(q: Dictionary) -> bool: return _state(q) != "done")
	if not path.is_empty():
		add_child(UiKit.label("The road south, step by step", TextSize.SUBHEAD, Palette.GOLD))
		for q in path:
			add_child(_card(q))
	var off: Array = camp.quests.all_quests().filter(func(q: Dictionary) -> bool: return not q.get("path", false) and _state(q) != "done")
	off.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = ORDER[_state(a)]
		var sb: int = ORDER[_state(b)]
		if sa != sb:
			return sa < sb
		return a.get("daily", false) and not b.get("daily", false))
	if not off.is_empty():
		add_child(UiKit.heading("Off the path", TextSize.SUBHEAD))
		for q in off:
			add_child(_card(q))
	add_child(_done_fold())


func _state(q: Dictionary) -> String:
	return camp.quests.state(q, camp)


## The quests done: one line, opened on a click.
func _done_fold() -> Control:
	var done: Array = camp.quests.all_quests().filter(func(q: Dictionary) -> bool: return _state(q) == "done")
	var v := UiKit.vbox(UiSpace.CLOSE)
	if done.is_empty():
		return v
	var b := UiKit.button("%d done %s" % [done.size(), "▾" if show_done else "▸"], Palette.BORDER, TextSize.SMALL)
	b.pressed.connect(func() -> void:
		show_done = not show_done
		screen.refresh())
	v.add_child(b)
	if show_done:
		for q in done:
			v.add_child(_card(q))
	return v


func _card(q: Dictionary) -> Control:
	var state := _state(q)
	var giver := Palette.trader(q.by)
	var state_col: Color = Palette.QUEST_STATE[state]
	var on_path: bool = q.get("path", false)
	var border: Color = state_col if state == "ready" else (Palette.GOLD.darkened(0.35) if on_path else Palette.BORDER)
	var card := UiKit.panel(Palette.PANEL if state != "ready" else Palette.PANEL_HI, border, giver)
	if state == "done":
		card.modulate.a = 0.5
	var v := UiKit.vbox(UiSpace.CLOSE)
	card.add_child(v)
	var top := UiKit.hbox(UiSpace.CLOSE)
	if on_path:
		top.add_child(Icons.Glyph.new("star", Palette.GOLD if state != "locked" else Palette.TEXT_FAINT, 15))
	top.add_child(UiKit.label(q.name, TextSize.SUBHEAD, Palette.TEXT if state != "locked" else Palette.TEXT_DIM))
	if q.get("daily", false):
		top.add_child(UiKit.label("today", TextSize.FINE, Palette.EMBER))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.label(state.to_upper(), TextSize.FINE, state_col))
	top.add_child(_talk_button(q))
	v.add_child(top)
	if state == "locked":
		var why := UiKit.hbox(UiSpace.CLOSE)
		why.add_child(Icons.Glyph.new("lock", Palette.COLD, 14))
		why.add_child(UiKit.label(camp.quests.lock_reason(q, camp), TextSize.SMALL, Palette.COLD))
		v.add_child(why)
		return card
	if state != "done":
		v.add_child(UiKit.label("“%s”" % q.text, TextSize.SMALL, Palette.TEXT_DIM, true))
	v.add_child(objectives(q, camp))
	if on_path and state != "done":
		v.add_child(UiKit.label(str(q.get("teaches", "")), TextSize.FINE, Palette.COLD, true))
	v.add_child(_reward_row(q.reward, q.id))
	if state == "ready":
		var claim := UiKit.button("Claim", Palette.GOOD, TextSize.BODY)
		claim.pressed.connect(func() -> void: screen.talks.claim_quest(str(q.id)))
		v.add_child(claim)
	return card


## The giver's face and name: press to hear them tell it (QuestTalk.talk_quest).
func _talk_button(q: Dictionary) -> Control:
	var h := UiKit.hbox(UiSpace.CLOSE)
	h.add_child(TraderFace.make(q.by, 30))
	var b := UiKit.button(TraderDb.get_trader(q.by).name, Palette.trader(q.by).darkened(0.2), TextSize.SMALL)
	b.tooltip_text = "Hear %s tell it" % TraderDb.get_trader(q.by).name
	b.pressed.connect(func() -> void: screen.talks.talk_quest(q))
	h.add_child(b)
	return h


## A quest's objectives, each an icon in its state's colour, what it asks, and progress pips.
static func objectives(q: Dictionary, camp: Campaign) -> Control:
	var v := UiKit.vbox(UiSpace.TIGHT)
	for i in q.objectives.size():
		var o: Dictionary = q.objectives[i]
		var p := camp.quests.objective_progress(q, i, camp)
		var met := p.x >= p.y
		var row := UiKit.hbox(UiSpace.GAP)
		row.add_child(Icons.Glyph.new(QuestLog.icon_for(o), Palette.GOOD if met else Palette.WARN, 22))
		var text := UiKit.label(camp.quests.objective_text(o), TextSize.COMPACT, Palette.TEXT if not met else Palette.GOOD, true)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		row.add_child(UiKit.Pips.new(p.x, p.y, Palette.GOOD if met else Palette.GOLD) if p.y <= 8 else UiKit.label("%d of %d" % [p.x, p.y], TextSize.SMALL, Palette.GOLD))
		v.add_child(row)
	return v


## What finishing it brings, as pictures: the goods (mostly what the cellar is built from and what
## traders barter for), any silver, and any barter it opens.
func _reward_row(r: Dictionary, quest_id: String) -> Control:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", UiSpace.ROOMY)
	h.add_theme_constant_override("v_separation", UiSpace.TIGHT)
	var head := UiKit.hbox(UiSpace.CLOSE)
	head.add_child(Icons.Glyph.new("star", Palette.GOLD, 16))
	head.add_child(UiKit.label("Brings", TextSize.FINE, Palette.TEXT_DIM))
	h.add_child(head)
	if not (r.get("items", []) as Array).is_empty():
		h.add_child(NeedsView.of_gifts(r.items))
	if int(r.get("coin", 0)) > 0:
		h.add_child(UiKit.label("%d silver" % int(r.coin), TextSize.SMALL, Palette.GOLD))
	if r.has("flag"):
		h.add_child(UiKit.label("the route south", TextSize.SMALL, Palette.GOLD))
	for pair in TraderDb.opened_by(quest_id):
		var e: Dictionary = TraderDb.stock(pair[0])[pair[1]]
		var opens := UiKit.hbox(UiSpace.CLOSE)
		opens.add_child(UiKit.label("opens at the Market", TextSize.FINE, Palette.TEXT_DIM))
		opens.add_child(NeedsView.of_gifts([[e.item, int(e.n)]]))
		h.add_child(opens)
	var stage := _cart_stage_built(quest_id)
	for map_id in (MapDb.opened_by_cart(stage - 1) if stage > 0 else [] as Array[String]):
		h.add_child(UiKit.label("opens %s" % MapDb.get_map(map_id).name, TextSize.SMALL, Palette.GOLD))
	return h


## The cart stage a quest asks you to build (its "cart" objective), or 0.
static func _cart_stage_built(quest_id: String) -> int:
	for o in QuestDb.find(quest_id).get("objectives", []):
		if o.kind == "cart":
			return int(o.n)
	return 0
