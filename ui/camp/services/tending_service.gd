class_name TendingService
extends TraderService
## Whoever tends you (Campaign.tender) mends every wound for silver by the health mended. The one
## button for it is here, for this panel and the kit's too.


func _init(s: CampScreen) -> void:
	super(s)
	add_child(button(s))


## Have your wounds tended: greyed with why not when you are whole or short of silver.
static func button(screen: CampScreen) -> Button:
	var camp := screen.camp
	var cost := camp.tending_cost()
	var who := str(TraderDb.get_trader(camp.tender()).name)
	var why := "You are whole" if cost <= 0 else camp.can_afford({"silver": cost})
	var text := "You are whole" if cost <= 0 else "Have %s tend your wounds (%d silver)" % [who, cost]
	var b := UiKit.act(text, why)
	b.pressed.connect(func() -> void:
		if camp.tend_all():
			screen.toast("%s tends your wounds. It hurts, and then it does not." % who, Palette.GOOD)
			Game.save()
		screen.refresh())
	return b
