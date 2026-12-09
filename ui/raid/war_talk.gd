class_name WarTalk
extends Control
## A side's man speaks to you at his base (HolyWar): a window of stained glass (WarWindows) with
## his words under it, as the story's pages are told, and what you may do about it. One thing at a
## time, the first that applies:
##   - your side's commander has its kit for you, or offers to go up against the castle with you
##   - the quest in your hand, how far it has got, and "Hand it in" once it is done
##   - the next quest he has, what it asks, what taking it costs, "Take it" or "Not now"
## Under it, his goods (WarDealing.STOCK), bartered for out of your pack. It never changes the
## war itself: it asks (signals), and the raid answers by showing it again as things then stand.

signal take_asked(side: String)
signal hand_in_asked(side: String)
signal gear_asked(side: String)
signal castle_asked(side: String)
signal buy_asked(side: String, offer: Dictionary)
signal sell_asked(side: String)
signal closed

const WIDTH := 760.0
const PICTURE := Vector2(640, 360)
const GOODS_HIGH := 132.0      # his goods are a short list that scrolls, so the talk never outgrows the screen
const GOODS_ROW := 44.0
const BUTTON := Vector2(170, 42)
const TITLES := {FactionDb.THE_ORDER: "The Order's quartermaster", FactionDb.MAMLUKS: "The Emir's dragoman"}

var side := ""
var _box: VBoxContainer


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


## Shows what a side's man has for you, as the war and your pack now stand. said: a line he says
## first, over the rest (his thanks for what was just handed in, what he gave you).
func open(of_side: String, war: HolyWar, kit: Loadout, said := "") -> void:
	side = of_side
	UiKit.clear(self)
	var modal := UiKit.Modal.new(Palette.SHADE_BACKING, Palette.faction(side), WIDTH)
	add_child(modal)
	_box = UiKit.vbox(UiSpace.ROOMY)
	modal.panel.add_child(_box)
	_box.add_child(UiKit.label(TITLES[side], TextSize.FINE, Palette.faction(side)))
	if said != "":
		_box.add_child(UiKit.label(said, TextSize.SMALL, Palette.GOOD, true))
	if war.owes_gear() and war.casket_with == side:
		_page("war_kit", "What Was Owed", _gear_words(side), [], "")
		_buttons([["Take it", Palette.GOLD, func() -> void: gear_asked.emit(side)]])
	elif war.castle_offered() and war.casket_with == side:
		_page("war_castle", "The Duke's Castle", _castle_words(side), [], "Say yes, and they set out now with every man they have. The Duke's men will fight them, and you beside them. After this raid they leave the March.")
		_buttons([["Go with them", Palette.GOLD, func() -> void: castle_asked.emit(side)], ["Not yet", Palette.BORDER, close]])
	elif war.assault_due() and war.casket_with == side:
		_page("war_assault", "They Come For It", _assault_words(side), [], "You have two minutes. Then it is fought once, here, to the end.")
		_buttons([["To the wall", Palette.GOLD, close]])
	elif war.quest(side).is_empty():
		_box.add_child(UiKit.label("He has nothing more to ask of you.", TextSize.BODY, Palette.TEXT_DIM, true))
		_buttons([["Leave", Palette.BORDER, close]])
	elif war.has_taken(side):
		var q := war.quest(side)
		var done := WarDealing.ready(war, side, kit)
		_page(str(q.window), str(q.name), str(q.text), _asks(q, WarDealing.progress(war, side, kit)), "")
		if done:
			_buttons([["Hand it in", Palette.GOLD, func() -> void: hand_in_asked.emit(side)], ["Leave", Palette.BORDER, close]])
		else:
			_buttons([["Leave", Palette.BORDER, close]])
	else:
		var q := war.quest(side)
		var cost := ""
		if war.chooses(side):
			cost = "Take this and %s are your enemies from this moment, for good: their men will set on you on sight and their man will never deal with you again." % HolyWar.name_of(HolyWar.rival(side))
		_page(str(q.window), str(q.name), str(q.text), _asks(q, []), cost)
		_buttons([["Take it", Palette.GOLD, func() -> void: take_asked.emit(side)], ["Not now", Palette.BORDER, close]])
	if not (war.assault_due() and war.casket_with == side):
		_goods(war, kit)   # no bartering with the horn blowing
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	UiKit.clear(self)
	closed.emit()


## A window, a name, his words, what it asks and what it costs.
func _page(window: String, title: String, words: String, asks: Array, cost: String) -> void:
	var shown := Control.new()
	shown.custom_minimum_size = PICTURE
	shown.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	shown.add_child(StoryPages.Leaf.new(window))
	_box.add_child(shown)
	_box.add_child(UiKit.label(title, TextSize.TITLE, Palette.GILT))
	_box.add_child(UiKit.label("“%s”" % words, TextSize.BODY, Palette.TEXT, true))
	for line: Array in asks:
		_box.add_child(UiKit.label(str(line[0]), TextSize.SMALL, line[1], true))
	if cost != "":
		_box.add_child(UiKit.label(cost, TextSize.SMALL, Palette.BAD, true))


## What a quest asks, a line an objective: [text, colour]. progress: [[done, of], ...] once it
## is in your hand, [] before.
static func _asks(q: Dictionary, progress: Array) -> Array:
	var out := []
	for i in (q.objectives as Array).size():
		var o: Dictionary = q.objectives[i]
		var text := ""
		match str(o.kind):
			"food":
				text = "%d portions of food, out of your pack" % int(o.n)
			"hand":
				text = "%s%s%s" % ["%d × " % int(o.n) if int(o.get("n", 1)) > 1 else "", ItemDb.display_name(str(o.item)), ", found this raid" if o.get("found", false) else ""]
			"kill":
				text = "%d of %s killed" % [int(o.n), HolyWar.name_of(str(o.faction))]
			"kill_boss":
				text = "%s killed" % FactionDb.BOSSES[str(o.boss)].name
			"burn":
				text = "The Sultan's store tent set alight"
		if i < progress.size():
			var p: Array = progress[i]
			out.append(["%s  (%d of %d)" % [text, p[0], p[1]], Palette.GOOD if p[0] >= p[1] else Palette.WARN])
		else:
			out.append([text, Palette.TEXT_DIM])
	return out


func _buttons(rows: Array) -> void:
	var row := UiKit.hbox(UiSpace.ROOMY)
	row.alignment = BoxContainer.ALIGNMENT_END
	for b: Array in rows:
		var button := UiKit.button(str(b[0]), b[1], TextSize.LEAD)
		button.custom_minimum_size = BUTTON
		button.pressed.connect(b[2])
		row.add_child(button)
	_box.add_child(row)


## His goods, each with its price out of your pack; and for the dragoman, silver for your valuables.
func _goods(war: HolyWar, kit: Loadout) -> void:
	var offers := WarDealing.offers(war, side)
	var worth := WarDealing.valuables_worth(kit) if side == FactionDb.MAMLUKS and war.deals(side) and int(war.next[side]) > 0 else 0
	if offers.is_empty() and worth <= 0:
		return
	_box.add_child(UiKit.label("His goods, for what is in your pack", TextSize.FINE, Palette.TEXT_DIM))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, minf(GOODS_HIGH, GOODS_ROW * (offers.size() + (1 if worth > 0 else 0))))
	_box.add_child(scroll)
	var list := UiKit.vbox(UiSpace.CLOSE)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for offer: Dictionary in offers:
		var row := UiKit.hbox(UiSpace.ROOMY)
		var price: Array[String] = []
		for id: String in offer.for:
			price.append("%d %s" % [int(offer.for[id]), ItemDb.display_name(id).to_lower()])
		var label := UiKit.label("%s, for %s" % [ItemDb.display_name(str(offer.item)), " and ".join(price)], TextSize.SMALL, Palette.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var why := WarDealing.why_not(offer, kit)
		var b := UiKit.button("Barter", Palette.GOOD, TextSize.SMALL)
		b.disabled = why != ""
		b.tooltip_text = why
		b.pressed.connect(func() -> void: buy_asked.emit(side, offer))
		row.add_child(b)
		list.add_child(row)
	if worth > 0:
		var row := UiKit.hbox(UiSpace.ROOMY)
		var label := UiKit.label("He will give %d silver for the valuables you carry." % worth, TextSize.SMALL, Palette.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var b := UiKit.button("Sell them", Palette.GOOD, TextSize.SMALL)
		b.pressed.connect(func() -> void: sell_asked.emit(side))
		row.add_child(b)
		list.add_child(row)


static func _assault_words(of_side: String) -> String:
	if of_side == FactionDb.THE_ORDER:
		return "Hear that horn? The Emir knows. Every man he has is coming over the heath for it, and he will lead them himself. Stand with the Preceptor before the church. If we hold, it is done."
	return "Hear that bell? The white brothers know. Every knight they have is coming out of that abbey for it, their Preceptor at their head. Stand with my lord before his pavilion. If we hold, it is done."


static func _gear_words(of_side: String) -> String:
	if of_side == FactionDb.THE_ORDER:
		return "The Preceptor bids me arm you as one of our own. A knight's harness, his helm, his shield and his hammer. You stood with us when they came. The Order does not forget it."
	return "My lord the Emir bids me dress you as one of the Sultan's own guard. Coat, helm, buckler, mace and sabre. You stood with us when they came. He does not forget it."


static func _castle_words(of_side: String) -> String:
	if of_side == FactionDb.THE_ORDER:
		return "We have what we came for, and we go home. But the Preceptor owes you a debt, and the Duke sits in that castle on stolen ground. Say the word and every brother here goes up the hill with you, once."
	return "The Sultan has his own again, and we go home. But my lord pays his debts, and he has no love for the lord of that castle. Say the word and every man here goes up the hill with you, once."
