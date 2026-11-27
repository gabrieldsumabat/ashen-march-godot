class_name RetrainingService
extends TraderService
## Sergeant Brand drills the habits out of you, for silver by your level: every talent point back.


func _init(s: CampScreen) -> void:
	super(s)
	var p := camp.progress
	var cost := p.retrain_cost()
	var b := UiKit.button("Be drilled out of your habits (%d silver): every talent point back to spend again" % cost if p.spent() > 0 else "You have no habits for him to drill out yet", Palette.GOLD if p.spent() > 0 and camp.coin >= cost else Palette.BORDER, 13)
	b.disabled = p.spent() == 0 or camp.coin < cost
	b.tooltip_text = "Old habits die hard: the price is %d silver a level." % Progress.RETRAIN_PER_LEVEL
	b.pressed.connect(func() -> void:
		if camp.coin >= cost and p.spent() > 0:
			camp.coin -= cost
			p.retrain()
			_done("A week of drill in a day. Your talents are yours to choose again.", Palette.GOOD)
		else:
			screen.refresh())
	add_child(b)
