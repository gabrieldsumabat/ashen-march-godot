class_name RaidHud
extends Control
## The raid's HUD. Colour carries the meaning everywhere:
##   clock       white by day, amber after dusk, red in the last two minutes
##   compass     each exit as a tick in its state's colour; quest places in gold
##   exits list  nearest first, green / amber / red, with why a red one is shut
##   prompt      what E will do, in the colour of what it offers
##   meters      health, breath, food and water: amber when low, red when empty
##   messages    red threats, amber news, green good, gold quests; a dot in the faction's colour
##   enemy       the one under your crosshair, named in their faction's colour

const FEED_LIFE := 9.0
const FEED_MAX := 7
const COMPASS_W := 640.0
const COMPASS_FOV := 1.6

var scene
var _feed: Array[Dictionary] = []
var _place := ""
var _place_t := 0.0


func setup(raid_scene) -> void:
	scene = raid_scene
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func say(text: String, severity: String, faction: String) -> void:
	_feed.append({"text": text, "severity": severity, "faction": faction, "t": 0.0})
	if _feed.size() > FEED_MAX:
		_feed.pop_front()


func show_place(name: String) -> void:
	_place = name
	_place_t = 0.0


func _process(dt: float) -> void:
	size = get_viewport_rect().size
	for f in _feed:
		f.t += dt
	_feed = _feed.filter(func(f: Dictionary) -> bool: return f.t < FEED_LIFE)
	_place_t += dt
	queue_redraw()


func _draw() -> void:
	if scene == null or scene.player == null:
		return
	var font := ThemeDB.fallback_font
	var p: Player = scene.player
	_draw_hurt(p)
	draw_circle(size * 0.5, 2.0, Color(1, 1, 1, 0.55))
	_draw_clock(font)
	_draw_compass(font, p)
	_draw_exits(font, p)
	_draw_meters(font, p)
	_draw_feed(font)
	_draw_prompt(font)
	_draw_extraction(font)
	_draw_enemy(font, p)
	if _place != "" and _place_t < 3.0:
		var a := clampf(3.0 - _place_t, 0.0, 1.0)
		_txt(font, Vector2(0, 150), _place, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color(Palette.TEXT, a))
	if scene.ending == "died":
		_txt(font, Vector2(0, size.y * 0.42), "You fall.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, Palette.BAD)
	elif scene.ending == "extracted":
		_txt(font, Vector2(0, size.y * 0.42), "You got out.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, Palette.GOOD)


func _draw_hurt(p: Player) -> void:
	var low := 1.0 - p.health / p.max_health
	var a := maxf(p.hurt_flash * 0.5, maxf(0.0, low - 0.6) * 0.8)
	if a <= 0.01:
		return
	var edge := 90.0
	var col := Color(0.6, 0.02, 0.0, a)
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
	_txt(font, c + Vector2(-40, 2), "%d:%02d" % [int(left) / 60, int(left) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)


## Exits and quest places as ticks on a strip across the top, placed by bearing.
func _draw_compass(font: Font, p: Player) -> void:
	var y := 52.0
	var x0 := size.x * 0.5 - COMPASS_W * 0.5
	draw_rect(Rect2(x0, y, COMPASS_W, 18), Color(0, 0, 0, 0.35))
	for card in [["N", Vector3(0, 0, -1)], ["E", Vector3(1, 0, 0)], ["S", Vector3(0, 0, 1)], ["W", Vector3(-1, 0, 0)]]:
		var a := _bearing(p, p.global_position + card[1] * 100.0)
		if absf(a) < COMPASS_FOV * 0.5:
			_txt(font, Vector2(_compass_x(a) - 5, y + 14), card[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Palette.TEXT_DIM)
	var carrier: Dictionary = scene.camp.loadout.carrier_view(scene.camp.coin)
	for m in scene.exits:
		var col: Color = Palette.EXIT_STATE[scene.raid.exit_state(m.exit_id, carrier).state]
		var a := _bearing(p, m.global_position)
		var x := _compass_x(clampf(a, -COMPASS_FOV * 0.5, COMPASS_FOV * 0.5))
		draw_rect(Rect2(x - 2, y, 4, 18), col)
	for z in scene.visit_targets.values():
		var a := _bearing(p, Vector3(z.pos.x, 0, z.pos.y))
		Icons.draw(self, "eye", Vector2(_compass_x(clampf(a, -COMPASS_FOV * 0.5, COMPASS_FOV * 0.5)), y + 9), 16.0, Palette.GOLD)


func _bearing(p: Player, at: Vector3) -> float:
	var local := p.global_transform.basis.inverse() * (at - p.global_position)
	return atan2(local.x, -local.z)


func _compass_x(angle: float) -> float:
	return size.x * 0.5 + angle / COMPASS_FOV * COMPASS_W


func _draw_exits(font: Font, p: Player) -> void:
	var carrier: Dictionary = scene.camp.loadout.carrier_view(scene.camp.coin)
	var rows := []
	for m in scene.exits:
		var st: Dictionary = scene.raid.exit_state(m.exit_id, carrier)
		rows.append({"name": m.exit_name, "state": st.state, "reason": st.reason, "d": m.global_position.distance_to(p.global_position)})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.d < b.d)
	var x := size.x - 360.0
	var y := 100.0
	_txt(font, Vector2(x, y), "Ways out", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Palette.TEXT_DIM)
	for r in rows:
		y += 22.0
		var col: Color = Palette.EXIT_STATE[r.state]
		draw_circle(Vector2(x + 6, y - 5), 5.0, col)
		_txt(font, Vector2(x + 18, y), "%s  %dm" % [r.name, int(r.d)], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
		if r.state != "open":
			y += 15.0
			_txt(font, Vector2(x + 18, y), r.reason, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(col, 0.75))


func _draw_meters(font: Font, p: Player) -> void:
	var x := 40.0
	var y := size.y - 120.0
	_txt(font, Vector2(x, y - 8), p.wdef.get("name", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Palette.TEXT_DIM)
	_meter(x, y, 300, 12, p.health / p.max_health, Palette.HEALTH if p.health > p.max_health * 0.3 else Palette.BAD, "cross")
	_meter(x, y + 20, 300, 8, p.stamina / p.max_stamina, Palette.BREATH, "")
	var v: Vitals = scene.vitals
	_meter(x, y + 40, 140, 8, v.energy / 100.0, _vital_colour(v, "energy", Palette.ENERGY), "bowl")
	_meter(x + 160, y + 40, 140, 8, v.water / 100.0, _vital_colour(v, "water", Palette.WATER), "flask")
	_txt(font, Vector2(x, size.y - 30), "E: search / free   Tab: kit   LMB: attack   RMB: block   Space+dir: dodge", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(Palette.TEXT, 0.45))


func _vital_colour(v: Vitals, which: String, normal: Color) -> Color:
	match v.level(which):
		"empty":
			return Palette.BAD
		"low":
			return Palette.WARN
	return normal


func _meter(x: float, y: float, w: float, h: float, frac: float, col: Color, icon: String) -> void:
	if icon != "":
		Icons.draw(self, icon, Vector2(x - 16, y + h * 0.5), 14.0, col)
	draw_rect(Rect2(x - 2, y - 2, w + 4, h + 4), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(x, y, w * clampf(frac, 0.0, 1.0), h), col)


func _draw_feed(font: Font) -> void:
	var y := 110.0
	for f in _feed:
		var a := clampf((FEED_LIFE - f.t) / 1.5, 0.0, 1.0)
		var col: Color = Palette.SEVERITY.get(f.severity, Palette.TEXT)
		if f.faction != "":
			draw_circle(Vector2(36, y - 5), 5.0, Color(Palette.faction(f.faction), a))
		_txt(font, Vector2(48, y), f.text, HORIZONTAL_ALIGNMENT_LEFT, 640, 15, Color(col, a))
		y += 24.0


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
	_txt(font, r.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)


func _draw_extraction(font: Font) -> void:
	if scene.extract_exit == "":
		return
	var c := Vector2(size.x * 0.5, size.y * 0.5 + 90)
	var st: Dictionary = scene.raid.exit_state(scene.extract_exit, scene.camp.loadout.carrier_view(scene.camp.coin))
	var name: String = MapDb.exit_def(scene.raid.map_id, scene.extract_exit).name
	if st.state == "closed":
		_txt(font, Vector2(0, c.y), "%s is shut: %s" % [name, st.reason], HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Palette.BAD)
		return
	var frac: float = scene.extract_t / scene.EXTRACT_TIME
	var col: Color = Palette.EXIT_STATE[st.state]
	draw_arc(c, 30, 0, TAU, 40, Color(0, 0, 0, 0.5), 7.0)
	draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * frac, 40, col, 7.0)
	var line := "Leaving by %s" % name + ("  (%s)" % st.reason if st.state == "conditional" else "")
	_txt(font, Vector2(0, c.y + 56), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, col)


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
	var faction: String = scene.bridge.faction_of(best)
	var col := Palette.faction(faction)
	var x := size.x * 0.5 - 180
	_txt(font, Vector2(x, 96), "%s  ·  %s" % [best.display_name, FactionDb.faction_name(faction)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
	draw_rect(Rect2(x - 2, 102, 364, 12), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(x, 104, 360 * best.health / best.max_health, 8), col)


## Text with a dark outline, so it reads against bright sky and dark wood alike.
func _txt(font: Font, pos: Vector2, text: String, align: HorizontalAlignment, width: float, px: int, col: Color) -> void:
	draw_string_outline(font, pos, text, align, width, px, 4 if px >= 16 else 2, Color(0, 0, 0, 0.75 * col.a))
	draw_string(font, pos, text, align, width, px, col)
