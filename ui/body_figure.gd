class_name BodyFigure
extends RefCounted
## The body drawn as the browser version drew it: seven parts on a figure, each coloured by how
## whole it is (green whole, amber hurt, red badly hurt, black ruined), with a red drop on a
## bleeding part and a white crack on a broken one; beside it each part's health in numbers, and
## the body's state (bleeding, fracture, in pain) in its warning colours.

## Where each part sits on a 68 × 141 figure (the browser's own layout).
const RECTS := {
	"head": Rect2(24, 0, 20, 22), "chest": Rect2(16, 26, 36, 30), "belly": Rect2(18, 58, 32, 22),
	"left_arm": Rect2(2, 26, 11, 50), "right_arm": Rect2(55, 26, 11, 50),
	"left_leg": Rect2(17, 83, 15, 58), "right_leg": Rect2(36, 83, 15, 58),
}
const SIZE := Vector2(68, 141)
const HEAVY_BLEED := Color("#ff4a3a")
const BLEED := Color("#d0483a")
const FRACTURE := Color("#d0a03a")
const PAIN := Color("#c9906a")


static func part_colour(body: Body, part: String) -> Color:
	if body.ruined(part):
		return Color(0.12, 0.04, 0.03)
	var f := body.fraction(part)
	if f > 0.7:
		return Palette.GOOD.darkened(0.25)
	if f > 0.35:
		return Palette.WARN.darkened(0.1)
	return Palette.BAD


## Draws the figure at pos, scaled. pulse: a 0..1 beat for the heavy-bleed outline.
static func draw_figure(ci: CanvasItem, body: Body, pos: Vector2, scale: float, pulse := 0.0) -> void:
	for part in Body.PARTS:
		var r: Rect2 = RECTS[part]
		var rr := Rect2(pos + r.position * scale, r.size * scale)
		ci.draw_rect(rr, part_colour(body, part))
		ci.draw_rect(rr, Color(0, 0, 0, 0.6), false, 1.0)
		if body.heavy[part]:
			ci.draw_rect(rr.grow(1.5), Color(HEAVY_BLEED, 0.5 + 0.5 * pulse), false, 2.5)
		if body.light[part] > 0 or body.heavy[part]:
			var c := rr.position + Vector2(rr.size.x * 0.5, rr.size.y * 0.35)
			_drop(ci, c, 3.5 * scale, HEAVY_BLEED if body.heavy[part] else BLEED)
		if body.broken[part]:
			var a := rr.position + Vector2(rr.size.x * 0.2, rr.size.y * 0.55)
			var b := rr.position + Vector2(rr.size.x * 0.8, rr.size.y * 0.62)
			ci.draw_polyline(PackedVector2Array([a, (a + b) * 0.5 + Vector2(0, -4 * scale), b]), Color(0.95, 0.92, 0.85), 1.5)


static func _drop(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(0, r * 0.4), r, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.8, 0), c + Vector2(0, -r * 1.6), c + Vector2(r * 0.8, 0)]), col)


## Each part's name and health in a column at pos. Returns the height used.
static func draw_numbers(ci: CanvasItem, body: Body, pos: Vector2, font_size := 13) -> float:
	var font := ThemeDB.fallback_font
	var y := pos.y
	for part in Body.PARTS:
		var col := part_colour(body, part).lightened(0.35)
		var name := str(Body.NAMES[part]).capitalize()
		_outlined(ci, font, Vector2(pos.x, y), name, font_size, col)
		_outlined(ci, font, Vector2(pos.x + 92, y), "%d/%d" % [ceili(maxf(body.hp[part], 0.0)), int(body.max_hp[part])], font_size, col)
		y += font_size + 4
	return y - pos.y


## What is wrong, worst first, each in its colour.
static func states(body: Body) -> Array:
	var out := []
	var b := body.bleeding()
	if b.y > 0:
		out.append(["Heavy bleeding", HEAVY_BLEED])
	if b.x > 0:
		out.append(["Bleeding" + (" ×%d" % b.x if b.x > 1 else ""), BLEED])
	if body.has_fracture():
		out.append(["Fracture", FRACTURE])
	if body.in_pain():
		out.append(["In pain", PAIN])
	if body.numbed():
		out.append(["Numbed", Palette.COLD])
	return out


static func _outlined(ci: CanvasItem, font: Font, at: Vector2, text: String, size: int, col: Color) -> void:
	ci.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, 0.75))
	ci.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
