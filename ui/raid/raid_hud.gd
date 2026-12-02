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

const SPEECH_LIFE := 5.0
const SPEECH_MOST := 2
const SPEECH_HIGH := 0.24   # the first line of speech, as a share of the screen down: up in the sky, under a place's name
const NOTICE_LIFE := 6.0
const MAP_MARK := 9.0   # pixels: the radius of a way out marked on the map
const FIGURE_SCALE := 1.25
const FOE_AT := Vector2(40, 64)   # where the figure of the man under your crosshair stands, top left
const FOE_SCALE := 1.0
const BREATH_WIDE := 520.0
const BREATH_HIGH := 16.0
const BREATH_FILL := Color(0.74, 0.67, 0.5)   # the bar's fill: pale vellum, as the figure's leaf is, not a bright yellow
const USABLE: Array[String] = ["open", "conditional"]   # the states of a way out the map shows

var scene: RaidScene
var _speech: Array[Dictionary] = []
var _notice := {}
var _place := ""
var _place_t := 0.0
var show_map := false
var _map_tex: ImageTexture
var _beat := 0.0

## Tile kind -> its colour on the parchment map (the browser version's).
const MAP_COLOURS := ["#b3a274", "#c7b68a", "#a88c5e", "#a39c8e", "#3a3128", "#4a3524", "#6f7a4c", "#8fa8ae", "#909a62", "#5f7f8c", "#6a5f50", "#9a8a62", "#b0a898", "#7a2a1c", "#a8a060", "#77736a"]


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
	draw_circle(size * 0.5, 2.0, Color(1, 1, 1, 0.55))
	_draw_clock(font)
	_draw_speech(font)
	_draw_meters(font, p)
	_draw_use(font)
	_draw_notice(font)
	_draw_prompt(font)
	_draw_extraction(font)
	_draw_enemy(font, p)
	if _place != "" and _place_t < 3.0:
		var a := clampf(3.0 - _place_t, 0.0, 1.0)
		_txt(font, Vector2(0, 150), _place, HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.DISPLAY, Color(Palette.TEXT, a))
	if show_map:
		_draw_map(font, p)
	if scene.ending == "died":
		_txt(font, Vector2(0, size.y * 0.42), "You fall.", HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.BANNER, Palette.BAD)
	elif scene.ending == "extracted":
		_txt(font, Vector2(0, size.y * 0.42), "You got out.", HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.BANNER, Palette.GOOD)


func _draw_hurt(p: Player) -> void:
	if p.impact_flash > 0.01:
		_draw_edges(Color(0.02, 0.015, 0.01, p.impact_flash * 0.45), 120.0)
	var low := 1.0 - p.health / p.max_health
	var a := maxf(p.hurt_flash * 0.5, maxf(0.0, low - 0.6) * 0.8)
	if a > 0.01:
		_draw_edges(Color(0.6, 0.02, 0.0, a), 90.0)


func _draw_edges(col: Color, edge: float) -> void:
	draw_rect(Rect2(0, 0, size.x, edge), col)
	draw_rect(Rect2(0, size.y - edge, size.x, edge), col)
	draw_rect(Rect2(0, 0, edge, size.y), col)
	draw_rect(Rect2(size.x - edge, 0, edge, size.y), col)


func _draw_clock(font: Font) -> void:
	var raid: RaidState = scene.raid
	var left := raid.time_left()
	var col := Palette.TEXT
	if left < 120.0:
		col = Palette.BAD if int(left * 2.0) % 2 == 0 else Palette.BAD.darkened(0.3)
	elif raid.is_dusk():
		col = Palette.WARN
	var c := Vector2(size.x * 0.5, 26)
	Icons.draw(self, "moon" if raid.is_dusk() else "sun", c + Vector2(-58, -6), 22.0, col)
	_txt(font, c + Vector2(-40, 2), "%d:%02d" % [int(left) / 60, int(left) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LARGE, col)


## What you know of yourself: the figure of your body on its leaf of vellum with what is wrong
## written beside it, and your breath as a long bar along the bottom of the screen. No numbers,
## and no bars for food and water: hunger and thirst are words beside the figure once they bite.
func _draw_meters(font: Font, p: Player) -> void:
	var x := 40.0
	if p.body:
		var top := size.y - 54.0 - (BodyFigure.SIZE.y + BodyFigure.MARGIN) * FIGURE_SCALE
		var at := Vector2(x + BodyFigure.MARGIN * FIGURE_SCALE, top)
		BodyFigure.draw_leaf(self, at, FIGURE_SCALE)
		BodyFigure.draw_figure(self, p.body, at, FIGURE_SCALE, 0.5 + 0.5 * sin(_beat * 8.0))
		var beside := at.x + (BodyFigure.SIZE.x + BodyFigure.MARGIN) * FIGURE_SCALE + 14.0
		var sy := top + 16.0
		_txt(font, Vector2(beside, sy), p.weapon_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, Palette.TEXT_DIM)
		for s in _states(p):
			sy += 22.0
			_txt(font, Vector2(beside, sy), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, s[1])
	else:
		_meter(x, size.y - 112.0, 300, 12, p.health / p.max_health, Palette.HEALTH if p.health > p.max_health * 0.3 else Palette.BAD, "cross")
		_txt(font, Vector2(x, size.y - 122.0), p.weapon_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, Palette.TEXT_DIM)
	_draw_breath(p)
	_txt(font, Vector2(x, size.y - 16), "F search · Tab pack · H treat · 1-9 quick use · T thrust · RMB+LMB shove · Space+dir dodge · M map · Q torch", HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.FINE, Color(Palette.TEXT, 0.45))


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


## Your breath: a long bar along the bottom of the screen, in the middle, ruled round in ink and
## capped at each end like the clasp of a book.
func _draw_breath(p: Player) -> void:
	var bar := Rect2(size.x * 0.5 - BREATH_WIDE * 0.5, size.y - 52.0, BREATH_WIDE, BREATH_HIGH)
	var frac := clampf(p.stamina / p.max_stamina, 0.0, 1.0)
	draw_rect(bar.grow(4.0), Color(0, 0, 0, 0.55))
	draw_rect(bar, Color(0.16, 0.12, 0.08, 0.9))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), BREATH_FILL if frac > 0.25 else BodyFigure.BADLY)
	draw_rect(bar.grow(4.0), BodyFigure.VELLUM_EDGE.lightened(0.25), false, 2.0)
	for end: float in [bar.position.x - 4.0, bar.end.x + 4.0]:
		var c := Vector2(end, bar.position.y + bar.size.y * 0.5)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 0), c + Vector2(0, -9), c + Vector2(7, 0), c + Vector2(0, 9)]), BodyFigure.VELLUM_EDGE.lightened(0.25))


## Binding a wound or eating takes a moment: what you are doing, and how far along.
func _draw_use(font: Font) -> void:
	var u: Dictionary = scene.using
	if u.is_empty():
		return
	var frac: float = clampf(u.t / u.dur, 0.0, 1.0)
	var w := 260.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.72, w, 8)
	_txt(font, Vector2(0, r.position.y - 8), (u.item as Item).display_name(), HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.BODY, Palette.GOOD)
	draw_rect(r.grow(2), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(r.position, Vector2(w * frac, r.size.y)), Palette.GOOD)


## The parchment map, as the browser version drew it: the layout tile by tile, the places named,
## the ways out in their state's colour, and you as a red arrow.
func _draw_map(font: Font, p: Player) -> void:
	var layout: TileLayout = MapDb.layout(scene.raid.map_id)
	if layout == null:
		return
	if _map_tex == null:
		var img := Image.create(layout.width, layout.height, false, Image.FORMAT_RGB8)
		for ty in layout.height:
			for tx in layout.width:
				img.set_pixel(tx, ty, Color(MAP_COLOURS[layout.kind(Vector2i(tx, ty))]))
		_map_tex = ImageTexture.create_from_image(img)
	var s := minf(size.x, size.y) * 0.82 / layout.width
	var area := Vector2(layout.width, layout.height) * s
	var o := (size - area) * 0.5
	draw_rect(Rect2(o - Vector2(14, 14), area + Vector2(28, 28)), Color("#c2b186"))
	draw_rect(Rect2(o - Vector2(8, 8), area + Vector2(16, 16)), Color("#5a4a30"), false, 2.0)
	draw_texture_rect(_map_tex, Rect2(o, area), false)
	for l in layout.data.get("labels", []):
		var at := o + Vector2(float(l.x), float(l.y)) * s
		var w := font.get_string_size(str(l.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_rect(Rect2(at - Vector2(w * 0.5 + 3, 11), Vector2(w + 6, 15)), Color(0.76, 0.69, 0.53, 0.8))
		draw_string(font, at - Vector2(w * 0.5, -1), str(l.name), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.COMPACT, Color("#2e2416"))
	var village := MapDb.village(scene.raid.map_id)
	if village:
		for zone: Dictionary in village.zones:
			var at := o + layout.to_tile_units(zone.pos) * s
			var w := font.get_string_size(str(zone.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_rect(Rect2(at - Vector2(w * 0.5 + 4, 12), Vector2(w + 8, 17)), Color(0.76, 0.69, 0.53, 0.82))
			draw_string(font, at - Vector2(w * 0.5, -1), str(zone.name), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.COMPACT, Color("#2e2416"))
	var carrier: Dictionary = scene.camp.loadout.carrier_view(scene.camp.coin)
	var to_map := func(wx: float, wz: float) -> Vector2:
		var at := o + layout.to_tile_units(Vector2(wx, wz)) * s
		return at.clamp(o + Vector2.ONE * MAP_MARK, o + area - Vector2.ONE * MAP_MARK)
	for z in scene.visit_targets.values():
		Icons.draw(self, "eye", to_map.call(z.pos.x, z.pos.y), 20.0, Palette.GOLD)
	for m in scene.exits:
		var state := str(scene.raid.exit_state(m.exit_id, carrier).state)
		if not USABLE.has(state):
			continue   # a way out that is shut is not on the map: you find that out at it
		var col: Color = Palette.EXIT_STATE[state]
		var at: Vector2 = to_map.call(m.global_position.x, m.global_position.z)
		draw_circle(at, MAP_MARK, Color(0, 0, 0, 0.55))
		draw_circle(at, MAP_MARK - 3.0, col)
		var above := at.y - o.y > 40.0
		var left := clampf(at.x - 110.0, o.x, o.x + area.x - 220.0)
		_txt(font, Vector2(left, at.y - MAP_MARK - 6.0 if above else at.y + MAP_MARK + 15.0), m.exit_name, HORIZONTAL_ALIGNMENT_CENTER, 220, TextSize.COMPACT, col)
	var me: Vector2 = to_map.call(p.global_position.x, p.global_position.z)
	var fwd := Vector2(-sin(p.yaw), -cos(p.yaw))
	var arrow := func(long: float, wide: float) -> PackedVector2Array:
		return PackedVector2Array([me + fwd * long, me + fwd.rotated(2.5) * wide, me - fwd * wide * 0.3, me + fwd.rotated(-2.5) * wide])
	draw_colored_polygon(arrow.call(19.0, 15.0), Color(0, 0, 0, 0.8))
	draw_colored_polygon(arrow.call(15.0, 11.0), Color("#f2e9d0"))
	_txt(font, Vector2(me.x - 30.0, me.y + 30.0), "You", HORIZONTAL_ALIGNMENT_CENTER, 60, TextSize.COMPACT, Color("#f2e9d0"))


func _meter(x: float, y: float, w: float, h: float, frac: float, col: Color, icon: String) -> void:
	if icon != "":
		Icons.draw(self, icon, Vector2(x - 16, y + h * 0.5), 14.0, col)
	draw_rect(Rect2(x - 2, y - 2, w + 4, h + 4), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(x, y, w * clampf(frac, 0.0, 1.0), h), col)


## What the men near you have just said, up in the sky over the rooftops where it reads clearly
## ("Bring the subtitles up higher, a bit in the sky line so its easier to read"; it was once
## under the clock, then above the stamina bar): the speaker, then his words, the newest lowest.
func _draw_speech(font: Font) -> void:
	var y := size.y * SPEECH_HIGH
	for said in _speech:
		var a := clampf((SPEECH_LIFE - said.t) / 1.2, 0.0, 1.0)
		var col := Palette.faction(said.faction) if said.faction != "" else Palette.TEXT
		_txt(font, Vector2(0, y), "%s:  \u201c%s\u201d" % [said.who, said.line], HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.HEADING, Color(col.lightened(0.35), a))
		y += 26.0


func _draw_notice(font: Font) -> void:
	if _notice.is_empty():
		return
	var a := clampf((NOTICE_LIFE - float(_notice.t)) / 1.5, 0.0, 1.0)
	var col: Color = Palette.SEVERITY.get(_notice.severity, Palette.TEXT)
	_txt(font, Vector2(0, size.y * 0.74), str(_notice.text), HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.LEAD, Color(col, a))


func _draw_prompt(font: Font) -> void:
	var t: Dictionary = scene.target
	if t.is_empty():
		return
	var col: Color = t.colour
	var text := "E   %s" % t.label
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.62, w, 34)
	draw_rect(r, Color(0, 0, 0, 0.55))
	draw_rect(r, col, false, 2.0)
	_txt(font, r.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.HEADING, col)


func _draw_extraction(font: Font) -> void:
	if scene.extract_exit == "":
		return
	var c := Vector2(size.x * 0.5, size.y * 0.5 + 90)
	var st: Dictionary = scene.raid.exit_state(scene.extract_exit, scene.camp.loadout.carrier_view(scene.camp.coin))
	var name: String = MapDb.exit_def(scene.raid.map_id, scene.extract_exit).name
	if st.state == "closed":
		_txt(font, Vector2(0, c.y), "%s is shut: %s" % [name, st.reason], HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.HEADING, Palette.BAD)
		return
	var frac: float = scene.extract_t / scene.EXTRACT_TIME
	var col: Color = Palette.EXIT_STATE[st.state]
	draw_arc(c, 30, 0, TAU, 40, Color(0, 0, 0, 0.5), 7.0)
	draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * frac, 40, col, 7.0)
	var line := "Leaving by %s" % name + ("  (%s)" % st.reason if st.state == "conditional" else "")
	_txt(font, Vector2(0, c.y + 56), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.SUBHEAD, col)


func _draw_enemy(font: Font, p: Player) -> void:
	var best: Fighter = null
	var best_dot := 0.92
	for f in get_tree().get_nodes_in_group("fighters"):
		if f == p or f.dead:
			continue
		var to: Vector3 = (f.global_position + Vector3.UP * 1.2) - p.cam.global_position
		var dot := (-p.cam.global_transform.basis.z).dot(to.normalized())
		if to.length() < 22.0 and dot > best_dot:
			best_dot = dot
			best = f
	if best == null:
		return
	if best is Raider and (best as Raider).avatar_of >= 0:
		_txt(font, Vector2(size.x * 0.5 - 180, 96), best.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, Palette.player((best as Raider).avatar_of))
		return   # one of your party
	var faction: String = scene.bridge.faction_of(best) if scene.bridge else str(best.get_meta("faction", ""))
	var col := Palette.faction(faction)
	var at := Vector2(FOE_AT.x + BodyFigure.MARGIN * FOE_SCALE, FOE_AT.y)
	var side := str(best.get_meta("side_name", ""))   # his gang's own name, else his side's (Muster)
	if side == "":
		side = FactionDb.faction_name(faction)
	_txt(font, Vector2(FOE_AT.x, FOE_AT.y - BodyFigure.MARGIN * FOE_SCALE - 8.0), "%s  ·  %s" % [best.display_name, side], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, col)
	if best.body == null:
		return
	BodyFigure.draw_leaf(self, at, FOE_SCALE)
	BodyFigure.draw_figure(self, best.body, at, FOE_SCALE, 0.5 + 0.5 * sin(_beat * 8.0), true)
	var sy := at.y + 16.0
	var beside := at.x + (BodyFigure.SIZE.x + BodyFigure.MARGIN) * FOE_SCALE + 14.0
	for s in BodyFigure.states(best.body):
		_txt(font, Vector2(beside, sy), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.COMPACT, s[1])
		sy += 20.0


## Text with a dark outline, so it reads against bright sky and dark wood alike.
func _txt(font: Font, pos: Vector2, text: String, align: HorizontalAlignment, width: float, px: int, col: Color) -> void:
	draw_string_outline(font, pos, text, align, width, px, 5 if px >= 16 else 4, Color(0, 0, 0, 0.85 * col.a))
	draw_string(font, pos, text, align, width, px, col)
