class_name RaidTab
extends VBoxContainer
## Going up: the one ground you raid, in full (its danger, raid length, today's sky and word from
## the hills, who holds it in faction colours, how much is left to find), what you go up with, and
## the button. You come up from the alehouse cellar and it is the only way back down.

static var map_id := ""
static var start_id := ""
var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	map_id = MapDb.built()[0]
	start_id = str(MapDb.get_map(map_id).starts[0].id)
	add_theme_constant_override("separation", UiSpace.ROOMY)
	add_child(UiKit.heading("Where you go", TextSize.SECTION))
	add_child(_map_card(map_id))
	add_child(_go_column())


func _map_card(id: String) -> Control:
	var m := MapDb.get_map(id)
	var tier_col: Color = [Palette.GOOD, Palette.WARN, Palette.BAD][int(m.tier) - 1]
	var card := UiKit.panel(Palette.PANEL_HI, Palette.BORDER, tier_col)
	var v := UiKit.vbox(UiSpace.CLOSE)
	card.add_child(v)
	v.add_child(UiKit.label(m.name, TextSize.TITLE, Palette.TEXT))
	v.add_child(UiKit.label(m.sub, TextSize.SMALL, Palette.TEXT_DIM))
	var facts := UiKit.hbox(UiSpace.WIDE)
	facts.add_child(UiKit.Pips.new(int(m.tier), 3, tier_col))
	var len := UiKit.hbox(UiSpace.TIGHT)
	len.add_child(Icons.Glyph.new("hourglass", Palette.TEXT_DIM, 14))
	len.add_child(UiKit.label("%d min" % int(m.minutes), TextSize.SMALL, Palette.TEXT_DIM))
	facts.add_child(len)
	v.add_child(facts)
	v.add_child(UiKit.label(m.blurb, TextSize.FINE, Palette.TEXT_DIM, true))
	var wx: Dictionary = Weather.KINDS[Weather.for_day(id, camp.day)]
	v.add_child(UiKit.label("Sky: %s. %s" % [wx.name, wx.text], TextSize.FINE, Palette.COLD, true))
	var ev := Weather.event_for_day(id, camp.day)
	if ev != "none":
		v.add_child(UiKit.label("Word from the hills: %s. %s" % [Weather.EVENTS[ev].name, Weather.EVENTS[ev].text], TextSize.FINE, Palette.WARN, true))
	v.add_child(UiKit.label("Who holds it", TextSize.SMALL, Palette.TEXT))
	var presence := camp.world.presence_for_raid(id, camp.day)
	for f in FactionDb.ORDER:
		var w := float(presence.get(f, 0.0))
		if w <= 0.01:
			continue
		var row := UiKit.hbox(UiSpace.CLOSE)
		var name := UiKit.label(FactionDb.faction_name(f), TextSize.FINE, Palette.faction(f))
		name.custom_minimum_size.x = 170
		row.add_child(name)
		var bar := UiKit.Meter.new(130, 10)
		bar.colour = Palette.faction(f)
		bar.set_value(w, 1.0)
		row.add_child(bar)
		v.add_child(row)
	var left := camp.world.abundance_of(id)
	var loot := UiKit.hbox(UiSpace.CLOSE)
	loot.add_child(UiKit.label("Left to find", TextSize.FINE, Palette.TEXT))
	var lm := UiKit.Meter.new(130, 10)
	lm.set_value(left, 1.0, "")
	loot.add_child(lm)
	v.add_child(loot)
	return card


func _go_column() -> Control:
	var col := UiKit.vbox(UiSpace.GAP)
	var m := MapDb.get_map(map_id)
	col.add_child(UiKit.label("You come up by %s, in the middle of the village. It is the only way back down, it is always open, and nobody follows you into it." % Wording.mid(str(m.starts[0].name)), TextSize.FINE, Palette.TEXT_DIM, true))
	var ready := ReadyCheck.of(camp.loadout, Body.from_fractions(camp.wounds))
	var checked := UiKit.panel(Palette.PANEL, Palette.BORDER, ReadyList.SEAL[ReadyCheck.worst(ready)])
	var lines := UiKit.vbox(UiSpace.CLOSE)
	lines.add_child(UiKit.title("What you go up with", TextSize.LEAD))
	lines.add_child(ReadyList.new(ready, 14))
	checked.add_child(lines)
	col.add_child(checked)
	if camp.departed:
		col.add_child(UiKit.label("You have already set out. Start a new game to play again.", TextSize.SMALL, Palette.GOOD, true))
	if Net.guesting():
		col.add_child(UiKit.label("You are in %s's party: when they go up, you go with them, to the way in they choose." % Net.name_of(0), TextSize.COMPACT, Palette.COLD, true))
		return col
	if Net.hosting():
		col.add_child(UiKit.label("Your party goes up with you: %s." % (", ".join(Net.lobby.guest_names()) if not Net.lobby.guest_names().is_empty() else "nobody has joined yet"), TextSize.SMALL, Palette.COLD, true))
	var go := UiKit.button({ReadyCheck.GOOD: "Go up", ReadyCheck.WARN: "Go up as you are", ReadyCheck.BAD: "Go up anyway"}[ReadyCheck.worst(ready)], ReadyList.SEAL[ReadyCheck.worst(ready)], TextSize.TITLE)
	go.custom_minimum_size.y = 56
	go.disabled = camp.departed
	go.pressed.connect(func() -> void:
		Game.save()
		Game.begin_raid(map_id, start_id))
	col.add_child(go)
	return col

