class_name QuestsTab
extends VBoxContainer
## Quest cards, icon first: each objective is an icon in its state's colour with progress pips.
## Ready quests come first (green, with a Claim button), then active (amber), locked (grey,
## with why), done (faded). The day's contracts are marked "today".

const ORDER := {"ready": 0, "active": 1, "locked": 2, "done": 3}

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", 10)
	var quests := camp.quests.all_quests().duplicate()
	quests.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = ORDER[camp.quests.state(a, camp)]
		var sb: int = ORDER[camp.quests.state(b, camp)]
		if sa != sb:
			return sa < sb
		return a.get("daily", false) and not b.get("daily", false))
	for q in quests:
		add_child(_card(q))


func _card(q: Dictionary) -> Control:
	var state := camp.quests.state(q, camp)
	var giver := Palette.trader(q.by)
	var state_col: Color = Palette.QUEST_STATE[state]
	var card := UiKit.panel(Palette.PANEL if state != "ready" else Palette.PANEL_HI, state_col if state == "ready" else Palette.BORDER, giver)
	if state == "done":
		card.modulate.a = 0.5
	var v := UiKit.vbox(5)
	card.add_child(v)
	var top := UiKit.hbox(6)
	top.add_child(UiKit.label(q.name, 17, Palette.TEXT if state != "locked" else Palette.TEXT_DIM))
	if q.get("daily", false):
		top.add_child(UiKit.label("today", 12, Palette.EMBER))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.label(TraderDb.get_trader(q.by).name, 13, giver))
	top.add_child(UiKit.label(state.to_upper(), 12, state_col))
	v.add_child(top)
	if state == "locked":
		var why := UiKit.hbox(5)
		why.add_child(Icons.Glyph.new("lock", Palette.COLD, 14))
		why.add_child(UiKit.label(camp.quests.lock_reason(q, camp), 13, Palette.COLD))
		v.add_child(why)
		return card
	if state != "done":
		v.add_child(UiKit.label(q.text, 13, Palette.TEXT_DIM, true))
	for i in q.objectives.size():
		var o: Dictionary = q.objectives[i]
		var p := camp.quests.objective_progress(q, i, camp)
		var met := p.x >= p.y
		var row := UiKit.hbox(8)
		row.add_child(Icons.Glyph.new(QuestLog.icon_for(o), Palette.GOOD if met else Palette.WARN, 22))
		var text := UiKit.label(camp.quests.objective_text(o), 14, Palette.TEXT if not met else Palette.GOOD)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		row.add_child(UiKit.Pips.new(p.x, p.y, Palette.GOOD if met else Palette.GOLD))
		v.add_child(row)
	v.add_child(_reward_row(q.reward, q.id))
	if state == "ready":
		var claim := UiKit.button("Claim", Palette.GOOD, 15)
		claim.pressed.connect(func() -> void:
			if camp.quests.claim(q.id, camp):
				screen.toast("%s: done." % q.name, Palette.GOLD)
				Game.save()
			screen.refresh())
		v.add_child(claim)
	return card


## What finishing it brings, as pictures: the goods (mostly what the cellar is built from and what
## traders barter for), any silver, and any barter it opens.
func _reward_row(r: Dictionary, quest_id: String) -> Control:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 10)
	h.add_theme_constant_override("v_separation", 4)
	var head := UiKit.hbox(6)
	head.add_child(Icons.Glyph.new("star", Palette.GOLD, 16))
	head.add_child(UiKit.label("Brings", 12, Palette.TEXT_DIM))
	h.add_child(head)
	if not (r.get("items", []) as Array).is_empty():
		h.add_child(NeedsView.of_gifts(r.items))
	if int(r.get("coin", 0)) > 0:
		h.add_child(UiKit.label("%d silver" % int(r.coin), 13, Palette.GOLD))
	if r.has("flag"):
		h.add_child(UiKit.label("the route south", 13, Palette.GOLD))
	for pair in TraderDb.opened_by(quest_id):
		var e: Dictionary = TraderDb.stock(pair[0])[pair[1]]
		var opens := UiKit.hbox(6)
		opens.add_child(UiKit.label("opens a barter", 12, Palette.TEXT_DIM))
		opens.add_child(NeedsView.of_gifts([[e.item, int(e.n)]]))
		opens.add_child(UiKit.label("with %s" % TraderDb.get_trader(pair[0]).name, 12, Palette.trader(pair[0])))
		h.add_child(opens)
	return h
