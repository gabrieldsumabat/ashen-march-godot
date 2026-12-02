class_name CampScreen
extends Control
## The cellar between raids, laid out as the browser version laid it out: a top bar of meters
## (day, silver, mouths, food, journey); yourself on the left and the stash beside you,
## always in view (KitTab); and on the right, tabs named for what you do there: Today (what to do
## next), the Market, Quests, Build, the Chronicle, You and Go up. A toast line for feedback, and overlays for the raid summary and
## the morning report.

## [id, label, picture]: each tab shows its picture (CampPictures) beside its name.
const TABS := [["today", "Today", "today"], ["market", "Market", "traders"], ["quests", "Quests", "quests"], ["build", "Build", "works"],
	["chronicle", "Chronicle", "chronicle"], ["you", "You", "you"], ["raid", "Go up", "raid"]]
const SIDE_WIDTH := 560.0

var camp: Campaign
var tab := "today"
var _bar: HBoxContainer
var _kit: Control
var _tabs: HBoxContainer
var _page: ScrollContainer
var _page_tab := ""
var _toast: Label
var _overlay: Control
var _pause: PauseMenu


func _ready() -> void:
	Game.ensure_campaign()
	camp = Game.campaign
	PortraitStudio.attach(self)   # the traders' faces live and die with the camp: none render in a raid
	_cellar_sound()
	if Args.given("--tab") and Args.text("--tab") != "kit":
		tab = Args.text("--tab")
	MarketTab.search = Args.text("--search", MarketTab.search)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Palette.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := UiKit.vbox(UiSpace.ROOMY)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 16
	root.offset_right = -16
	root.offset_top = 12
	root.offset_bottom = -10
	add_child(root)
	var bar_panel := UiKit.panel(Palette.PANEL)
	_bar = UiKit.hbox(UiSpace.APART)
	bar_panel.add_child(_bar)
	root.add_child(bar_panel)
	var body := UiKit.hbox(UiSpace.APART)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	_kit = MarginContainer.new()
	body.add_child(_kit)
	var side := UiKit.vbox(UiSpace.ROOMY)
	side.custom_minimum_size.x = SIDE_WIDTH
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(side)
	_tabs = UiKit.hbox(UiSpace.TIGHT)
	side.add_child(_tabs)
	_page = ScrollContainer.new()
	_page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(_page)
	_toast = UiKit.label("", TextSize.BODY, Palette.TEXT_DIM)
	root.add_child(_toast)
	refresh()
	Net.changed.connect(func() -> void:
		if is_inside_tree():
			refresh())
	if Args.has("--go-up") and Net.hosting():
		Net.joined.connect(func(_m: int) -> void:
			get_tree().create_timer(1.5).timeout.connect(func() -> void: Game.begin_raid(RaidTab.map_id if RaidTab.map_id != "" else MapDb.built()[0], RaidTab.start_id if RaidTab.start_id != "" else str(MapDb.get_map(MapDb.built()[0]).starts[0].id))))
	if not Game.summary.is_empty():
		show_summary(Game.summary)
		Game.summary = {}
	elif not camp.flags.get("intro_seen", false):
		if not Args.has("--no-intro"):
			show_intro()
	if Args.given("--talk"):
		var who := Args.text("--talk")
		talk(who, PeopleDb.person(who).greet.first + PeopleDb.person(who).greet.morning)
	elif _overlay == null:
		_introduce()


func refresh() -> void:
	ItemArt.wearing = camp.loadout
	ItemArt.works = camp.works
	_build_bar()
	UiKit.clear(_kit)
	_kit.add_child(KitTab.new(self))
	_build_tabs()
	var keep := _page.scroll_vertical if tab == _page_tab else 0   # the same tab redrawn stays put
	_page_tab = tab
	UiKit.clear(_page)
	UiKit.restore_scroll(_page, keep)
	var page: Control
	match tab:
		"today":
			page = TodayTab.new(self)
		"market":
			page = MarketTab.new(self)
		"quests":
			page = QuestsTab.new(self)
		"build":
			page = BuildTab.new(self)
		"chronicle":
			page = ChronicleTab.new(self)
		"you":
			page = YouTab.new(self)
		_:
			page = RaidTab.new(self)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(page)


## Esc with nothing else open: the pause menu (carry on, settings, the main menu, quit).
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and _overlay == null and _pause == null:
		get_viewport().set_input_as_handled()
		_pause = PauseMenu.open(self, false, false)
		_pause.resumed.connect(func() -> void: _pause = null)


func toast(text: String, col := Palette.TEXT_DIM) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", col)


func _build_bar() -> void:
	UiKit.clear(_bar)
	_bar.add_child(UiKit.title("ASHEN MARCH", TextSize.TITLE))
	var badge := UiKit.label(str(RunMode.BADGES[camp.mode]), TextSize.COMPACT, Palette.BAD if camp.mode == RunMode.HARDCORE else Palette.TEXT_DIM)
	badge.tooltip_text = str(RunMode.RULES[camp.mode])
	badge.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.add_child(badge)
	_stat("sun", "Day %d" % camp.day, Palette.TEXT)
	_stat("coin", "%d silver" % camp.coin, Palette.GOLD, "Silver comes from selling to the traders. It pays Brother Anselm's tending, ransoms, the ferry, and the basic goods each trader sells.")
	_stat("hand", "%d mouths" % camp.mouths(), Palette.TEXT, "Everyone in the cellar, you too, eats a portion from the larder each night.")
	var days := camp.days_of_food()
	_stat("bowl", "%d portions · %.1f days" % [int(camp.larder), days], Palette.meter(days / 4.0), _larder_tip(days))
	var ready := 0
	var r := camp.journey.readiness(camp)
	for v in r.values():
		if v.x >= v.y:
			ready += 1
	_stat("wheel", "Journey %d/%d" % [ready, r.size()], Palette.meter(ready / float(r.size())), "What the road south still needs: see Today.")
	_bar.add_child(UiKit.spacer())
	if Net.is_on():
		_party_bar()
	var wait := UiKit.button("Wait a day", Palette.TEXT_DIM, TextSize.SMALL)
	wait.tooltip_text = "Stay in the cellar. Everyone still eats."
	wait.pressed.connect(func() -> void:
		show_report("The day passes in the cellar", Game.wait_a_day(), Palette.TEXT))
	_bar.add_child(wait)
	var menu := UiKit.button("Menu", Palette.TEXT_DIM, TextSize.SMALL)
	menu.tooltip_text = "The main menu: settings, a new game, quitting. The campaign is saved."
	menu.pressed.connect(Game.to_menu)
	_bar.add_child(menu)


## Co-op: who is in the party (each in their colour), and leaving it.
func _party_bar() -> void:
	var names := PackedStringArray()
	for m in Net.roster:
		names.append(str(m.name))
	var text := ("Hosting · " if Net.hosting() else "Party · ") + (" · ".join(names) if not names.is_empty() else Net.note)
	if Net.hosting() and Net.lobby.guest_names().is_empty():
		text = "Hosting · waiting for the others (%s)" % Net.note.trim_suffix(".").to_lower()
	var l := UiKit.label(text, TextSize.COMPACT, Palette.COLD)
	l.tooltip_text = "Co-op: your party goes up together. The host's days, quests and factions move on; each keeps their own kit."
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.add_child(l)
	var leave := UiKit.button("Leave the party", Palette.TEXT_DIM, TextSize.SMALL)
	leave.pressed.connect(func() -> void:
		Net.leave()
		refresh())
	_bar.add_child(leave)


## How the larder works and how it is built up: Maud's Pot in the cellar.
func _larder_tip(days: float) -> String:
	var pot: String = CampWorks.MODULES.kitchen.name
	var next := camp.works.next_level("kitchen")
	var lines := PackedStringArray([
		"The larder: %d portions, %.1f days for %d mouths. Everyone eats one a night." % [int(camp.larder), days, camp.mouths()],
		"Put food in from the stash (\"All food to the larder\") or right-click it. It has no limit. Drink is for the ruins.",
		"%s in the Cellar is the larder's work: food goes ×%.2f now." % [pot, camp.works.food_mult()],
	])
	if not next.is_empty():
		lines.append("Next, under Build: " + str(next.text))
	return "\n".join(lines)


func _stat(icon: String, text: String, col: Color, tip := "") -> void:
	var h := UiKit.hbox(UiSpace.CLOSE)
	h.tooltip_text = tip
	h.mouse_filter = Control.MOUSE_FILTER_STOP if tip != "" else Control.MOUSE_FILTER_IGNORE
	h.add_child(Icons.Glyph.new(icon, col, 18))
	h.add_child(UiKit.label(text, TextSize.BODY, col))
	_bar.add_child(h)


func _build_tabs() -> void:
	UiKit.clear(_tabs)
	var ready_quests := 0
	for q in camp.quests.all_quests():
		if camp.quests.state(q, camp) == "ready":
			ready_quests += 1
	var ready_now := CampAgenda.ready_now(camp).size()
	for t in TABS:
		var label: String = t[1]
		if t[0] == "today" and ready_now > 0:
			label += " (%d)" % ready_now
		if t[0] == "quests" and ready_quests > 0:
			label += " (%d)" % ready_quests
		if t[0] == "you":
			label = "Level %d" % camp.progress.level + (" (+%d)" % camp.progress.points_free() if camp.progress.points_free() > 0 else "")
		var accent: Color = Palette.EMBER if tab == t[0] else Palette.BORDER
		if t[0] == "quests" and ready_quests > 0 and tab != "quests":
			accent = Palette.GOOD
		if t[0] == "today" and ready_now > 0 and tab != "today":
			accent = Palette.GOOD
		if t[0] == "you" and camp.progress.points_free() > 0 and tab != "you":
			accent = Palette.GOOD
		var b := UiKit.button("", accent, TextSize.BODY)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 44
		var id: String = t[0]
		var inner := UiKit.hbox(UiSpace.TIGHT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pic := CampPictures.Picture.new(str(t[2]), 22)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inner.add_child(pic)
		var name_label := UiKit.label(label, TextSize.SMALL, Palette.TEXT if tab == id else Palette.TEXT_DIM)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(name_label)
		b.add_child(inner)
		b.pressed.connect(func() -> void:
			tab = id
			toast("")
			refresh())
		_tabs.add_child(b)


# ------------------------------------------------------------------ overlays

func _open_overlay(title: String, title_col: Color) -> VBoxContainer:
	if _overlay:
		_overlay.queue_free()
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(0, 0, 0, 0.72)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var p := UiKit.panel(Palette.PANEL, title_col)
	p.custom_minimum_size = Vector2(720, 0)
	center.add_child(p)
	var v := UiKit.vbox(UiSpace.GAP)
	p.add_child(v)
	v.add_child(UiKit.label(title, TextSize.OVERLAY, title_col))
	return v


func _close_button(v: VBoxContainer, text := "Carry on") -> void:
	var b := UiKit.button(text, Palette.EMBER, TextSize.LEAD)
	b.pressed.connect(func() -> void:
		_overlay.queue_free()
		_overlay = null
		refresh()
		_introduce())
	v.add_child(b)


func show_summary(s: Dictionary) -> void:
	var lived: bool = s.outcome != "died"
	var title := "You fell in %s" % s.map
	if s.outcome == "extracted":
		title = "You got out by %s" % s.exit
	elif s.outcome == "left":
		title = "You made your way home from %s" % s.map
	var v := _open_overlay(title, Palette.GOOD if lived else Palette.BAD)
	var facts := UiKit.hbox(UiSpace.SPREAD)
	facts.add_child(_fact("hourglass", "%.0f min" % s.minutes, Palette.TEXT))
	facts.add_child(_fact("skull", "%d felled" % s.kills, Palette.TEXT))
	facts.add_child(_fact("chain", "%d freed" % s.freed, Palette.GOOD if s.freed > 0 else Palette.TEXT_DIM))
	v.add_child(facts)
	for line in s.lines:
		var col := Palette.GOLD if str(line).contains(" of ") or str(line).contains("done") else Palette.TEXT
		v.add_child(UiKit.label(str(line), TextSize.BODY, col, true))
	v.add_child(UiKit.heading("The night", TextSize.HEADING))
	for line in s.morning:
		v.add_child(UiKit.label(str(line), TextSize.COMPACT, Palette.TEXT_DIM, true))
	_close_button(v)


func show_report(title: String, lines: Array, col: Color) -> void:
	var v := _open_overlay(title, col)
	for line in lines:
		v.add_child(UiKit.label(str(line), TextSize.BODY, Palette.TEXT_DIM, true))
	_close_button(v)


func show_intro() -> void:
	var v := _open_overlay("The Grey Company broke at the river", Palette.EMBER)
	for line in ["You ran with the rest, and stopped running in Dunmere. The village was already burning; the Duke's Host had been through it, and the hill bandits were picking over what was left.",
			"Under the alehouse, Maud and a handful of villagers were hiding in the cellar. You had a sword and they had nothing. So you stayed.",
			"Go up into the ruins. Bring back food for the larder, timber and iron for a cart, and keep what physic you find to bind your own wounds. When there is enough to feed everyone on a long road, you can lead them south to safer lands.",
			"Colour tells you what you can do: green you can, amber you can at a cost, red you can't, gold the story wants it."]:
		v.add_child(UiKit.label(line, TextSize.BODY, Palette.TEXT, true))
	camp.flags.intro_seen = true
	Game.save()
	_close_button(v, "Begin")


func _fact(icon: String, text: String, col: Color) -> Control:
	var h := UiKit.hbox(UiSpace.CLOSE)
	h.add_child(Icons.Glyph.new(icon, col, 20))
	h.add_child(UiKit.label(text, TextSize.LEAD, col))
	return h


# ------------------------------------------------------------------ item actions (right-click)

## The actions for an item wherever it is: equip, move, store in the larder or chest, sell.
func item_menu(it: Item, source: Object) -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	var actions: Array[Callable] = []
	var add := func(text: String, fn: Callable) -> void:
		menu.add_item(text)
		actions.append(fn)
	var from_grid: ItemGrid = (source as GridView).grid if source is GridView else null
	var slot := Loadout.slot_for(it)
	if source is SlotView:
		add.call("Take off (to stash)", func() -> void:
			if (source as SlotView).take_out(it):
				camp.receive(it))
	elif slot != "":
		add.call("Equip", func() -> void:
			var why := camp.loadout.why_not_equip(it, slot)
			if why != "":
				toast(why + ".", Palette.BAD)
				return
			from_grid.remove(it)
			var old := camp.loadout.equip(it, slot)
			if old:
				camp.receive(old))
	if from_grid == camp.stash:
		add.call("Carry it (to belt or pack)", func() -> void:
			if from_grid.remove(it) and not camp.loadout.add_carried(it):
				camp.stash.add(it)
				toast("No room in your belt or pack.", Palette.BAD))
	elif from_grid != null:
		add.call("Put in the stash", func() -> void:
			if from_grid.remove(it):
				camp.receive(it))
	if from_grid and camp.portions_for(it) > 0.0:
		add.call("Put in the larder (+%.1f portions)" % camp.portions_for(it), func() -> void:
			camp.store_food(it, from_grid)
			toast("The larder holds %d portions." % int(camp.larder), Palette.GOOD))
	if from_grid and it.id == "whetstone":
		var edge := camp.dullest_edge()
		if edge:
			add.call("Sharpen your %s (edge %d%%)" % [edge.display_name().to_lower(), roundi(edge.condition * 100.0)], func() -> void:
				var res := camp.sharpen(it, from_grid)
				if res.ok:
					Sounds.flat(self, "whet", -6.0)
				toast(str(res.text), Palette.GOOD if res.ok else Palette.TEXT_DIM))
		else:
			add.call("Every edge you own is good", func() -> void: pass)
	if from_grid:
		var offer := camp.trade.best_offer(it, camp)
		if not offer.is_empty():
			add.call("Sell to %s for %d" % [TraderDb.get_trader(offer.trader).name, offer.price], func() -> void:
				var paid := camp.trade.sell(offer.trader, it, from_grid, camp)
				Sounds.flat(self, "coin", -6.0)
				toast("Sold for %d silver." % paid, Palette.GOLD))
	menu.id_pressed.connect(func(i: int) -> void:
		actions[i].call()
		Game.save()
		refresh())
	menu.popup_hide.connect(menu.queue_free)
	menu.position = Vector2i(get_global_mouse_position())
	menu.popup()


func offer_text(it: Item) -> String:
	var offer := camp.trade.best_offer(it, camp)
	if offer.is_empty():
		return "Nobody here will buy it"
	return "%s pays %d" % [TraderDb.get_trader(offer.trader).name, offer.price]


## Items a quest that is active right now still needs, to star them in grids.
func wanted_ids() -> Dictionary:
	return camp.quests.wanted(camp)


## The cellar: the hearth, the wind kept outside, and now and then somebody's lute.
func _cellar_sound() -> void:
	var amb := Ambience.new()
	amb.state_of = func() -> Dictionary: return {"hollow": 1.0, "shelter": 1.0, "fire": 0.8, "wind": 0.25}
	add_child(amb)


# ------------------------------------------------------------------ the traders talking

## A trader talks to you over the camp (Conversation): their lines, then what follows them.
func talk(who: String, said: Array, after: Control = null) -> Conversation:
	return Conversation.open(self, who, said, after)


## A quest told by its giver: what they ask (or, done, how it went), then its objectives and, when
## it is ready, the Claim button; a quest still waiting on its trader cannot be talked over.
func talk_quest(q: Dictionary) -> void:
	var state := camp.quests.state(q, camp)
	if not camp.trade.is_unlocked(q.by, camp):
		toast(camp.quests.lock_reason(q, camp), Palette.COLD)
		return
	if state == "done":
		talk(q.by, Talk.quest(q, "done"))
		return
	var after := UiKit.vbox(UiSpace.GAP)
	if state == "locked":
		after.add_child(UiKit.label(camp.quests.lock_reason(q, camp), TextSize.COMPACT, Palette.COLD, true))
	else:
		after.add_child(QuestsTab.objectives(q, camp))
		if q.has("teaches"):
			after.add_child(UiKit.label(str(q.teaches), TextSize.SMALL, Palette.COLD, true))
	var begun := state == "active" and camp.quests.objective_progress(q, 0, camp).x > 0
	var said: Array = PeopleDb.person(q.by).greet.ready if state == "ready" else Talk.quest(q, "nudge" if begun else "offer")
	var c := talk(q.by, said, after)
	var row := UiKit.hbox(UiSpace.ROOMY)
	if state == "ready":
		var claim := UiKit.act("Claim", "", Palette.GOLD, TextSize.BODY)
		claim.pressed.connect(func() -> void:
			c.close()
			claim_quest(str(q.id)))
		row.add_child(claim)
	var leave := UiKit.button("I'll see to it" if state == "active" else "Leave it", Palette.BORDER, TextSize.COMPACT)
	leave.pressed.connect(c.close)
	row.add_child(leave)
	after.add_child(row)


## Claims a quest and hears its giver say how it went; a trader it brings home is met after.
func claim_quest(quest_id: String) -> void:
	var q := camp.quests.quest(quest_id)
	if not camp.quests.claim(quest_id, camp):
		return
	Sounds.flat(self, "coin", -8.0)
	toast("%s: done." % q.name, Palette.GOLD)
	Game.save()
	refresh()
	talk(q.by, Talk.quest(q, "done")).finished.connect(_introduce)


## A trader here you have not met yet introduces themself, once.
func _introduce() -> void:
	for tid in TraderDb.ORDER:
		if camp.trade.is_unlocked(tid, camp) and not camp.flags.get("met", {}).has(tid):
			if not camp.flags.has("met"):
				camp.flags.met = {}
			camp.flags.met[tid] = true
			Game.save()
			talk(tid, PeopleDb.person(tid).greet.first).finished.connect(_introduce)
			return
