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

# The edges of the screen when you are hit or near death.
const IMPACT_EDGE := 120.0
const IMPACT_ALPHA := 0.45
const HURT_EDGE := 90.0
const HURT_ALPHA := 0.5
const HURT_LOW_FROM := 0.6   # the share of your health gone before the edges redden of themselves
const HURT_LOW_ALPHA := 0.8

# Bottom left: the figure of your body, what is wrong beside it, and the keys.
const LEFT := 40.0
const FIGURE_SCALE := 1.25
const FIGURE_LIFT := 54.0
const BESIDE_GAP := 14.0
const FIRST_LINE := 16.0
const LINE_STEP := 22.0
const BAR_AT_LIFT := 112.0     # the plain health bar, for a player with no body yet
const BAR_SIZE := Vector2(300, 12)
const BAR_NAME_LIFT := 122.0
const BAR_ICON_GAP := 16.0
const LEGEND_LIFT := 16.0
const LEGEND_FADE := 0.45
const HURT_BAR_LOW := 0.3      # below this share of health the plain bar is red

# Bottom middle: the breath bar.
const BREATH_WIDE := 520.0
const BREATH_HIGH := 16.0
const BREATH_LIFT := 52.0
const BREATH_FRAME := 4.0
const BREATH_LOW := 0.25
const BREATH_CAP := Vector2(7, 9)   # half the width and height of the lozenge at each end

# Top left: the man under your crosshair.
const FOE_AT := Vector2(40, 64)   # where his figure stands
const FOE_SCALE := 1.0
const FOE_SEEN_FROM := 22.0
const FOE_AIM := 0.92             # how nearly dead ahead he must be (the dot of the look and the line to him)
const FOE_CHEST := 1.2            # metres up from his feet: where the aim is taken
const FOE_NAME_ABOVE := 8.0
const FOE_LINE_STEP := 20.0
const PARTY_NAME_AT := Vector2(-180, 96)   # a man of your party: his name only, from the middle of the screen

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
	_draw_hurt(p)
	draw_circle(size * 0.5, CROSSHAIR_RADIUS, Palette.CROSSHAIR)
	_draw_clock(font)
	_draw_speech(font)
	_draw_meters(font, p)
	_draw_use(font)
	_draw_notice(font)
	_draw_prompt(font)
	_draw_extraction(font)
	_draw_enemy(font, p)
	if _place != "" and _place_t < PLACE_LIFE:
		var a := clampf(PLACE_LIFE - _place_t, 0.0, 1.0)
		_txt(font, Vector2(0, PLACE_Y), _place, HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.DISPLAY, Color(Palette.TEXT, a))
	if show_map:
		_draw_map(font, p)
	if scene.ending == "died":
		_txt(font, Vector2(0, size.y * ENDING_HIGH), "You fall.", HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.BANNER, Palette.BAD)
	elif scene.ending == "extracted":
		_txt(font, Vector2(0, size.y * ENDING_HIGH), "You got out.", HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.BANNER, Palette.GOOD)


func _draw_hurt(p: Player) -> void:
	if p.impact_flash > 0.01:
		_draw_edges(Color(Palette.FLASH_IMPACT, p.impact_flash * IMPACT_ALPHA), IMPACT_EDGE)
	var low := 1.0 - p.health / p.max_health
	var a := maxf(p.hurt_flash * HURT_ALPHA, maxf(0.0, low - HURT_LOW_FROM) * HURT_LOW_ALPHA)
	if a > 0.01:
		_draw_edges(Color(Palette.FLASH_HURT, a), HURT_EDGE)


func _draw_edges(col: Color, edge: float) -> void:
	draw_rect(Rect2(0, 0, size.x, edge), col)
	draw_rect(Rect2(0, size.y - edge, size.x, edge), col)
	draw_rect(Rect2(0, 0, edge, size.y), col)
	draw_rect(Rect2(size.x - edge, 0, edge, size.y), col)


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


## What you know of yourself: the figure of your body on its leaf of vellum with what is wrong
## written beside it, and your breath as a long bar along the bottom of the screen. No numbers,
## and no bars for food and water: hunger and thirst are words beside the figure once they bite.
func _draw_meters(font: Font, p: Player) -> void:
	if p.body:
		var top := size.y - FIGURE_LIFT - (BodyFigure.SIZE.y + BodyFigure.MARGIN) * FIGURE_SCALE
		var at := Vector2(LEFT + BodyFigure.MARGIN * FIGURE_SCALE, top)
		BodyFigure.draw_leaf(self, at, FIGURE_SCALE)
		BodyFigure.draw_figure(self, p.body, at, FIGURE_SCALE, 0.5 + 0.5 * sin(_beat * 8.0))
		var beside := at.x + (BodyFigure.SIZE.x + BodyFigure.MARGIN) * FIGURE_SCALE + BESIDE_GAP
		var sy := top + FIRST_LINE
		_txt(font, Vector2(beside, sy), p.weapon_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, Palette.TEXT_DIM)
		for s in _states(p):
			sy += LINE_STEP
			_txt(font, Vector2(beside, sy), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, s[1])
	else:
		_meter(Vector2(LEFT, size.y - BAR_AT_LIFT), p.health / p.max_health, Palette.HEALTH if p.health > p.max_health * HURT_BAR_LOW else Palette.BAD, "cross")
		_txt(font, Vector2(LEFT, size.y - BAR_NAME_LIFT), p.weapon_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, Palette.TEXT_DIM)
	_draw_breath(p)
	_txt(font, Vector2(LEFT, size.y - LEGEND_LIFT), _keys_legend(), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.FINE, Color(Palette.TEXT, LEGEND_FADE))


## What is wrong with you, worst first: your wounds, then hunger and thirst, then your load.
func _states(p: Player) -> Array:
	var states := BodyFigure.states(p.body)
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


## Your breath: a long bar along the bottom of the screen, in the middle, ruled round in ink and
## capped at each end like the clasp of a book.
func _draw_breath(p: Player) -> void:
	var bar := Rect2(size.x * 0.5 - BREATH_WIDE * 0.5, size.y - BREATH_LIFT, BREATH_WIDE, BREATH_HIGH)
	var frac := clampf(p.stamina / p.max_stamina, 0.0, 1.0)
	var clasp := Palette.VELLUM_EDGE.lightened(0.25)
	draw_rect(bar.grow(BREATH_FRAME), Palette.SHADE_BACKING)
	draw_rect(bar, Palette.BREATH_BACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Palette.BREATH_FILL if frac > BREATH_LOW else Palette.INJURY_BADLY)
	draw_rect(bar.grow(BREATH_FRAME), clasp, false, 2.0)
	for end: float in [bar.position.x - BREATH_FRAME, bar.end.x + BREATH_FRAME]:
		var c := Vector2(end, bar.position.y + bar.size.y * 0.5)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-BREATH_CAP.x, 0), c + Vector2(0, -BREATH_CAP.y), c + Vector2(BREATH_CAP.x, 0), c + Vector2(0, BREATH_CAP.y)]), clasp)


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


func _meter(at: Vector2, frac: float, col: Color, icon: String) -> void:
	Icons.draw(self, icon, at + Vector2(-BAR_ICON_GAP, BAR_SIZE.y * 0.5), 14.0, col)
	draw_rect(Rect2(at - Vector2(2, 2), BAR_SIZE + Vector2(4, 4)), Palette.SHADE_BAR)
	draw_rect(Rect2(at, Vector2(BAR_SIZE.x * clampf(frac, 0.0, 1.0), BAR_SIZE.y)), col)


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


func _draw_enemy(font: Font, p: Player) -> void:
	var best: Fighter = null
	var best_dot := FOE_AIM
	for f in get_tree().get_nodes_in_group("fighters"):
		if f == p or f.dead:
			continue
		var to: Vector3 = (f.global_position + Vector3.UP * FOE_CHEST) - p.cam.global_position
		var dot := (-p.cam.global_transform.basis.z).dot(to.normalized())
		if to.length() < FOE_SEEN_FROM and dot > best_dot:
			best_dot = dot
			best = f
	if best == null:
		return
	if best is Raider and (best as Raider).avatar_of >= 0:
		_txt(font, Vector2(size.x * 0.5, 0) + PARTY_NAME_AT, best.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, Palette.player((best as Raider).avatar_of))
		return   # one of your party
	var faction: String = scene.bridge.faction_of(best) if scene.bridge else str(best.get_meta("faction", ""))
	var col := Palette.faction(faction)
	var own: Color = best.get_meta("boss_colour", Color(0, 0, 0, 0))   # a gang boss's own colour (Muster.look)
	var at := Vector2(FOE_AT.x + BodyFigure.MARGIN * FOE_SCALE, FOE_AT.y)
	var side := str(best.get_meta("side_name", ""))   # his gang's own name, else his side's (Muster)
	if side == "":
		side = FactionDb.faction_name(faction)
	_txt(font, Vector2(FOE_AT.x, FOE_AT.y - BodyFigure.MARGIN * FOE_SCALE - FOE_NAME_ABOVE), "%s  ·  %s" % [best.display_name, side], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, Palette.boss_name(own) if own.a > 0.0 else col)
	if best.body == null:
		return
	BodyFigure.draw_leaf(self, at, FOE_SCALE, own)
	BodyFigure.draw_figure(self, best.body, at, FOE_SCALE, 0.5 + 0.5 * sin(_beat * 8.0), true)
	var sy := at.y + FIRST_LINE
	var beside := at.x + (BodyFigure.SIZE.x + BodyFigure.MARGIN) * FOE_SCALE + BESIDE_GAP
	for s in BodyFigure.states(best.body):
		_txt(font, Vector2(beside, sy), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.COMPACT, s[1])
		sy += FOE_LINE_STEP


## Text with a dark outline, so it reads against bright sky and dark wood alike.
func _txt(font: Font, pos: Vector2, text: String, align: HorizontalAlignment, width: float, px: int, col: Color) -> void:
	UiKit.outlined(self, font, pos, text, align, width, px, col, 5 if px >= 16 else 4, Color(Palette.OUTLINE, Palette.OUTLINE.a * col.a))
