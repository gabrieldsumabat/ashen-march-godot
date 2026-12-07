class_name RaidHud
extends Control
## The raid's HUD. It tells you about yourself and leaves the village to your eyes and ears: no
## compass, no list of ways out and no log of what the parties in the village are doing. The user
## (2026-12-01): "I want the player to discover whats going on based on their visual and sound
## cues instead and rely on opening the map to direct themselves."
##   clock       white, amber once the rules of dusk are on, red in the last two minutes
##   speech      what a man near you says, up in the sky, in his side's colour
##   notice      one line on what you have just done or what has just happened to your own body
##   prompt      what E will do, in the colour of what it offers
##   body        the seven parts as a surgeon's figure on vellum (BodyFigure): verdigris whole,
##               ochre hurt, vermilion badly hurt, black ruined; drops for bleeding, a crack for a
##               break; what is wrong beside it in words, hunger and thirst among them. No numbers.
##   breath      a long bar along the bottom of the screen, the colour of vellum, vermilion when nearly spent
##   map (M)     the parchment map: the places named, the ways out you can use (green: open,
##               amber: at a price), where a quest wants you, and you as an arrow
##   enemy       the one under your crosshair, named in their faction's colour, top left, with the
##               figure of his body as yours is drawn: where he is hurt, so you can choose where to strike
## Positions are pixels from an edge, or shares of the screen's height (_AT, _HIGH).

const USABLE: Array[String] = ["open", "conditional"]   # the states of a way out the map shows

# How long things last, and when they fade.
const SPEECH_LIFE := 5.0
const SPEECH_FADE := 1.2
const SPEECH_MOST := 2
const NOTICE_LIFE := 6.0
const NOTICE_FADE := 1.5
const PLACE_LIFE := 3.0
const HURRY_SECONDS := 120.0   # the clock goes red in the last two minutes

# Along the top: the clock, the name of the place, what men say.
const CLOCK_Y := 26.0
const CLOCK_ICON_AT := Vector2(-58, -6)   # from the clock's middle
const CLOCK_ICON := 22.0
const CLOCK_TEXT_AT := Vector2(-40, 2)
const PLACE_Y := 150.0
const SPEECH_HIGH := 0.24   # the first line of speech, as a share of the screen down: up in the sky, under a place's name
const SPEECH_STEP := 26.0

# At the middle of the screen.
const CROSSHAIR_RADIUS := 2.0
const NOTICE_HIGH := 0.74
const PROMPT_HIGH := 0.62
const PROMPT_HEIGHT := 34.0
const PROMPT_PAD := 28.0
const PROMPT_TEXT_AT := Vector2(14, 23)
const USE_HIGH := 0.72
const USE_WIDE := 260.0
const USE_THICK := 8.0
const USE_FRAME := 2.0
const EXTRACT_BELOW := 90.0   # from the middle of the screen
const EXTRACT_RADIUS := 30.0
const EXTRACT_THICK := 7.0
const EXTRACT_CAPTION_BELOW := 56.0
const ENDING_HIGH := 0.42

# Bottom left, under the figure of your body: the keys.
const LEFT := HudVitals.LEFT
const LEGEND_LIFT := 16.0
const LEGEND_FADE := 0.45

# The parchment map.
const MAP_SIZE := 0.82     # of the screen's shorter side
const MAP_MARK := 9.0      # pixels: the radius of a way out marked on the map
const MAP_PAPER_MARGIN := 14.0
const MAP_FRAME_MARGIN := 8.0
const MAP_PLACE_ORIGIN := Vector2(3, 11)   # a label's back, from the left of its text and the text's line
const MAP_PLACE_GROW := Vector2(6, 15)     # and how much wider and taller than the text it is
const MAP_ZONE_ORIGIN := Vector2(4, 12)
const MAP_ZONE_GROW := Vector2(8, 17)
const MAP_EYE := 20.0
const MAP_EXIT_NAME_WIDE := 220.0
const MAP_EXIT_NAME_ABOVE := 40.0   # a name goes above its mark when the mark is lower than this on the map
const MAP_EXIT_NAME_GAP := Vector2(-6, 15)   # above, and below
const MAP_ARROW := Vector2(15, 11)    # the arrow that is you: how long, how wide
const MAP_ARROW_RIM := 4.0
const MAP_ARROW_TAIL := 0.3
const MAP_ARROW_SPREAD := 2.5         # radians
const MAP_YOU_AT := Vector2(-30, 30)
const MAP_YOU_WIDE := 60.0

var scene: RaidScene
var _speech: Array[Dictionary] = []
var _notice := {}
var _place := ""
var _place_t := 0.0
var show_map := false
var _map_tex: ImageTexture
var _beat := 0.0
var _legend := ""
var _legend_of := 0   # the keys the legend was written for


func setup(raid_scene: RaidScene) -> void:
	scene = raid_scene
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## What a man near you says: shown under the clock for a few seconds, in his side's colour.
func speak(who: String, line: String, faction: String) -> void:
	_speech.append({"who": who, "line": line, "faction": faction, "t": 0.0})
	if _speech.size() > SPEECH_MOST:
		_speech.pop_front()


## One line on what you have just done, or what has just happened to you: the latest only.
func notice(text: String, severity := "info") -> void:
	_notice = {"text": text, "severity": severity, "t": 0.0}


func show_place(name: String) -> void:
	_place = name
	_place_t = 0.0


func _process(dt: float) -> void:
	size = get_viewport_rect().size
	for said in _speech:
		said.t += dt
	_speech = _speech.filter(func(said: Dictionary) -> bool: return said.t < SPEECH_LIFE)
	if not _notice.is_empty():
		_notice.t += dt
		if _notice.t >= NOTICE_LIFE:
			_notice = {}
	_place_t += dt
	_beat += dt
	queue_redraw()


func _draw() -> void:
	if scene == null or scene.player == null:
		return
	var font := ThemeDB.fallback_font
	var p: Player = scene.player
	HudVitals.hurt_edges(self, p)
	draw_circle(size * 0.5, CROSSHAIR_RADIUS, Palette.CROSSHAIR)
	_draw_clock(font)
	_draw_speech(font)
	_draw_meters(font, p)
	_draw_use(font)
	_draw_notice(font)
	_draw_prompt(font)
	_draw_extraction(font)
	HudVitals.foe(self, font, p, _beat, _faction_of)
	if _place != "" and _place_t < PLACE_LIFE:
		var a := clampf(PLACE_LIFE - _place_t, 0.0, 1.0)
		_txt(font, Vector2(0, PLACE_Y), _place, HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.DISPLAY, Color(Palette.TEXT, a))
	if show_map:
		_draw_map(font, p)
	if scene.ending == "died":
		_txt(font, Vector2(0, size.y * ENDING_HIGH), "You fall.", HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.BANNER, Palette.BAD)
	elif scene.ending == "extracted":
		_txt(font, Vector2(0, size.y * ENDING_HIGH), "You got out.", HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.BANNER, Palette.GOOD)


func _draw_clock(font: Font) -> void:
	var raid: RaidState = scene.raid
	var left := raid.time_left()
	var col := Palette.TEXT
	if left < HURRY_SECONDS:
		col = Palette.BAD if int(left * 2.0) % 2 == 0 else Palette.BAD.darkened(0.3)
	elif raid.is_dusk():
		col = Palette.WARN
	var c := Vector2(size.x * 0.5, CLOCK_Y)
	Icons.draw(self, "moon" if raid.is_dusk() else "sun", c + CLOCK_ICON_AT, CLOCK_ICON, col)
	_txt(font, c + CLOCK_TEXT_AT, "%d:%02d" % [int(left) / 60, int(left) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LARGE, col)


## What you know of yourself (HudVitals): the figure of your body with what is wrong written
## beside it, hunger, thirst and your load among it, your breath along the bottom, and the keys.
func _draw_meters(font: Font, p: Player) -> void:
	HudVitals.body(self, font, p, _beat, _needs(p))
	HudVitals.breath(self, p)
	_txt(font, Vector2(LEFT, size.y - LEGEND_LIFT), _keys_legend(), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.FINE, Color(Palette.TEXT, LEGEND_FADE))


## What is wrong with you beyond your wounds: hunger and thirst, then your load.
func _needs(p: Player) -> Array:
	var states := []
	var v: Vitals = scene.vitals
	for need: Array in [["energy", "Hungry", "Starving"], ["water", "Thirsty", "Parched"]]:
		match v.level(need[0]):
			"low":
				states.append([need[1], Palette.WARN])
			"empty":
				states.append([need[2], Palette.BAD])
	if Burden.burdened(p.load_kg):
		states.append(["Burdened: %d%% pace" % roundi(Burden.pace(p.load_kg) * 100.0), Palette.WARN])
	return states


## The keys that do things, as the player has bound them (each action's first key).
func _keys_legend() -> String:
	var bound := Options.settings.keys.hash()
	if bound != _legend_of:
		_legend_of = bound
		_legend = " · ".join(PackedStringArray([
			"%s search" % _key("interact"), "%s pack" % _key("inventory"), "%s treat" % _key("treat"),
			"%s-%s quick use" % [_key("quick_1"), _key("quick_9")], "%s thrust" % _key("thrust"),
			"%s+%s shove" % [_key("guard"), _key("attack")], "%s+dir dodge" % _key("dodge"),
			"%s map" % _key("map"), "%s torch" % _key("torch")]))
	return _legend


## An action's first key, short: "RMB" for the right mouse button.
func _key(action: String) -> String:
	var codes := Options.settings.codes(action)
	if codes.is_empty():
		return "?"
	return Controls.code_name(int(codes[0])).replace("Left mouse", "LMB").replace("Right mouse", "RMB").replace("Middle mouse", "MMB")


## Binding a wound or eating takes a moment: what you are doing, and how far along.
func _draw_use(font: Font) -> void:
	var u: Dictionary = scene.using
	if u.is_empty():
		return
	var frac: float = clampf(u.t / u.dur, 0.0, 1.0)
	var r := Rect2(size.x * 0.5 - USE_WIDE * 0.5, size.y * USE_HIGH, USE_WIDE, USE_THICK)
	_txt(font, Vector2(0, r.position.y - 8), (u.item as Item).display_name(), HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.BODY, Palette.GOOD)
	draw_rect(r.grow(USE_FRAME), Palette.SHADE_BAR)
	draw_rect(Rect2(r.position, Vector2(USE_WIDE * frac, r.size.y)), Palette.GOOD)


## The parchment map: the layout tile by tile, the places named, the ways out in their state's
## colour, and you as an arrow.
func _draw_map(font: Font, p: Player) -> void:
	var layout: TileLayout = MapDb.layout(scene.raid.map_id)
	if layout == null:
		return
	if _map_tex == null:
		var img := Image.create(layout.width, layout.height, false, Image.FORMAT_RGB8)
		for ty in layout.height:
			for tx in layout.width:
				img.set_pixel(tx, ty, Palette.MAP_TILES[layout.kind(Vector2i(tx, ty))])
		_map_tex = ImageTexture.create_from_image(img)
	var s := minf(size.x, size.y) * MAP_SIZE / layout.width
	var area := Vector2(layout.width, layout.height) * s
	var o := (size - area) * 0.5
	draw_rect(Rect2(o - Vector2.ONE * MAP_PAPER_MARGIN, area + Vector2.ONE * MAP_PAPER_MARGIN * 2.0), Palette.MAP_PAPER)
	draw_rect(Rect2(o - Vector2.ONE * MAP_FRAME_MARGIN, area + Vector2.ONE * MAP_FRAME_MARGIN * 2.0), Palette.MAP_FRAME, false, 2.0)
	draw_texture_rect(_map_tex, Rect2(o, area), false)
	for l in layout.data.get("labels", []):
		_map_label(font, o + Vector2(float(l.x), float(l.y)) * s, str(l.name), MAP_PLACE_ORIGIN, MAP_PLACE_GROW)
	var village := MapDb.village(scene.raid.map_id)
	if village:
		for zone: Dictionary in village.zones:
			_map_label(font, o + layout.to_tile_units(zone.pos) * s, str(zone.name), MAP_ZONE_ORIGIN, MAP_ZONE_GROW)
	var carrier: Dictionary = scene.camp.loadout.carrier_view(scene.camp.coin)
	var to_map := func(wx: float, wz: float) -> Vector2:
		var at := o + layout.to_tile_units(Vector2(wx, wz)) * s
		return at.clamp(o + Vector2.ONE * MAP_MARK, o + area - Vector2.ONE * MAP_MARK)
	for z in scene.visit_targets.values():
		Icons.draw(self, "eye", to_map.call(z.pos.x, z.pos.y), MAP_EYE, Palette.GOLD)
	for m in scene.exits:
		var state := str(scene.raid.exit_state(m.exit_id, carrier).state)
		if not USABLE.has(state):
			continue   # a way out that is shut is not on the map: you find that out at it
		var col: Color = Palette.EXIT_STATE[state]
		var at: Vector2 = to_map.call(m.global_position.x, m.global_position.z)
		draw_circle(at, MAP_MARK, Palette.SHADE_BACKING)
		draw_circle(at, MAP_MARK - 3.0, col)
		var above := at.y - o.y > MAP_EXIT_NAME_ABOVE
		var left := clampf(at.x - MAP_EXIT_NAME_WIDE * 0.5, o.x, o.x + area.x - MAP_EXIT_NAME_WIDE)
		_txt(font, Vector2(left, at.y + MAP_EXIT_NAME_GAP.x - MAP_MARK if above else at.y + MAP_MARK + MAP_EXIT_NAME_GAP.y), m.exit_name, HORIZONTAL_ALIGNMENT_CENTER, MAP_EXIT_NAME_WIDE, TextSize.COMPACT, col)
	var me: Vector2 = to_map.call(p.global_position.x, p.global_position.z)
	var fwd := Vector2(-sin(p.yaw), -cos(p.yaw))
	var arrow := func(long: float, wide: float) -> PackedVector2Array:
		return PackedVector2Array([me + fwd * long, me + fwd.rotated(MAP_ARROW_SPREAD) * wide, me - fwd * wide * MAP_ARROW_TAIL, me + fwd.rotated(-MAP_ARROW_SPREAD) * wide])
	draw_colored_polygon(arrow.call(MAP_ARROW.x + MAP_ARROW_RIM, MAP_ARROW.y + MAP_ARROW_RIM), Palette.SHADE_ARROW)
	draw_colored_polygon(arrow.call(MAP_ARROW.x, MAP_ARROW.y), Palette.MAP_YOU)
	_txt(font, me + MAP_YOU_AT, "You", HORIZONTAL_ALIGNMENT_CENTER, MAP_YOU_WIDE, TextSize.COMPACT, Palette.MAP_YOU)


## A name on the map, on a pale backing, its text starting at `at` less half its width.
func _map_label(font: Font, at: Vector2, text: String, origin: Vector2, grow: Vector2) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.COMPACT).x
	draw_rect(Rect2(at - Vector2(w * 0.5 + origin.x, origin.y), Vector2(w, 0) + grow), Palette.MAP_LABEL_BACK)
	draw_string(font, at - Vector2(w * 0.5, -1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.COMPACT, Palette.MAP_INK)


## What the men near you have just said, up in the sky over the rooftops where it reads clearly
## ("Bring the subtitles up higher, a bit in the sky line so its easier to read"; it was once
## under the clock, then above the stamina bar): the speaker, then his words, the newest lowest.
func _draw_speech(font: Font) -> void:
	var y := size.y * SPEECH_HIGH
	for said in _speech:
		var a := clampf((SPEECH_LIFE - said.t) / SPEECH_FADE, 0.0, 1.0)
		var col := Palette.faction(said.faction) if said.faction != "" else Palette.TEXT
		_txt(font, Vector2(0, y), "%s:  “%s”" % [said.who, said.line], HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.HEADING, Color(col.lightened(0.35), a))
		y += SPEECH_STEP


func _draw_notice(font: Font) -> void:
	if _notice.is_empty():
		return
	var a := clampf((NOTICE_LIFE - float(_notice.t)) / NOTICE_FADE, 0.0, 1.0)
	var col: Color = Palette.SEVERITY.get(_notice.severity, Palette.TEXT)
	_txt(font, Vector2(0, size.y * NOTICE_HIGH), str(_notice.text), HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.LEAD, Color(col, a))


func _draw_prompt(font: Font) -> void:
	var t: Dictionary = scene.target
	if t.is_empty():
		return
	var col: Color = t.colour
	var text := "%s   %s" % [_key("interact"), t.label]
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.HEADING).x + PROMPT_PAD
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * PROMPT_HIGH, w, PROMPT_HEIGHT)
	draw_rect(r, Palette.SHADE_BACKING)
	draw_rect(r, col, false, 2.0)
	_txt(font, r.position + PROMPT_TEXT_AT, text, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.HEADING, col)


func _draw_extraction(font: Font) -> void:
	if scene.extract_exit == "":
		return
	var c := Vector2(size.x * 0.5, size.y * 0.5 + EXTRACT_BELOW)
	var st: Dictionary = scene.raid.exit_state(scene.extract_exit, scene.camp.loadout.carrier_view(scene.camp.coin))
	var name: String = MapDb.exit_def(scene.raid.map_id, scene.extract_exit).name
	if st.state == "closed":
		_txt(font, Vector2(0, c.y), "%s is shut: %s" % [name, st.reason], HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.HEADING, Palette.BAD)
		return
	var frac := scene.way_out.progress()
	var col: Color = Palette.EXIT_STATE[st.state]
	draw_arc(c, EXTRACT_RADIUS, 0, TAU, 40, Palette.SHADE_BAR, EXTRACT_THICK)
	draw_arc(c, EXTRACT_RADIUS, -PI / 2, -PI / 2 + TAU * frac, 40, col, EXTRACT_THICK)
	var line := "Leaving by %s" % name + ("  (%s)" % st.reason if st.state == "conditional" else "")
	_txt(font, Vector2(0, c.y + EXTRACT_CAPTION_BELOW), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.SUBHEAD, col)


func _faction_of(f: Fighter) -> String:
	return scene.bridge.faction_of(f) if scene.bridge else str(f.get_meta("faction", ""))


## Text with a dark outline, so it reads against bright sky and dark wood alike.
func _txt(font: Font, pos: Vector2, text: String, align: HorizontalAlignment, width: float, px: int, col: Color) -> void:
	HudVitals.text(self, font, pos, text, align, width, px, col)
