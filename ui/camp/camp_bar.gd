class_name CampBar
extends HBoxContainer
## The camp's top bar: the day, silver, mouths, food and the journey as meters, the party in a
## co-op camp, and waiting a day or leaving for the menu.

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", UiSpace.APART)


func rebuild() -> void:
	UiKit.clear(self)
	add_child(UiKit.title("ASHEN MARCH", TextSize.TITLE))
	var badge := UiKit.label(str(RunMode.BADGES[camp.mode]), TextSize.COMPACT, Palette.BAD if camp.mode == RunMode.HARDCORE else Palette.TEXT_DIM)
	badge.tooltip_text = str(RunMode.RULES[camp.mode])
	badge.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(badge)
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
	add_child(UiKit.spacer())
	if Net.is_on():
		_party()
	var wait := UiKit.button("Wait a day", Palette.TEXT_DIM, TextSize.SMALL)
	wait.tooltip_text = "Stay in the cellar. Everyone still eats."
	wait.pressed.connect(func() -> void:
		screen.overlays.show_report("The day passes in the cellar", Game.wait_a_day(), Palette.TEXT))
	add_child(wait)
	var menu := UiKit.button("Menu", Palette.TEXT_DIM, TextSize.SMALL)
	menu.tooltip_text = "The main menu: settings, a new game, quitting. The campaign is saved."
	menu.pressed.connect(Game.to_menu)
	add_child(menu)


## Co-op: who is in the party (each in their colour), and leaving it.
func _party() -> void:
	var names := PackedStringArray()
	for m in Net.roster:
		names.append(str(m.name))
	var text := ("Hosting · " if Net.hosting() else "Party · ") + (" · ".join(names) if not names.is_empty() else Net.note)
	if Net.hosting() and Net.lobby.guest_names().is_empty():
		text = "Hosting · waiting for the others (%s)" % Net.note.trim_suffix(".").to_lower()
	var l := UiKit.label(text, TextSize.COMPACT, Palette.COLD)
	l.tooltip_text = "Co-op: your party goes up together. The host's days, quests and factions move on; each keeps their own kit."
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(l)
	var leave := UiKit.button("Leave the party", Palette.TEXT_DIM, TextSize.SMALL)
	leave.pressed.connect(func() -> void:
		Net.leave()
		screen.refresh())
	add_child(leave)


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
	add_child(h)
