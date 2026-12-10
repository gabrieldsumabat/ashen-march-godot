class_name ChurchService
extends TraderService
## Brother Anselm on the holy war (HolyWar): how each side stands to you and what its man has
## for you. Its business is done at the two bases, in a raid, by your own hand; all he does from
## here is make your peace with a side you came to blows with, once, for a blood price.


func _init(s: CampScreen) -> void:
	super(s)
	add_child(UiKit.label("The holy war", TextSize.SUBHEAD, Palette.trader("anselm")))
	add_child(UiKit.label("The Order of the White Hart keeps St Osyth's Abbey. The Sultan's men are camped on the heath south of it. Each has a man there who will deal with you, and nowhere else: what he asks is taken from him and handed in to him.", TextSize.FINE, Palette.TEXT_DIM, true))
	for side: String in HolyWar.SIDES:
		var stance := camp.war.stance(side)
		var col := Palette.BAD if stance == HolyWar.ENEMY else (Palette.GOOD if stance in [HolyWar.OPEN, HolyWar.YOURS] else Palette.TEXT_DIM)
		add_child(UiKit.label("%s: %s." % [FactionDb.FACTIONS[side].name, HolyWar.SAYS[stance]], TextSize.COMPACT, col))
		var errand := camp.war.errand_text(side)
		if errand != "":
			add_child(UiKit.label(errand, TextSize.FINE, Palette.TEXT_DIM, true))
		if camp.war.can_mend(side):
			add_child(_blood_price_row(side))
	if camp.owned(WarQuests.CASKET) > 0:
		add_child(UiKit.label("The Gilded Casket is in your keeping. It can lie here as long as you like. It goes by your own hand, to the commander you fetched it for.", TextSize.SMALL, Palette.GOLD, true))


func _blood_price_row(side: String) -> Control:
	var row := UiKit.panel(Palette.PANEL, Palette.BORDER)
	var h := UiKit.hbox(UiSpace.ROOMY)
	row.add_child(h)
	var label := UiKit.label("You have their blood on you. I can make it good, friend, once: %d silver, and they will let you in again." % HolyWar.BLOOD_PRICE, TextSize.SMALL, Palette.TEXT, true)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(label)
	var b := UiKit.button("Pay %s" % HolyWar.name_of(side), Palette.faction(side), TextSize.SMALL)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = camp.coin < HolyWar.BLOOD_PRICE
	b.pressed.connect(func() -> void:
		if camp.pay_blood_price(side):
			screen.done("Brother Anselm takes the silver to %s." % HolyWar.name_of(side), Palette.GOOD)
		else:
			screen.refresh())
	h.add_child(b)
	return row
