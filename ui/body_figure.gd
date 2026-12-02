class_name BodyFigure
extends RefCounted
## The body as a figure from a surgeon's book: the "wound man" of the medieval leech-books, a man
## in hood, belted tunic, hose and pointed shoes, drawn in brown ink on vellum with his arms held
## a little out from his sides, each of his seven parts washed in a pigment for how whole it is
## (verdigris whole, ochre hurt, vermilion badly hurt, lamp-black ruined). A red drop on a part
## that bleeds, a pale crack on one that is broken. The user (2026-12-01): "redo the human limbs
## icon to be a medieval style instead".

## Where each part sits on a 68 x 141 figure: its marks are placed by these; OUTLINES is what is drawn.
const RECTS := {
	"head": Rect2(24, 0, 20, 22), "chest": Rect2(16, 26, 36, 30), "belly": Rect2(16, 60, 36, 24),
	"left_arm": Rect2(1, 30, 13, 46), "right_arm": Rect2(54, 30, 13, 46),
	"left_leg": Rect2(15, 88, 17, 50), "right_leg": Rect2(36, 88, 17, 50),
}
const SIZE := Vector2(68, 141)
## A man facing you: each side's part is drawn where the other's is on your own figure.
const MIRROR := {"left_arm": "right_arm", "right_arm": "left_arm", "left_leg": "right_leg", "right_leg": "left_leg"}
## Each part's outline on that figure. An arm and a leg are given for the figure's left; the right
## ones are their mirror (_outline). The head is a hood with its peak; the belly the tunic's skirt.
const OUTLINES := {
	"head": [Vector2(34, 0), Vector2(40, 2), Vector2(44, 9), Vector2(43, 17), Vector2(41, 23), Vector2(27, 23), Vector2(25, 17), Vector2(24, 9), Vector2(28, 2)],
	"chest": [Vector2(27, 24), Vector2(41, 24), Vector2(52, 28), Vector2(55, 34), Vector2(51, 39), Vector2(50, 57), Vector2(18, 57), Vector2(17, 39), Vector2(13, 34), Vector2(16, 28)],
	"belly": [Vector2(18, 60), Vector2(50, 60), Vector2(55, 84), Vector2(45, 86), Vector2(34, 84), Vector2(23, 86), Vector2(13, 84)],
	"left_arm": [Vector2(13, 31), Vector2(8, 35), Vector2(3, 49), Vector2(0, 64), Vector2(0, 72), Vector2(3, 77), Vector2(7, 75), Vector2(9, 66), Vector2(13, 51), Vector2(15, 40)],
	"left_leg": [Vector2(17, 87), Vector2(33, 87), Vector2(32, 104), Vector2(31, 120), Vector2(30, 133), Vector2(24, 137), Vector2(13, 141), Vector2(11, 138), Vector2(21, 131), Vector2(20, 113), Vector2(17, 99)],
}
## The pen's own lines over the washes, on the figure's left and middle (the right is mirrored):
## the face in its hood, the neck of the tunic, the belt and its buckle, the cuff, the knee.
const PEN := [
	[Vector2(29, 9), Vector2(30, 5), Vector2(34, 4), Vector2(38, 5), Vector2(39, 9), Vector2(38, 16), Vector2(34, 19), Vector2(30, 16), Vector2(29, 9)],
	[Vector2(29, 24), Vector2(34, 31), Vector2(39, 24)],
	[Vector2(34, 31), Vector2(34, 56)],
	[Vector2(18, 57), Vector2(50, 57), Vector2(50, 60), Vector2(18, 60), Vector2(18, 57)],
	[Vector2(32, 56), Vector2(36, 56), Vector2(36, 61), Vector2(32, 61), Vector2(32, 56)],
	[Vector2(34, 61), Vector2(33, 70), Vector2(34, 78)],
]
const PEN_BOTH := [
	[Vector2(1, 68), Vector2(8, 70)],
	[Vector2(20, 110), Vector2(32, 111)],
	[Vector2(24, 62), Vector2(21, 84)],
]
const INK := Color(0.17, 0.11, 0.07)
const VELLUM := Color(0.62, 0.54, 0.38, 0.9)
const VELLUM_EDGE := Color(0.42, 0.34, 0.2)
const WHOLE := Color(0.38, 0.56, 0.44)      # verdigris
const HURT := Color(0.82, 0.62, 0.24)       # ochre
const BADLY := Color(0.74, 0.22, 0.15)      # vermilion
const RUINED := Color(0.13, 0.09, 0.07)     # lamp-black
const HEAVY_BLEED := Color("#ff4a3a")
const BLEED := Color("#d0483a")
const FRACTURE := Color("#d0a03a")
const PAIN := Color("#c9906a")
const MARGIN := 9.0   # the vellum round the figure, on the figure's own scale


static func part_colour(body: Body, part: String) -> Color:
	if body.ruined(part):
		return RUINED
	var f := body.fraction(part)
	if f > 0.7:
		return WHOLE
	if f > 0.35:
		return HURT
	return BADLY


## The leaf of vellum the figure is drawn on, for a figure at pos and scale: ruled round twice
## in ink, as a page is.
static func draw_leaf(ci: CanvasItem, pos: Vector2, scale: float) -> void:
	var leaf := Rect2(pos - Vector2.ONE * MARGIN * scale, (SIZE + Vector2.ONE * MARGIN * 2.0) * scale)
	UiKit.rounded(ci, leaf, VELLUM, 7.0 * scale, INK, 2.0)
	UiKit.rounded(ci, leaf.grow(-4.0 * scale), Color.TRANSPARENT, 4.0 * scale, VELLUM_EDGE, 1.0)


## Draws the figure at pos, scaled. pulse: a 0..1 beat for the heavy-bleed outline.
## facing: the figure is a man facing you (an enemy), so his left is drawn on your right; without
## it, your own body, whose left is on your left.
static func draw_figure(ci: CanvasItem, body: Body, pos: Vector2, scale: float, pulse := 0.0, facing := false) -> void:
	for drawn in Body.PARTS:
		var part: String = MIRROR.get(drawn, drawn) if facing else drawn
		var r: Rect2 = RECTS[drawn]
		var rr := Rect2(pos + r.position * scale, r.size * scale)
		var edge := _outline(drawn)
		for i in edge.size():
			edge[i] = pos + edge[i] * scale
		ci.draw_colored_polygon(edge, part_colour(body, part))
		edge.append(edge[0])
		ci.draw_polyline(edge, INK, 1.6 * scale, true)
		if body.heavy[part]:
			ci.draw_polyline(edge, Color(HEAVY_BLEED, 0.5 + 0.5 * pulse), 2.5, true)
		if body.light[part] > 0 or body.heavy[part]:
			var c := rr.position + Vector2(rr.size.x * 0.5, rr.size.y * 0.35)
			_drop(ci, c, 3.5 * scale, HEAVY_BLEED if body.heavy[part] else BLEED)
		if body.broken[part]:
			var a := rr.position + Vector2(rr.size.x * 0.2, rr.size.y * 0.55)
			var b := rr.position + Vector2(rr.size.x * 0.8, rr.size.y * 0.62)
			ci.draw_polyline(PackedVector2Array([a, (a + b) * 0.5 + Vector2(0, -4 * scale), b]), Color(0.95, 0.92, 0.85), 1.5)
	for line: Array in PEN:
		_pen(ci, line, pos, scale, false)
	for line: Array in PEN_BOTH:
		_pen(ci, line, pos, scale, false)
		_pen(ci, line, pos, scale, true)


## The figure's bare outline, every part in one wash and one line: what the slots of what you
## wear stand on (YouPanel).
static func draw_outline(ci: CanvasItem, pos: Vector2, scale: float, wash: Color, line: Color) -> void:
	for part in Body.PARTS:
		var edge := _outline(part)
		for i in edge.size():
			edge[i] = pos + edge[i] * scale
		ci.draw_colored_polygon(edge, wash)
		edge.append(edge[0])
		ci.draw_polyline(edge, line, 1.5, true)


## One of the pen's lines, or its mirror on the figure's right.
static func _pen(ci: CanvasItem, line: Array, pos: Vector2, scale: float, mirrored: bool) -> void:
	var drawn := PackedVector2Array()
	for p: Vector2 in line:
		drawn.append(pos + Vector2(SIZE.x - p.x if mirrored else p.x, p.y) * scale)
	ci.draw_polyline(drawn, INK, 1.0 * scale, true)


## A part's outline on the figure: a right limb is the left one's mirror.
static func _outline(part: String) -> PackedVector2Array:
	if OUTLINES.has(part):
		return PackedVector2Array(OUTLINES[part])
	var out := PackedVector2Array()
	for p: Vector2 in OUTLINES[part.replace("right", "left")]:
		out.append(Vector2(SIZE.x - p.x, p.y))
	return out


static func _drop(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(0, r * 0.4), r, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.8, 0), c + Vector2(0, -r * 1.6), c + Vector2(r * 0.8, 0)]), col)


## Each part's name and health in a column at pos (the kit screen). Returns the height used.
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
