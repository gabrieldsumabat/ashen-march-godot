class_name RaidTab
extends VBoxContainer
## Choosing where to go: a row of the places, then the chosen one in full (its danger, raid
## length, today's sky and word from the hills, who holds it in faction colours, how much is left
## to find). Then where to come in, and going up. Below, the gangs in the hills: who leads them, how strong they are,
## what they come for, and who they hold a grudge against.

static var map_id := ""
static var start_id := ""
var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	if map_id == "" or not map_id in MapDb.open_maps(camp.journey.cart_stage):
		map_id = MapDb.open_maps(camp.journey.cart_stage)[0]
		start_id = str(MapDb.get_map(map_id).starts[0].id)
	add_theme_constant_override("separation", 10)
	add_child(UiKit.label("Where to go", 19, Palette.EMBER))
	add_child(_places())
	add_child(_map_card(map_id))
	add_child(_go_column())
	add_child(_host())
	add_child(_gangs())
	var church := _churches()
	if church:
		add_child(church)


## The maps, each a button; those not open yet are greyed, and a line under them says what opens
## each (the cart's stage, MapDb.shut_because).
func _places() -> Control:
	var v := UiKit.vbox(4)
	var row := UiKit.hbox(6)
	v.add_child(row)
	for id in MapDb.ORDER:
		var m := MapDb.get_map(id)
		var shut := MapDb.shut_because(id, camp.journey.cart_stage)
		var tier_col: Color = [Palette.GOOD, Palette.WARN, Palette.BAD][int(m.tier) - 1]
		var b := UiKit.button(m.name, Palette.EMBER if id == map_id else tier_col.darkened(0.3), 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = shut != ""
		b.tooltip_text = shut
		if shut != "":
			v.add_child(UiKit.label("%s: %s" % [m.name, shut], 12, Palette.COLD))
		b.pressed.connect(func() -> void:
			map_id = id
			start_id = m.starts[0].id
			screen.refresh())
		row.add_child(b)
	return v


func _map_card(id: String) -> Control:
	var m := MapDb.get_map(id)
	var tier_col: Color = [Palette.GOOD, Palette.WARN, Palette.BAD][int(m.tier) - 1]
	var card := UiKit.panel(Palette.PANEL_HI, Palette.BORDER, tier_col)
	var v := UiKit.vbox(6)
	card.add_child(v)
	v.add_child(UiKit.label(m.name, 20, Palette.TEXT))
	v.add_child(UiKit.label(m.sub, 13, Palette.TEXT_DIM))
	var facts := UiKit.hbox(12)
	facts.add_child(UiKit.Pips.new(int(m.tier), 3, tier_col))
	var len := UiKit.hbox(4)
	len.add_child(Icons.Glyph.new("hourglass", Palette.TEXT_DIM, 14))
	len.add_child(UiKit.label("%d min" % int(m.minutes), 13, Palette.TEXT_DIM))
	facts.add_child(len)
	v.add_child(facts)
	v.add_child(UiKit.label(m.blurb, 12, Palette.TEXT_DIM, true))
	var wx: Dictionary = Weather.KINDS[Weather.for_day(id, camp.day)]
	v.add_child(UiKit.label("Sky: %s. %s" % [wx.name, wx.text], 12, Palette.COLD, true))
	var ev := Weather.event_for_day(id, camp.day)
	if ev != "none":
		v.add_child(UiKit.label("Word from the hills: %s. %s" % [Weather.EVENTS[ev].name, Weather.EVENTS[ev].text], 12, Palette.WARN, true))
	v.add_child(UiKit.label("Who holds it", 13, Palette.TEXT))
	var presence := camp.world.presence_for_raid(id, camp.day)
	for f in FactionDb.ORDER:
		var w := float(presence.get(f, 0.0))
		if w <= 0.01:
			continue
		var row := UiKit.hbox(6)
		var name := UiKit.label(FactionDb.faction_name(f), 12, Palette.faction(f))
		name.custom_minimum_size.x = 170
		row.add_child(name)
		var bar := UiKit.Meter.new(130, 10)
		bar.colour = Palette.faction(f)
		bar.set_value(w, 1.0)
		row.add_child(bar)
		v.add_child(row)
	var left := camp.world.abundance_of(id)
	var loot := UiKit.hbox(6)
	loot.add_child(UiKit.label("Left to find", 12, Palette.TEXT))
	var lm := UiKit.Meter.new(130, 10)
	lm.set_value(left, 1.0, "")
	loot.add_child(lm)
	v.add_child(loot)
	return card


func _go_column() -> Control:
	var col := UiKit.vbox(8)
	var m := MapDb.get_map(map_id)
	col.add_child(UiKit.label("Come in by", 16, Palette.EMBER))
	var ways := HFlowContainer.new()
	ways.add_theme_constant_override("h_separation", 6)
	ways.add_theme_constant_override("v_separation", 6)
	for s in m.starts:
		var b := UiKit.button(s.name, Palette.EMBER if s.id == start_id else Palette.BORDER, 14)
		var sid: String = s.id
		b.pressed.connect(func() -> void:
			start_id = sid
			screen.refresh())
		ways.add_child(b)
	col.add_child(ways)
	col.add_child(UiKit.label("The road you come in by won't be open to leave by. The Old Road past the Reeve's Hall always is.", 12, Palette.TEXT_DIM, true))
	var weapon := camp.loadout.item_in("weapon")
	if weapon == null:
		col.add_child(UiKit.label("You have no weapon: you'll go up with a hatchet's worth of luck.", 13, Palette.BAD, true))
	col.add_child(UiKit.label("At risk: %d silver of kit" % int(camp.loadout.total_value() - camp.loadout.pouch.total_value()), 13, Palette.WARN))
	if camp.departed:
		col.add_child(UiKit.label("You have already set out. Start a new game to play again.", 13, Palette.GOOD, true))
	var go := UiKit.button("Go up", Palette.EMBER, 20)
	go.custom_minimum_size.y = 56
	go.disabled = camp.departed
	go.pressed.connect(func() -> void:
		Game.save()
		Game.begin_raid(map_id, start_id))
	col.add_child(go)
	return col


## The four gangs: each in its colour, with its boss and lieutenants, its strength, what it comes
## for, whether it holds the Reeve's Hall, and its grudges (in red when it is you).
## How well the Duke's Host knows you (HostNotice): its stage in words and a bar, what it means for
## your next raid, and the captain it has sent for you.
func _host() -> Control:
	var n := camp.world.notice
	var v := UiKit.vbox(4)
	v.add_child(UiKit.label("The Duke's Host", 19, Palette.EMBER))
	var stage := n.stage()
	var col := Palette.TEXT_DIM if stage == "unknown" else (Palette.WARN if stage in ["armed", "watched"] else Palette.BAD)
	v.add_child(UiKit.label(str(HOST_SAYS[stage]), 14, col, true))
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
		next.append("a hunting party with hounds comes in after you")
	elif n.at_least("hunted"):
		next.append("break through a way out it holds, and it will hunt you")
	if n.captain_comes():
		next.append("%s comes for you with his men" % (str(n.captain.name) if not n.captain.is_empty() else "a captain"))
	if not next.is_empty():
		v.add_child(UiKit.label("Next time: " + "; ".join(next) + ".", 12, Palette.TEXT_DIM, true))
	return v


const HOST_SAYS := {
	"unknown": "It does not know you are up there.",
	"armed": "It has heard of a deserter in the ruins.",
	"watched": "It is watching the ways out for you.",
	"hunted": "It is hunting you.",
	"captains": "The Duke has sent a captain after you by name.",
}

## Who holds each church the Order of the White Hart and the Sultan's men fight over (ChurchWar),
## and where you stand with each (Standing; Brother Anselm speaks for you). null if none is fought over.
func _churches() -> Control:
	var held: Array[String] = []
	for map_id in MapDb.ORDER:
		if camp.world.church_holder(map_id) != "":
			held.append(map_id)
	if held.is_empty():
		return null
	var v := UiKit.vbox(4)
	v.add_child(UiKit.label("The churches", 19, Palette.EMBER))
	for map_id in held:
		var holder := camp.world.church_holder(map_id)
		v.add_child(UiKit.label("%s: held by %s, %s coming against it." % [MapDb.get_map(map_id).name, FactionDb.called(holder), FactionDb.called(Standing.rival(holder))], 13, Palette.faction(holder), true))
	for side in Standing.SIDES:
		v.add_child(UiKit.label("%s: %s." % [FactionDb.FACTIONS[side].name, Standing.SAYS[camp.standing.band(side)]], 12, Palette.TEXT_DIM))
	return v


func _gangs() -> Control:
	var v := UiKit.vbox(6)
	v.add_child(UiKit.label("The gangs", 19, Palette.EMBER))
	v.add_child(UiKit.label("Four bands of hill men pick the ruins over. They grow when their parties get away, feud, and swallow each other.", 12, Palette.TEXT_DIM, true))
	var gangs := camp.world.gangs
	for g in gangs.list:
		var colour := GangStyles.colour(g.style)
		var card := UiKit.panel(Palette.PANEL, Palette.BORDER, colour.lightened(0.25))
		var col := UiKit.vbox(3)
		card.add_child(col)
		var top := UiKit.hbox(8)
		top.add_child(UiKit.label(Wording.sentence(g.called()), 16, colour.lightened(0.45)))
		top.add_child(UiKit.Pips.new(mini(5, 1 + int(g.renown / 6)), 5, colour.lightened(0.3)))
		if g.holds_hall:
			top.add_child(UiKit.label("hold the Reeve's Hall", 12, Palette.GOLD))
		col.add_child(top)
		var men := "Led by %s" % g.boss
		if not g.lieutenants.is_empty():
			men += "; %s" % ", ".join(g.lieutenants)
		col.add_child(UiKit.label("%s. They come for %s." % [men, FactionDb.seeking(str(g.wants()[0]))], 12, Palette.TEXT_DIM, true))
		for gr in g.grudges:
			if gr == "player":
				col.add_child(UiKit.label("%s wants your blood." % g.boss, 12, Palette.BAD))
			elif gangs.by_who(gr):
				col.add_child(UiKit.label("Feuding with %s." % gangs.by_who(gr).called(), 12, Palette.WARN))
		v.add_child(card)
	return v
