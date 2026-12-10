class_name RetrainingService
extends TraderService
## Sergeant Brand drills the habits out of you, for silver by your level: every talent point back
## (Campaign.retrain).


func _init(s: CampScreen) -> void:
	super(s)
	var p := camp.progress
	var cost := p.retrain_cost()
	var why := "You have no habits for him to drill out yet" if p.spent() == 0 else camp.can_afford({"silver": cost})
	var text := "Be drilled out of your habits (%d silver): every talent point back to spend again" % cost if p.spent() > 0 else why
	var b := UiKit.act(text, why, Palette.GOLD)
	if why == "":
		b.tooltip_text = "Old habits die hard: the price is %d silver a level." % Progress.RETRAIN_PER_LEVEL
	b.pressed.connect(func() -> void:
		if camp.retrain():
			screen.done("A week of drill in a day. Your talents are yours to choose again.", Palette.GOOD)
		else:
			screen.refresh())
	add_child(b)
