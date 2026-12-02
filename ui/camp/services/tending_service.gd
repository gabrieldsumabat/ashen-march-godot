class_name TendingService
extends TraderService
## Brother Anselm tends your wounds, as in the browser version: all of them, for silver by the
## health he mends.


func _init(s: CampScreen) -> void:
	super(s)
	var cost := camp.tending_cost()
	var b := UiKit.button("Have your wounds tended (%d silver)" % cost if cost > 0 else "You are whole", Palette.GOOD if cost > 0 and camp.coin >= cost else Palette.TEXT_FAINT, TextSize.COMPACT)
	b.disabled = cost <= 0 or camp.coin < cost
	b.pressed.connect(func() -> void:
		if camp.tend_all():
			_done("He works in silence. It hurts, and then it does not.", Palette.GOOD))
	add_child(b)
