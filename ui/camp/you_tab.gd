class_name YouTab
extends VBoxContainer
## You: your level and the experience to the next, your ten skills grown by use (each with what it
## grows from and what each level gives), and the three paths of the talent tree, side by side, each
## talent with its ranks, locked until its tier opens, and a button to put a point in (Progress).

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", UiSpace.ROOMY)
	var p := camp.progress
	add_child(UiKit.heading("You", TextSize.SECTION))
	var head := UiKit.hbox(UiSpace.WIDE)
	head.add_child(UiKit.label("Level %d" % p.level, TextSize.SUBHEAD, Palette.TEXT))
	if p.level < Progress.MOST_LEVEL:
		head.add_child(_bar(float(p.xp) / Progress.xp_need(p.level), Palette.GOLD, "%d of %d experience to level %d: men killed, raids lived through, quests, building, captives freed." % [p.xp, Progress.xp_need(p.level), p.level + 1]))
	var free := p.points_free()
	head.add_child(UiKit.label("%d talent point%s to spend" % [free, "" if free == 1 else "s"] if free > 0 else "No talent points to spend", TextSize.COMPACT, Palette.GOOD if free > 0 else Palette.TEXT_DIM))
	add_child(head)
	add_child(UiKit.heading("Skills grow by use", TextSize.SUBHEAD))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiSpace.APART)
	grid.add_theme_constant_override("v_separation", UiSpace.CLOSE)
	for id in Progress.SKILLS:
		grid.add_child(_skill(id))
	add_child(grid)
	add_child(UiKit.heading("Talents", TextSize.SUBHEAD))
	add_child(UiKit.label("One point a level. A path's higher talents open as you put points into it. Sergeant Brand will drill the habits out of you again, for silver.", TextSize.FINE, Palette.TEXT_DIM, true))
	for path in TalentDb.ORDER:
		add_child(_path(path))


func _skill(id: String) -> Control:
	var p := camp.progress
	var lvl := p.skill_level(id)
	var v := UiKit.vbox(UiSpace.HAIR)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := UiKit.hbox(UiSpace.GAP)
	row.add_child(UiKit.label(str(Progress.SKILLS[id][0]), TextSize.COMPACT, Palette.TEXT))
	row.add_child(UiKit.label(str(lvl), TextSize.COMPACT, Palette.GOLD if lvl > 0 else Palette.TEXT_DIM))
	if lvl < Progress.SKILL_MOST:
		var from := Progress.skill_need(lvl)
		var to := Progress.skill_need(lvl + 1)
		row.add_child(_bar((float(p.skills.get(id, 0.0)) - from) / float(to - from), Palette.GOOD, ""))
	v.add_child(row)
	v.tooltip_text = "%s Each level: %s." % [Progress.SKILLS[id][1], Progress.SKILLS[id][2]]
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(UiKit.label("Each level: %s." % Progress.SKILLS[id][2], TextSize.FOOTNOTE, Palette.TEXT_DIM, true))
	return v


func _path(path: String) -> Control:
	var p := camp.progress
	var box := UiKit.panel(Palette.PANEL, Palette.BORDER)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(UiSpace.CLOSE)
	box.add_child(v)
	var def: Dictionary = TalentDb.PATHS[path]
	v.add_child(UiKit.label("%s, %s: %d points in it" % [def.name, def.says, p.spent_in(path)], TextSize.LEAD, Palette.EMBER))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiSpace.CLOSE)
	grid.add_theme_constant_override("v_separation", UiSpace.CLOSE)
	for t: Dictionary in def.talents:
		var cell := _talent(t)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
	v.add_child(grid)
	return box


func _talent(t: Dictionary) -> Control:
	var p := camp.progress
	var rank := p.rank(t.id)
	var why := p.why_not(t.id)
	var open := p.spent_in(TalentDb.path_of(t.id)) >= int(TalentDb.TIER_AT[int(t.tier) - 1])
	var col := Palette.GOLD if rank > 0 else (Palette.TEXT if open else Palette.TEXT_FAINT)
	var row := UiKit.panel(Palette.PANEL_HI if rank > 0 else Palette.PANEL, col.darkened(0.4))
	var h := UiKit.hbox(UiSpace.GAP)
	row.add_child(h)
	var v := UiKit.vbox(UiSpace.HAIR)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.label("%s  %d/%d" % [t.name, rank, int(t.ranks)], TextSize.COMPACT, col))
	v.add_child(UiKit.label(TalentDb.says(t) + (" (now: %s)" % TalentDb.says(t, rank) if rank > 0 and int(t.ranks) > 1 else ""), TextSize.FOOTNOTE, Palette.TEXT_DIM, true))
	if not open:
		v.add_child(UiKit.label("Opens at %d points in this path." % int(TalentDb.TIER_AT[int(t.tier) - 1]), TextSize.FOOTNOTE, Palette.TEXT_FAINT))
	h.add_child(v)
	if rank < int(t.ranks):
		var b := UiKit.act("Learn", why)
		b.pressed.connect(func() -> void:
			if p.take(t.id):
				screen.toast("You have it: %s." % t.name, Palette.GOOD)
				Game.save()
			screen.refresh())
		h.add_child(b)
	return row


func _bar(frac: float, col: Color, tip: String) -> Control:
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.value = clampf(frac, 0.0, 1.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(140, 8)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.modulate = col
	bar.tooltip_text = tip
	return bar
