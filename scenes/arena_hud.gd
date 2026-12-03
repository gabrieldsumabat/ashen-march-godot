extends Control
## Bare test HUD: your health and stamina, the raider's, recent events, controls.

const LEFT := 40.0
const HEALTH_LIFT := 84.0       # pixels up from the bottom of the screen
const HEALTH_SIZE := Vector2(300, 12)
const BREATH_LIFT := 64.0
const BREATH_SIZE := Vector2(300, 8)
const BREATH_LABEL_AT := Vector2(346, -55)   # from the bottom left corner
const WEAPON_LIFT := 96.0
const CONTROLS_LIFT := 26.0
const EVENT_HIGH := 0.64        # shares of the screen's height
const DEAD_HIGH := 0.45
const EVENT_LEFT := -80.0       # from the middle of the screen
const DEAD_LEFT := -150.0
const KILLS_LEFT := -200.0      # from the right edge
const FOE_HALF_WIDE := 180.0
const FOE_BARS_WIDE := 360.0
const FOE_SEEN_FROM := 25.0
const FOE_AIM := 0.9
const EVENT_SECONDS := 1.4
const FOE_EVENT_SECONDS := 1.2
const BAR_FRAME := 2.0
const CROSSHAIR_RADIUS := 2.0
const WATCH_TOP := 90.0        # pixels down from the top: the watch's lines
const WATCH_LINE := 20.0

var player: Player
var raider: Fighter
var kills := 0
var watch: ArenaWatch = null   # --watch: the keys, the parties on the field, what befell them


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	size = get_viewport_rect().size
	queue_redraw()


func _bar(pos: Vector2, size: Vector2, frac: float, col: Color) -> void:
	draw_rect(Rect2(pos - Vector2.ONE * BAR_FRAME, size + Vector2.ONE * BAR_FRAME * 2.0), Palette.SHADE_BAR)
	draw_rect(Rect2(pos, Vector2(size.x * clampf(frac, 0, 1), size.y)), col)


func _draw() -> void:
	var font := get_theme_default_font()
	var sz := size
	draw_circle(sz * 0.5, CROSSHAIR_RADIUS, Palette.CROSSHAIR)
	if player:
		_bar(Vector2(LEFT, sz.y - HEALTH_LIFT), HEALTH_SIZE, player.health / player.max_health, Palette.ARENA_HEALTH)
		# breath: swinging, blocking and pushing all draw on it
		_bar(Vector2(LEFT, sz.y - BREATH_LIFT), BREATH_SIZE, player.stamina / player.max_stamina, Palette.ARENA_BREATH)
		draw_string(font, Vector2(BREATH_LABEL_AT.x, sz.y + BREATH_LABEL_AT.y), "Breath", HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.FINE, Color(Palette.TEXT, 0.7))
		if Fighter.now() - player.last_event_at < EVENT_SECONDS:
			draw_string(font, Vector2(sz.x * 0.5 + EVENT_LEFT, sz.y * EVENT_HIGH), player.last_event, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LARGE, Palette.TEXT)
		if player.dead:
			draw_string(font, Vector2(sz.x * 0.5 + DEAD_LEFT, sz.y * DEAD_HIGH), "You are dead.  R (or F9) to try again.", HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.DISPLAY, Palette.TEXT)
	# the enemy under your crosshair
	raider = null
	if player:
		var best := FOE_AIM
		for f in get_tree().get_nodes_in_group("fighters"):
			if f == player or f.dead:
				continue
			var to: Vector3 = (f.global_position + Vector3.UP * 1.2) - player.cam.global_position
			var dot := (-player.cam.global_transform.basis.z).dot(to.normalized())
			if to.length() < FOE_SEEN_FROM and dot > best:
				best = dot
				raider = f
		draw_string(font, Vector2(LEFT, sz.y - WEAPON_LIFT), player.weapon_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LEAD, Palette.TEXT)
	if raider and not raider.dead:
		var x := sz.x * 0.5 - FOE_HALF_WIDE
		draw_string(font, Vector2(x, 30), raider.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LEAD, Palette.TEXT)
		_bar(Vector2(x, 40), Vector2(FOE_BARS_WIDE, 8), raider.health / raider.max_health, Palette.ARENA_HEALTH)
		_bar(Vector2(x, 54), Vector2(FOE_BARS_WIDE, 4), raider.stamina / raider.max_stamina, Palette.ARENA_BREATH)
		if Fighter.now() - raider.last_event_at < FOE_EVENT_SECONDS:
			draw_string(font, Vector2(x + FOE_BARS_WIDE + 20, 50), raider.last_event, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LEAD, Palette.TEXT)
	if watch:
		var y := WATCH_TOP
		for line in watch.lines():
			draw_string(font, Vector2(LEFT, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.SMALL, Palette.TEXT)
			y += WATCH_LINE
	draw_string(font, Vector2(sz.x + KILLS_LEFT, 30), "Felled: %d" % kills, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LEAD, Palette.TEXT)
	draw_string(font, Vector2(LEFT, sz.y - CONTROLS_LIFT),
		"LMB: attack (hold: heavy)   RMB: block   RMB+LMB: push   Space+A/D/S: dodge   Space: jump   Shift (hold): run   Ctrl: crouch   Q: torch   F5: last weapon   F1-F4: sword / axe / spear / greatsword   F9: restart",
		HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.SMALL, Color(Palette.TEXT, 0.6))
