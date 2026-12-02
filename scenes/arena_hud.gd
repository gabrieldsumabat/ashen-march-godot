extends Control
## Bare test HUD: your health and stamina, the raider's, recent events, controls.

var player: Player
var raider: Fighter
var kills := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	size = get_viewport_rect().size
	queue_redraw()


func _bar(pos: Vector2, size: Vector2, frac: float, col: Color) -> void:
	draw_rect(Rect2(pos - Vector2(2, 2), size + Vector2(4, 4)), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(pos, Vector2(size.x * clampf(frac, 0, 1), size.y)), col)


func _draw() -> void:
	var font := get_theme_default_font()
	var sz := size
	var txt := Color(0.92, 0.88, 0.8)
	var blood := Color(0.62, 0.1, 0.07, 0.9)
	var wind := Color(0.78, 0.7, 0.32, 0.9)
	draw_circle(sz * 0.5, 2.0, Color(1, 1, 1, 0.5))
	if player:
		_bar(Vector2(40, sz.y - 84), Vector2(300, 12), player.health / player.max_health, blood)
		# breath: swinging, blocking and pushing all draw on it
		_bar(Vector2(40, sz.y - 64), Vector2(300, 8), player.stamina / player.max_stamina, wind)
		draw_string(font, Vector2(346, sz.y - 55), "Breath", HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.FINE, Color(txt, 0.7))
		if Fighter.now() - player.last_event_at < 1.4:
			draw_string(font, Vector2(sz.x * 0.5 - 80, sz.y * 0.64), player.last_event, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LARGE, txt)
		if player.dead:
			draw_string(font, Vector2(sz.x * 0.5 - 150, sz.y * 0.45), "You are dead.  R (or F9) to try again.", HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.DISPLAY, txt)
	# the enemy under your crosshair
	raider = null
	if player:
		var best := 0.9
		for f in get_tree().get_nodes_in_group("fighters"):
			if f == player or f.dead:
				continue
			var to: Vector3 = (f.global_position + Vector3.UP * 1.2) - player.cam.global_position
			var dot := (-player.cam.global_transform.basis.z).dot(to.normalized())
			if to.length() < 25.0 and dot > best:
				best = dot
				raider = f
		draw_string(font, Vector2(40, sz.y - 96), player.weapon_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LEAD, txt)
	if raider and not raider.dead:
		var x := sz.x * 0.5 - 180
		draw_string(font, Vector2(x, 30), raider.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LEAD, txt)
		_bar(Vector2(x, 40), Vector2(360, 8), raider.health / raider.max_health, blood)
		_bar(Vector2(x, 54), Vector2(360, 4), raider.stamina / raider.max_stamina, wind)
		if Fighter.now() - raider.last_event_at < 1.2:
			draw_string(font, Vector2(x + 380, 50), raider.last_event, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LEAD, txt)
	draw_string(font, Vector2(sz.x - 200, 30), "Felled: %d" % kills, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.LEAD, txt)
	draw_string(font, Vector2(40, sz.y - 26),
		"LMB: attack (hold: heavy)   RMB: block   RMB+LMB: push   Space+A/D/S: dodge   Space: jump   Shift (hold): run   Ctrl: crouch   Q: torch   F5: last weapon   F1-F4: sword / axe / spear / greatsword   F9: restart",
		HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.SMALL, Color(0.85, 0.85, 0.85, 0.6))
