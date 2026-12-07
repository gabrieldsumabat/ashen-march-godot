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


## The bands in their holds: each in its colour, with the hold it keeps, its leader and lieutenants,
## its strength, and its grudges (in red when it is you); a hold that stands empty says so, and who
## keeps the Reeve's Hall.
func _gangs() -> Control:
	var v := UiKit.vbox(UiSpace.CLOSE)
	v.add_child(UiKit.heading("The bands", TextSize.SECTION))
	v.add_child(UiKit.label("Four bands of hill men each keep a hold near Dunmere and send parties out to pick the land over. A hold pays its band through the raid; kill its leader and the band is broken.", TextSize.FINE, Palette.TEXT_DIM, true))
	var gangs := camp.world.gangs
	v.add_child(UiKit.label("Black Tom is dead. Someone else may be found in the Reeve's Hall." if gangs.tom_dead else "Black Tom keeps the Reeve's Hall.", TextSize.FINE, Palette.GOLD, true))
	for hold: String in Gangs.HOLDS:
		if gangs.at_hold(hold) == null:
			v.add_child(UiKit.label("%s stands empty." % Wording.sentence(Gangs.hold_name(hold)), TextSize.FINE, Palette.TEXT_DIM, true))
	for g in gangs.list:
		var colour := GangStyles.colour(g.style)
		var card := UiKit.panel(Palette.PANEL, Palette.BORDER, colour.lightened(0.25))
		var col := UiKit.vbox(UiSpace.TIGHT)
		card.add_child(col)
		var top := UiKit.hbox(UiSpace.GAP)
		top.add_child(UiKit.label(Wording.sentence(g.called()), TextSize.LEAD, colour.lightened(0.45)))
		top.add_child(UiKit.Pips.new(mini(5, 1 + int(g.renown / 6)), 5, colour.lightened(0.3)))
		top.add_child(UiKit.label("keep %s" % Gangs.hold_name(g.hold), TextSize.FINE, Palette.GOLD))
		col.add_child(top)
		var men := "Led by %s" % g.boss
		if not g.lieutenants.is_empty():
			men += "; %s" % ", ".join(g.lieutenants)
		col.add_child(UiKit.label("%s." % men, TextSize.FINE, Palette.TEXT_DIM, true))
		for gr in g.grudges:
			if gr == "player":
				col.add_child(UiKit.label("%s wants your blood." % g.boss, TextSize.FINE, Palette.BAD))
			elif gangs.by_who(gr):
				col.add_child(UiKit.label("Feuding with %s." % gangs.by_who(gr).called(), TextSize.FINE, Palette.WARN))
		v.add_child(card)
	return v
