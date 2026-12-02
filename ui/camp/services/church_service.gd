class_name ChurchService
extends TraderService
## Brother Anselm has the ear of both sides at the church: where you stand with each and what each
## wants of you, the relics he can carry to either, and the casket (Standing).


func _init(s: CampScreen) -> void:
	super(s)
	add_child(UiKit.label("The church", TextSize.SUBHEAD, Palette.trader("anselm")))
	add_child(UiKit.label("The Order of the White Hart and the Sultan's men both hear him out. He will carry word, and relics, to either.", TextSize.FINE, Palette.TEXT_DIM, true))
	for map_id in MapDb.ORDER:
		var holder := camp.world.church_holder(map_id)
		if holder != "":
			add_child(UiKit.label("%s holds the church at %s." % [Wording.sentence(FactionDb.called(holder)), MapDb.get_map(map_id).name], TextSize.FINE, Palette.faction(holder)))
	for side in Standing.SIDES:
		var band := camp.standing.band(side)
		var col := Palette.BAD if band == "hostile" else (Palette.GOOD if band in ["friendly", "sworn"] else Palette.WARN)
		add_child(UiKit.label("%s: %s (%d)" % [FactionDb.FACTIONS[side].name, Standing.SAYS[band], int(camp.standing.score[side])], TextSize.COMPACT, col))
		add_child(UiKit.label(camp.standing.errand_text(side), TextSize.FINE, Palette.TEXT_DIM, true))
	if camp.owned("gilded_casket") > 0:
		add_child(_casket_row())
	for it in camp.stash.items() + camp.loadout.all_items():
		if int(it.def().get("relic", 0)) > 0:
			add_child(_relic_row(it))


func _relic_row(it: Item) -> Control:
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var h := UiKit.hbox(UiSpace.ROOMY)
	row.add_child(h)
	h.add_child(ItemTile.new(it))
	var label := UiKit.label("%s: worth %d with whichever side has it, and half that against the other." % [it.display_name(), int(it.def().relic)], TextSize.SMALL, Palette.TEXT, true)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(label)
	for side in Standing.SIDES:
		var b := UiKit.button("To %s" % Standing.name_of(side), Palette.faction(side), TextSize.SMALL)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void:
			if camp.send_relic(it, side):
				_done("Brother Anselm takes the %s to %s." % [it.display_name().to_lower(), Standing.name_of(side)], Palette.GOOD)
			else:
				screen.refresh())
		h.add_child(b)
	return row


func _casket_row() -> Control:
	var row := UiKit.panel(Palette.PANEL, Palette.GOLD)
	var v := UiKit.vbox(UiSpace.CLOSE)
	row.add_child(v)
	v.add_child(UiKit.label("The Gilded Casket. Whoever has it owes you a great deal, and the other side will not forgive you. Given to the Sultan's men, their errand is done and they go home; given back to the Order, the Sultan's men come on harder.", TextSize.SMALL, Palette.TEXT, true))
	var h := UiKit.hbox(UiSpace.ROOMY)
	v.add_child(h)
	for side in Standing.SIDES:
		var b := UiKit.button("Give it to %s" % Standing.name_of(side), Palette.faction(side), TextSize.COMPACT)
		b.pressed.connect(func() -> void:
			if camp.give_casket(side):
				_done("Brother Anselm takes the casket to %s himself." % Standing.name_of(side), Palette.GOLD)
			else:
				screen.refresh())
		h.add_child(b)
	return row
