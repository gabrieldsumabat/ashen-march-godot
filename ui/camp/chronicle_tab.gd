class_name ChronicleTab
extends VBoxContainer
## What the camp hears of the world (Chronicle), newest first and by day, each piece from whoever
## would hear it; then how things stand now: the Duke's Host and how well it knows you, the
## churches the Order and the Sultan's men fight over, and the gangs.

var screen: CampScreen
var camp: Campaign

const HOST_SAYS := {
	"unknown": "It does not know you are up there.",
	"armed": "It has heard of a deserter in the ruins.",
	"watched": "It is watching the ways out for you.",
	"hunted": "It is hunting you.",
	"captains": "The Duke has sent a captain after you by name.",
}


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", UiSpace.WIDE)
	add_child(_heard())
	add_child(UiKit.heading("How things stand", TextSize.TITLE))
	add_child(_host())
	var church := _churches()
	if church:
		add_child(church)
	add_child(_gangs())


## The news, by day, newest first: who told it, in their colour, and what they said.
func _heard() -> Control:
	var v := UiKit.vbox(UiSpace.CLOSE)
	v.add_child(UiKit.heading("What the camp hears", TextSize.TITLE))
	if camp.chronicle.entries.is_empty():
		v.add_child(UiKit.label("Nothing yet. News comes down the steps with the nights and the raids.", TextSize.SMALL, Palette.TEXT_FAINT, true))
	var day := -1
	for e in camp.chronicle.entries:
		if int(e.day) != day:
			day = int(e.day)
			v.add_child(UiKit.label("Day %d" % day, TextSize.FINE, Palette.TEXT_FAINT))
		var row := UiKit.panel(Palette.PANEL, Palette.BORDER, Palette.trader(e.teller))
		var h := UiKit.hbox(UiSpace.GAP)
		row.add_child(h)
		h.add_child(TraderFace.make(str(e.teller), 30))
		var said := UiKit.label(Talk.rumour(e), TextSize.COMPACT, Palette.TEXT, true)
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(said)
		v.add_child(row)
	return v


## How well the Duke's Host knows you (HostNotice): its stage in words and a bar, what it means for
## your next raid, and the captain it has sent for you.
func _host() -> Control:
	var n := camp.world.notice
	var v := UiKit.vbox(UiSpace.TIGHT)
	v.add_child(UiKit.heading("The Duke's Host", TextSize.SECTION))
	var stage := n.stage()
	var col := Palette.TEXT_DIM if stage == "unknown" else (Palette.WARN if stage in ["armed", "watched"] else Palette.BAD)
	v.add_child(UiKit.label(str(HOST_SAYS[stage]), TextSize.COMPACT, col, true))
	var bar := ProgressBar.new()
	bar.max_value = 100.0
	bar.value = n.level
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(260, 10)
	bar.modulate = col
	bar.tooltip_text = "How well the Host knows you: %d of 100. Every man of it you kill and every one who sees you and lives adds to it; each quiet day takes a little off; each time you fall, half of it goes." % roundi(n.level)
	v.add_child(bar)
	var next := PackedStringArray()
	if n.at_least("armed"):
		next.append("its men come in mail and helms")
	if n.gates_held() > 0:
		next.append("%d way%s out held against you" % [n.gates_held(), "" if n.gates_held() == 1 else "s"])
	if n.hunts():
		next.append("a hunting party comes in after you")
	elif n.at_least("hunted"):
		next.append("break through a way out it holds, and it will hunt you")
	if n.captain_comes():
		next.append("%s comes for you with his men" % (str(n.captain.name) if not n.captain.is_empty() else "a captain"))
	if not next.is_empty():
		v.add_child(UiKit.label("Next time: " + "; ".join(next) + ".", TextSize.FINE, Palette.TEXT_DIM, true))
	return v


## Who holds each church the Order of the White Hart and the Sultan's men fight over (ChurchWar),
## and where you stand with each (Standing; Brother Anselm speaks for you). null if none is fought over.
func _churches() -> Control:
	var held: Array[String] = []
	for map_id in MapDb.ORDER:
		if camp.world.church_holder(map_id) != "":
			held.append(map_id)
	if held.is_empty():
		return null
	var v := UiKit.vbox(UiSpace.TIGHT)
	v.add_child(UiKit.heading("The churches", TextSize.SECTION))
	for map_id in held:
		var holder := camp.world.church_holder(map_id)
		v.add_child(UiKit.label("%s: held by %s, %s coming against it." % [MapDb.get_map(map_id).name, FactionDb.called(holder), FactionDb.called(Standing.rival(holder))], TextSize.SMALL, Palette.faction(holder), true))
	for side in Standing.SIDES:
		v.add_child(UiKit.label("%s: %s." % [FactionDb.FACTIONS[side].name, Standing.SAYS[camp.standing.band(side)]], TextSize.FINE, Palette.TEXT_DIM))
	return v


## The four gangs: each in its colour, with its boss and lieutenants, its strength, what it comes
## for, whether it holds the Reeve's Hall, and its grudges (in red when it is you).
func _gangs() -> Control:
	var v := UiKit.vbox(UiSpace.CLOSE)
	v.add_child(UiKit.heading("The gangs", TextSize.SECTION))
	v.add_child(UiKit.label("Four bands of hill men pick the ruins over. They grow when their parties get away, feud, and swallow each other.", TextSize.FINE, Palette.TEXT_DIM, true))
	var gangs := camp.world.gangs
	for g in gangs.list:
		var colour := GangStyles.colour(g.style)
		var card := UiKit.panel(Palette.PANEL, Palette.BORDER, colour.lightened(0.25))
		var col := UiKit.vbox(UiSpace.TIGHT)
		card.add_child(col)
		var top := UiKit.hbox(UiSpace.GAP)
		top.add_child(UiKit.label(Wording.sentence(g.called()), TextSize.LEAD, colour.lightened(0.45)))
		top.add_child(UiKit.Pips.new(mini(5, 1 + int(g.renown / 6)), 5, colour.lightened(0.3)))
		if g.holds_hall:
			top.add_child(UiKit.label("hold the Reeve's Hall", TextSize.FINE, Palette.GOLD))
		col.add_child(top)
		var men := "Led by %s" % g.boss
		if not g.lieutenants.is_empty():
			men += "; %s" % ", ".join(g.lieutenants)
		col.add_child(UiKit.label("%s. They come for %s." % [men, FactionDb.seeking(str(g.wants()[0]))], TextSize.FINE, Palette.TEXT_DIM, true))
		for gr in g.grudges:
			if gr == "player":
				col.add_child(UiKit.label("%s wants your blood." % g.boss, TextSize.FINE, Palette.BAD))
			elif gangs.by_who(gr):
				col.add_child(UiKit.label("Feuding with %s." % gangs.by_who(gr).called(), TextSize.FINE, Palette.WARN))
		v.add_child(card)
	return v
