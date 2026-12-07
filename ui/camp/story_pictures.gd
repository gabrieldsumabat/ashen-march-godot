class_name StoryPictures
extends RefCounted
## The story's pictures, drawn on parchment as a scribe might have drawn them in the margin of a
## chronicle: flat washes of colour inked round, figures all of a height, the ground a line. One
## to a page of the first day's telling (Prologue.PAGES "picture"):
##   hired    Dunmere pays the Grey Company: the town, a purse changing hands, the Company's file
##   duke     the Duke's host, a wood of spears under his banner, rolls over the Company's few
##   cellar   the alehouse burning above, and under the ground the cellar: Maud's people round a
##            candle, and you coming down the ladder
##   road     the road south out of the ruins, past the Duke's pickets, a cart on it, home under the sun
##   colours  what each colour of the game says
## Everything is placed in units of the picture's height (x from 0 to WIDE, y from 0 down to 1).

const WIDE := 16.0 / 9.0
const KINDS: Array[String] = ["hired", "duke", "cellar", "road", "colours"]
const INK := Palette.MAP_INK
const PEN := 0.0045            # the pen's width, of the picture's height
const GROUND := 0.84
const GREY := Palette.MATERIAL_CLOAK
const DUKE_RED := Color("8a2a22")
const DUKE_GOLD := Color("c9962e")
const TOWN_BROWN := Color("7a5a3a")
const GRASS := Color("8f9a5a")
const EARTH := Color("5d4630")
const THATCH := Color("b89a55")
const DAUB := Color("d9cfae")
const SKIN := Palette.MATERIAL_SKIN
const NIGHT := Color("3a3550")
## What each colour says of a thing you might do, on the colours page.
const COLOURS := [
	[Palette.GOOD, "Green", "you can"],
	[Palette.WARN, "Amber", "you can, at a cost"],
	[Palette.BAD, "Red", "you can't"],
	[Palette.GOLD, "Gold", "the story wants it"],
	[Palette.COLD, "Blue", "not open to you yet"],
]


static func has(kind: String) -> bool:
	return KINDS.has(kind)


## Draws the picture of that kind into r on ci (a Control, for its font).
static func draw(ci: Control, kind: String, r: Rect2) -> void:
	var pen := Quill.new(ci, r)
	pen.leaf()
	match kind:
		"hired":
			_hired(pen)
		"duke":
			_duke(pen)
		"cellar":
			_cellar(pen)
		"road":
			_road(pen)
		"colours":
			_colours(pen)
	pen.border()


static func _hired(q: Quill) -> void:
	q.sky_wash(Color(DAUB, 0.0), Color("c9b98a"))
	q.ground(GROUND, GRASS)
	q.church(0.2, GROUND, 0.5)
	q.house(0.42, GROUND, 0.26, false)
	q.house(0.62, GROUND, 0.3, false)
	q.house(0.05, GROUND, 0.22, false)
	q.words("Dunmere", Vector2(0.3, 0.2), 0.055)
	q.man(Vector2(0.86, GROUND), 0.3, 1.0, TOWN_BROWN, {"hood": Color("5a6a4a")})
	q.man(Vector2(1.04, GROUND), 0.32, -1.0, GREY, {"helm": true, "sword": true})
	q.purse(Vector2(0.95, GROUND - 0.19))
	q.banner(Vector2(1.2, GROUND), 0.62, GREY, Color("e6e0d0"), "chevron")
	for i in 5:
		q.man(Vector2(1.26 + i * 0.1, GROUND - 0.004 * (i % 2)), 0.31, -1.0, GREY.darkened(0.06 * (i % 2)), {"helm": true, "spear": 0.52, "shield": GREY.lightened(0.25)})
	q.words("the Grey Company", Vector2(1.42, 0.2), 0.05)


static func _duke(q: Quill) -> void:
	q.sky_wash(Color("b5503a", 0.35), Color("d8b070", 0.25))
	q.ground(GROUND, Color("9a8a55"))
	q.banner(Vector2(0.2, GROUND), 0.74, DUKE_RED, DUKE_GOLD, "crown")
	q.banner(Vector2(0.62, GROUND), 0.68, DUKE_GOLD, DUKE_RED, "pale")
	for row in 3:
		for i in 8 - row:
			var at := Vector2(0.08 + i * 0.105 + row * 0.05, GROUND - 0.035 * (2 - row))
			var red := (i + row) % 2 == 0
			q.man(at, 0.32, 1.0, DUKE_RED if red else DUKE_GOLD.darkened(0.15), {"helm": true, "spear": 0.55 + 0.03 * ((i * 7 + row * 3) % 4), "shield": DUKE_GOLD if red else DUKE_RED, "kite": true})
	q.words("the Duke's host", Vector2(1.3, 0.17), 0.055)
	q.man(Vector2(1.12, GROUND), 0.31, -1.0, GREY, {"helm": true, "sword_up": true, "shield": GREY.lightened(0.25)})
	q.man(Vector2(1.36, GROUND + 0.012), 0.3, 1.0, GREY.darkened(0.08), {"fallen": true})
	q.man(Vector2(1.22, GROUND + 0.035), 0.3, -1.0, GREY, {"fallen": true, "helm": true})
	q.broken_banner(Vector2(1.5, GROUND), GREY)
	q.man(Vector2(1.62, GROUND), 0.3, 1.0, GREY, {"running": true})


static func _cellar(q: Quill) -> void:
	var top := 0.5
	q.sky_wash(Color(NIGHT, 0.55), Color("b5503a", 0.3))
	q.box(Rect2(0.0, top, WIDE, 1.0 - top), EARTH, false)
	q.line([Vector2(0.0, top), Vector2(WIDE, top)], INK, 1.5)
	q.house(0.52, top, 0.34, true)
	q.fire(Vector2(0.62, top - 0.36), 0.16)
	q.fire(Vector2(0.86, top - 0.3), 0.12)
	q.smoke(Vector2(0.74, top - 0.44))
	q.words("the alehouse", Vector2(0.3, 0.14), 0.05)
	q.man(Vector2(1.36, top), 0.27, -1.0, DUKE_RED, {"helm": true, "torch": true, "shield": DUKE_GOLD, "kite": true})
	q.man(Vector2(1.52, top), 0.27, -1.0, DUKE_GOLD.darkened(0.15), {"helm": true, "spear": 0.45})
	var room := Rect2(0.42, top + 0.1, 0.98, 0.34)
	q.vault(room, Color("cdb47c"))
	q.glow(Vector2(room.position.x + 0.52, room.end.y - 0.1), 0.26)
	q.ladder(Vector2(room.position.x + 0.1, top - 0.02), room.end.y)
	q.man(Vector2(room.position.x + 0.2, room.end.y - 0.07), 0.24, 1.0, GREY, {"helm": true, "sword": true})
	q.barrel(Vector2(room.end.x - 0.1, room.end.y), 0.11)
	q.barrel(Vector2(room.end.x - 0.22, room.end.y), 0.09)
	q.candle(Vector2(room.position.x + 0.52, room.end.y))
	q.man(Vector2(room.position.x + 0.4, room.end.y), 0.22, 1.0, Color("7a4a3a"), {"kerchief": Color("e6e0d0"), "gown": true})
	q.man(Vector2(room.position.x + 0.62, room.end.y), 0.17, -1.0, Color("5a6a4a"), {"hood": Color("7a6a4a")})
	q.man(Vector2(room.position.x + 0.7, room.end.y), 0.2, -1.0, TOWN_BROWN, {})
	q.man(Vector2(room.position.x + 0.3, room.end.y), 0.14, 1.0, Color("8a7a4a"), {})
	q.words("the cellar", Vector2(1.52, room.position.y + 0.2), 0.05, Color("e6dcc0"))


static func _road(q: Quill) -> void:
	q.sky_wash(Color("d8b070", 0.0), Color("e0b860", 0.45))
	q.ground(0.3, GRASS.lightened(0.1))
	q.hills(0.3)
	q.sun(Vector2(1.5, 0.3), 0.1)
	q.words("home", Vector2(1.5, 0.12), 0.055)
	var road: Array[Vector2] = [Vector2(0.22, 0.42), Vector2(0.5, 0.52), Vector2(0.62, 0.68), Vector2(0.9, 0.78), Vector2(1.2, 0.66), Vector2(1.34, 0.46), Vector2(1.48, 0.33)]
	q.road(road, 0.05)
	q.house(0.06, 0.44, 0.2, true)
	q.house(0.24, 0.4, 0.16, true)
	q.smoke(Vector2(0.2, 0.2))
	q.words("Dunmere", Vector2(0.2, 0.52), 0.045)
	q.tent(Vector2(0.98, 0.56), 0.13, DUKE_RED)
	q.tent(Vector2(1.1, 0.53), 0.1, DUKE_GOLD)
	q.banner(Vector2(0.9, 0.56), 0.26, DUKE_RED, DUKE_GOLD, "crown")
	q.man(Vector2(0.82, 0.6), 0.13, -1.0, DUKE_RED, {"helm": true, "spear": 0.22})
	q.words("the Duke's pickets", Vector2(1.06, 0.655), 0.042)
	q.cart(Vector2(0.72, 0.8), 0.2)
	q.man(Vector2(0.9, 0.86), 0.17, 1.0, GREY, {"helm": true, "sword": true})
	q.man(Vector2(0.58, 0.8), 0.15, 1.0, Color("7a4a3a"), {"kerchief": Color("e6e0d0"), "gown": true})
	q.man(Vector2(0.5, 0.78), 0.12, 1.0, Color("5a6a4a"), {})
	q.arrow_south(Vector2(1.62, 0.78), 0.14)


static func _colours(q: Quill) -> void:
	var y := 0.17
	for c: Array in COLOURS:
		q.swatch(Vector2(0.36, y), 0.1, c[0])
		q.words(str(c[1]), Vector2(0.62, y + 0.072), 0.07, (c[0] as Color).darkened(0.45), HORIZONTAL_ALIGNMENT_LEFT)
		q.words(str(c[2]), Vector2(0.92, y + 0.072), 0.062, INK, HORIZONTAL_ALIGNMENT_LEFT)
		y += 0.145


## The scribe's pen: every shape the pictures are made of, placed in units of the picture's height.
class Quill:
	extends RefCounted
	const BLOTS := [[0.2, 0.3, 0.3], [1.4, 0.8, 0.36], [0.9, 0.1, 0.25], [1.6, 0.25, 0.2], [0.5, 0.9, 0.28]]

	var ci: Control
	var rect: Rect2
	var unit := 1.0
	var origin := Vector2.ZERO

	func _init(on: Control, r: Rect2) -> void:
		ci = on
		rect = r
		unit = minf(r.size.y, r.size.x / StoryPictures.WIDE)
		origin = r.position + (r.size - Vector2(StoryPictures.WIDE, 1.0) * unit) * 0.5

	func at(p: Vector2) -> Vector2:
		return origin + p * unit

	func pts(points: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p: Vector2 in points:
			out.append(at(p))
		return out

	func pen_px(times := 1.0) -> float:
		return maxf(1.0, StoryPictures.PEN * unit * times)

	## The parchment itself: its colour, darker toward the edges, a few old stains.
	func leaf() -> void:
		ci.draw_rect(rect, Palette.MAP_PAPER)
		for blot: Array in BLOTS:
			ci.draw_circle(at(Vector2(blot[0], blot[1])), float(blot[2]) * unit, Color(Palette.MAP_FRAME, 0.045))
		var edge := 0.09 * unit
		var dark := Color(Palette.MAP_FRAME, 0.28)
		var none := Color(Palette.MAP_FRAME, 0.0)
		var a := rect.position
		var b := rect.end
		for side: Array in [[a, Vector2(b.x, a.y), Vector2(b.x, a.y + edge), Vector2(a.x, a.y + edge)], [Vector2(a.x, b.y), b, Vector2(b.x, b.y - edge), Vector2(a.x, b.y - edge)],
				[a, Vector2(a.x, b.y), Vector2(a.x + edge, b.y), Vector2(a.x + edge, a.y)], [Vector2(b.x, a.y), b, Vector2(b.x - edge, b.y), Vector2(b.x - edge, a.y)]]:
			ci.draw_polygon(PackedVector2Array(side), PackedColorArray([dark, dark, none, none]))

	## A rule in the scribe's red inside the leaf's edge, a thin one in ink inside that.
	func border() -> void:
		var inset := 0.03 * unit
		ci.draw_rect(rect.grow(-inset), Palette.RUBRIC, false, pen_px(1.6))
		ci.draw_rect(rect.grow(-inset - pen_px(3.0)), Color(StoryPictures.INK, 0.6), false, pen_px(0.6))

	func fill(points: Array, col: Color, inked := true) -> void:
		var poly := pts(points)
		ci.draw_colored_polygon(poly, col)
		if inked:
			poly.append(poly[0])
			ci.draw_polyline(poly, StoryPictures.INK, pen_px(), true)

	func line(points: Array, col: Color, times := 1.0) -> void:
		ci.draw_polyline(pts(points), col, pen_px(times), true)

	func box(r: Rect2, col: Color, inked := true) -> void:
		fill([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], col, inked)

	func disc(c: Vector2, radius: float, col: Color, inked := true) -> void:
		ci.draw_circle(at(c), radius * unit, col)
		if inked:
			ci.draw_arc(at(c), radius * unit, 0.0, TAU, 24, StoryPictures.INK, pen_px(), true)

	func words(text: String, c: Vector2, high: float, col := StoryPictures.INK, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
		var font := ci.get_theme_default_font()
		var px := maxi(8, int(high * unit))
		var wide := 0.9 * unit
		var from := at(c) - (Vector2(wide * 0.5, 0.0) if align == HORIZONTAL_ALIGNMENT_CENTER else Vector2.ZERO)
		ci.draw_string(font, from, text, align, wide, px, col)

	## A wash of colour down the sky, from the top's to the horizon's.
	func sky_wash(top: Color, low: Color) -> void:
		var a := at(Vector2.ZERO)
		var b := at(Vector2(StoryPictures.WIDE, StoryPictures.GROUND))
		ci.draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), PackedColorArray([top, top, low, low]))

	## The ground from a height down, and the line it meets the sky in.
	func ground(y: float, col: Color) -> void:
		box(Rect2(0.0, y, StoryPictures.WIDE, 1.0 - y), Color(col, 0.75), false)
		var edge: Array[Vector2] = []
		for i in 25:
			var x := StoryPictures.WIDE * i / 24.0
			edge.append(Vector2(x, y + 0.004 * sin(i * 1.7)))
		line(edge, StoryPictures.INK, 1.3)

	func hills(y: float) -> void:
		for h: Array in [[0.5, 0.5, 0.09], [1.05, 0.44, 0.07], [1.45, 0.6, 0.11]]:
			var ridge: Array[Vector2] = []
			for i in 13:
				var t := i / 12.0
				ridge.append(Vector2(float(h[0]) + (t - 0.5) * float(h[1]), y - sin(t * PI) * float(h[2])))
			fill(ridge, StoryPictures.GRASS.darkened(0.12))

	func sun(c: Vector2, radius: float) -> void:
		for i in 12:
			var a := TAU * i / 12.0
			line([c + Vector2(cos(a), sin(a)) * radius * 1.25, c + Vector2(cos(a), sin(a)) * radius * 1.7], StoryPictures.DUKE_GOLD, 1.4)
		disc(c, radius, Palette.GOLD)

	## A house of timber and daub under thatch, its foot on the ground at (x, y); burnt: its roof
	## gone to rafters and a wall fallen in.
	func house(x: float, y: float, high: float, burnt: bool) -> void:
		var w := high * 0.95
		var wall := high * 0.55
		box(Rect2(x, y - wall, w, wall), StoryPictures.DAUB.darkened(0.35 if burnt else 0.0))
		for i in 4:
			var u := x + w * i / 3.0
			line([Vector2(u, y), Vector2(u, y - wall)], Palette.MATERIAL_WOOD_DARK, 1.6)
		line([Vector2(x, y - wall), Vector2(x + w / 3.0, y)], Palette.MATERIAL_WOOD_DARK, 1.3)
		line([Vector2(x + w, y - wall), Vector2(x + w * 2.0 / 3.0, y)], Palette.MATERIAL_WOOD_DARK, 1.3)
		box(Rect2(x + w * 0.4, y - wall * 0.55, w * 0.2, wall * 0.55), Palette.MATERIAL_WOOD_DARK)
		var peak := Vector2(x + w * 0.5, y - high)
		if burnt:
			for i in 5:
				var u := x - w * 0.06 + w * 1.12 * i / 4.0
				line([Vector2(u, y - wall), peak], Palette.MATERIAL_WOOD_DARK.darkened(0.4), 1.5)
			return
		fill([Vector2(x - w * 0.08, y - wall), peak, Vector2(x + w * 1.08, y - wall)], StoryPictures.THATCH)

	func church(x: float, y: float, high: float) -> void:
		var w := high * 0.32
		box(Rect2(x + w, y - high * 0.42, high * 0.5, high * 0.42), Color("b9b2a0"))
		fill([Vector2(x + w, y - high * 0.42), Vector2(x + w + high * 0.25, y - high * 0.62), Vector2(x + w + high * 0.5, y - high * 0.42)], Color("6a6a72"))
		box(Rect2(x, y - high * 0.7, w, high * 0.7), Color("c4bda8"))
		fill([Vector2(x - w * 0.1, y - high * 0.7), Vector2(x + w * 0.5, y - high), Vector2(x + w * 1.1, y - high * 0.7)], Color("6a6a72"))
		line([Vector2(x + w * 0.5, y - high), Vector2(x + w * 0.5, y - high * 1.12)], StoryPictures.INK, 1.4)
		line([Vector2(x + w * 0.3, y - high * 1.06), Vector2(x + w * 0.7, y - high * 1.06)], StoryPictures.INK, 1.4)
		box(Rect2(x + w * 0.35, y - high * 0.5, w * 0.3, high * 0.16), StoryPictures.NIGHT)

	## A banner on its pole, the pole's foot at p: a field, and on it a device in another colour
	## ("chevron", "crown" or "pale").
	func banner(p: Vector2, high: float, field: Color, device: Color, kind: String) -> void:
		line([p, p - Vector2(0, high)], Palette.MATERIAL_WOOD_DARK, 2.0)
		var top := p - Vector2(0, high)
		var w := high * 0.34
		var h := high * 0.3
		fill([top, top + Vector2(w, 0.02), top + Vector2(w * 0.82, h * 0.5), top + Vector2(w, h), top + Vector2(0, h)], field)
		var c := top + Vector2(w * 0.45, h * 0.5)
		match kind:
			"chevron":
				line([c + Vector2(-w * 0.28, h * 0.22), c + Vector2(0, -h * 0.2), c + Vector2(w * 0.28, h * 0.22)], device, 2.4)
			"crown":
				fill([c + Vector2(-w * 0.25, h * 0.22), c + Vector2(-w * 0.25, -h * 0.2), c + Vector2(-w * 0.12, h * 0.0), c + Vector2(0, -h * 0.26), c + Vector2(w * 0.12, h * 0.0),
					c + Vector2(w * 0.25, -h * 0.2), c + Vector2(w * 0.25, h * 0.22)], device)
			"pale":
				box(Rect2(top.x + w * 0.3, top.y + 0.012, w * 0.22, h - 0.02), device, false)

	func broken_banner(p: Vector2, field: Color) -> void:
		line([p, p + Vector2(0.03, -0.16)], Palette.MATERIAL_WOOD_DARK, 2.0)
		line([p + Vector2(0.05, 0.0), p + Vector2(0.24, -0.02)], Palette.MATERIAL_WOOD_DARK, 2.0)
		fill([p + Vector2(0.12, -0.012), p + Vector2(0.24, -0.02), p + Vector2(0.27, 0.03), p + Vector2(0.2, 0.02), p + Vector2(0.14, 0.04)], field)

	## A purse and the silver falling from it.
	func purse(c: Vector2) -> void:
		fill([c + Vector2(-0.022, 0.0), c + Vector2(-0.012, -0.03), c + Vector2(0.012, -0.03), c + Vector2(0.022, 0.0), c + Vector2(0.0, 0.016)], Palette.MATERIAL_WOOD)
		for i in 3:
			disc(c + Vector2(-0.016 + i * 0.016, 0.04 + 0.014 * (i % 2)), 0.008, Color("d8d8d0"))

	## A figure, feet at p, `high` tall, facing right (1) or left (-1), in a tunic of that colour.
	## what: "helm", "hood" (its colour), "kerchief" (its colour), "gown" (to the feet), "spear"
	## (how long), "sword" (at his side), "sword_up", "shield" (its colour; "kite" for its shape),
	## "torch", "fallen" (lying where he fell), "running".
	func man(p: Vector2, high: float, facing: float, tunic: Color, what: Dictionary) -> void:
		var turn := 0.0
		if what.get("fallen", false):
			turn = -PI * 0.5 * facing
		elif what.get("running", false):
			turn = 0.22 * facing
		ci.draw_set_transform(at(p), turn, Vector2(facing, 1.0) * high * unit)
		var ink := StoryPictures.INK
		var w := StoryPictures.PEN / high
		var stride := 0.2 if what.get("running", false) else 0.09
		if what.has("spear"):
			var len := float(what.spear) / high
			ci.draw_line(Vector2(0.24, 0.0), Vector2(0.3, -len), Palette.MATERIAL_WOOD_DARK, w * 1.4, true)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(0.27, -len), Vector2(0.305, -len - 0.14), Vector2(0.33, -len)]), Palette.MATERIAL_IRON)
		if not what.get("gown", false):
			ci.draw_line(Vector2(-0.04, -0.44), Vector2(-stride, 0.0), ink, w * 2.6, true)
			ci.draw_line(Vector2(0.04, -0.44), Vector2(stride, 0.0), ink, w * 2.6, true)
		var hem := 0.02 if what.get("gown", false) else 0.38
		var body := PackedVector2Array([Vector2(-0.15, -0.8), Vector2(0.15, -0.8), Vector2(0.2, -hem), Vector2(-0.2, -hem)])
		ci.draw_colored_polygon(body, tunic)
		body.append(body[0])
		ci.draw_polyline(body, ink, w, true)
		ci.draw_line(Vector2(-0.17, -0.56), Vector2(0.17, -0.56), ink, w * 1.2, true)
		ci.draw_circle(Vector2(0.0, -0.9), 0.1, StoryPictures.SKIN)
		ci.draw_arc(Vector2(0.0, -0.9), 0.1, 0.0, TAU, 16, ink, w, true)
		if what.get("helm", false):
			var cap := PackedVector2Array()
			for i in 9:
				var a := PI + PI * i / 8.0
				cap.append(Vector2(0.0, -0.91) + Vector2(cos(a), sin(a)) * 0.115)
			ci.draw_colored_polygon(cap, Palette.MATERIAL_IRON)
			ci.draw_line(Vector2(-0.14, -0.91), Vector2(0.14, -0.91), ink, w * 1.3, true)
		for cloth: String in ["hood", "kerchief"]:
			if what.has(cloth):
				var cap := PackedVector2Array([Vector2(-0.12, -0.84), Vector2(-0.11, -0.98), Vector2(0.0, -1.03), Vector2(0.11, -0.98), Vector2(0.06, -0.92), Vector2(-0.07, -0.9)])
				ci.draw_colored_polygon(cap, what[cloth])
				cap.append(cap[0])
				ci.draw_polyline(cap, ink, w, true)
		if what.get("sword", false):
			ci.draw_line(Vector2(-0.14, -0.52), Vector2(-0.3, -0.12), Palette.MATERIAL_IRON_DARK, w * 1.8, true)
		if what.get("sword_up", false):
			ci.draw_line(Vector2(0.14, -0.7), Vector2(0.3, -0.9), ink, w * 1.6, true)
			ci.draw_line(Vector2(0.3, -0.9), Vector2(0.42, -1.4), Palette.MATERIAL_IRON, w * 2.0, true)
		if what.get("torch", false):
			ci.draw_line(Vector2(0.16, -0.66), Vector2(0.32, -1.0), Palette.MATERIAL_WOOD_DARK, w * 1.8, true)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(0.26, -1.0), Vector2(0.33, -1.24), Vector2(0.4, -1.0)]), Palette.MATERIAL_FIRE)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(0.3, -1.0), Vector2(0.33, -1.13), Vector2(0.37, -1.0)]), Palette.MATERIAL_FLAME)
		if what.has("shield"):
			var face := PackedVector2Array()
			if what.get("kite", false):
				face = PackedVector2Array([Vector2(0.02, -0.76), Vector2(0.26, -0.76), Vector2(0.27, -0.56), Vector2(0.14, -0.3), Vector2(0.01, -0.56)])
			else:
				for i in 14:
					var a := TAU * i / 14.0
					face.append(Vector2(0.15, -0.6) + Vector2(cos(a), sin(a)) * 0.14)
			ci.draw_colored_polygon(face, what.shield)
			face.append(face[0])
			ci.draw_polyline(face, ink, w, true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func fire(c: Vector2, high: float) -> void:
		fill([c + Vector2(-high * 0.4, high * 0.5), c + Vector2(-high * 0.18, -high * 0.2), c + Vector2(-high * 0.05, high * 0.1), c + Vector2(high * 0.08, -high * 0.5),
			c + Vector2(high * 0.25, 0.0), c + Vector2(high * 0.38, -high * 0.15), c + Vector2(high * 0.42, high * 0.5)], Palette.MATERIAL_FIRE, false)
		fill([c + Vector2(-high * 0.18, high * 0.5), c + Vector2(0.0, -high * 0.05), c + Vector2(high * 0.2, high * 0.5)], Palette.MATERIAL_FLAME, false)

	func smoke(c: Vector2) -> void:
		for i in 4:
			ci.draw_arc(at(c + Vector2(0.03 * i * (1.0 if i % 2 == 0 else -0.4), -0.05 * i)), (0.03 + 0.012 * i) * unit, PI * 0.2, PI * 1.5, 12, Color(StoryPictures.INK, 0.45), pen_px(1.6), true)

	## The cellar under the ground: a room with an arched roof, lit from within.
	func vault(r: Rect2, col: Color) -> void:
		var shape: Array[Vector2] = [Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y + 0.1)]
		for i in 11:
			var t := i / 10.0
			shape.append(Vector2(r.position.x + r.size.x * t, r.position.y + 0.1 - sin(t * PI) * 0.1))
		shape.append(Vector2(r.end.x, r.end.y))
		fill(shape, col)

	func glow(c: Vector2, radius: float) -> void:
		for i in 5:
			ci.draw_circle(at(c), radius * unit * (1.0 - i / 5.0), Color(Palette.MATERIAL_FLAME, 0.07))

	func candle(foot: Vector2) -> void:
		box(Rect2(foot.x - 0.008, foot.y - 0.06, 0.016, 0.06), Palette.MATERIAL_LINEN)
		fill([foot + Vector2(-0.01, -0.06), foot + Vector2(0.0, -0.1), foot + Vector2(0.01, -0.06)], Palette.MATERIAL_FLAME, false)

	func ladder(top: Vector2, foot_y: float) -> void:
		for dx: float in [0.0, 0.06]:
			line([top + Vector2(dx, 0.0), Vector2(top.x + dx, foot_y)], Palette.MATERIAL_WOOD_DARK, 2.0)
		var y := top.y + 0.04
		while y < foot_y - 0.02:
			line([Vector2(top.x, y), Vector2(top.x + 0.06, y)], Palette.MATERIAL_WOOD_DARK, 1.6)
			y += 0.045

	func barrel(foot: Vector2, high: float) -> void:
		var w := high * 0.7
		fill([foot + Vector2(-w * 0.4, 0.0), foot + Vector2(-w * 0.5, -high * 0.5), foot + Vector2(-w * 0.4, -high), foot + Vector2(w * 0.4, -high), foot + Vector2(w * 0.5, -high * 0.5), foot + Vector2(w * 0.4, 0.0)], Palette.MATERIAL_WOOD)
		for t: float in [0.25, 0.75]:
			line([foot + Vector2(-w * 0.46, -high * t), foot + Vector2(w * 0.46, -high * t)], Palette.MATERIAL_IRON_DARK, 1.5)

	## A road drawn through its points, as wide as said, a rut down each side of it.
	func road(points: Array, wide: float) -> void:
		ci.draw_polyline(pts(points), Color("c9a86a"), wide * unit, true)
		for side: float in [-0.5, 0.5]:
			var rut: Array[Vector2] = []
			for i in points.size():
				var p: Vector2 = points[i]
				var along: Vector2 = (points[mini(i + 1, points.size() - 1)] as Vector2) - (points[maxi(i - 1, 0)] as Vector2)
				rut.append(p + along.normalized().orthogonal() * wide * side)
			line(rut, Color(StoryPictures.INK, 0.7), 0.9)

	func tent(foot: Vector2, high: float, col: Color) -> void:
		fill([foot + Vector2(-high * 0.6, 0.0), foot + Vector2(0.0, -high), foot + Vector2(high * 0.6, 0.0)], col)
		fill([foot + Vector2(-high * 0.12, 0.0), foot + Vector2(0.0, -high * 0.55), foot + Vector2(high * 0.12, 0.0)], StoryPictures.NIGHT, false)

	## A two-wheeled cart, loaded with sacks and timber.
	func cart(c: Vector2, wide: float) -> void:
		box(Rect2(c.x - wide * 0.5, c.y - wide * 0.34, wide, wide * 0.2), Palette.MATERIAL_WOOD)
		for i in 3:
			disc(Vector2(c.x - wide * 0.28 + i * wide * 0.25, c.y - wide * 0.42), wide * 0.13, Palette.MATERIAL_LINEN)
		line([Vector2(c.x - wide * 0.45, c.y - wide * 0.52), Vector2(c.x + wide * 0.5, c.y - wide * 0.6)], Palette.MATERIAL_WOOD_DARK, 2.4)
		line([Vector2(c.x + wide * 0.5, c.y - wide * 0.22), Vector2(c.x + wide * 0.9, c.y - wide * 0.3)], Palette.MATERIAL_WOOD_DARK, 1.8)
		disc(Vector2(c.x - wide * 0.1, c.y - wide * 0.08), wide * 0.16, Palette.MATERIAL_WOOD_LIGHT)
		for i in 4:
			var a := PI * i / 4.0
			var spoke := Vector2(cos(a), sin(a)) * wide * 0.16
			line([Vector2(c.x - wide * 0.1, c.y - wide * 0.08) - spoke, Vector2(c.x - wide * 0.1, c.y - wide * 0.08) + spoke], StoryPictures.INK, 0.8)

	## The way south: an arrow down the leaf with an S at its point.
	func arrow_south(c: Vector2, high: float) -> void:
		line([c - Vector2(0, high * 0.5), c + Vector2(0, high * 0.35)], Palette.RUBRIC, 2.0)
		fill([c + Vector2(-high * 0.14, high * 0.25), c + Vector2(0, high * 0.55), c + Vector2(high * 0.14, high * 0.25)], Palette.RUBRIC, false)
		words("S", c + Vector2(0, high * 0.9), high * 0.36, Palette.RUBRIC)

	## A square of colour, illuminated: ruled round in ink and in gilt.
	func swatch(corner: Vector2, side: float, col: Color) -> void:
		box(Rect2(corner.x - 0.008, corner.y - 0.008, side + 0.016, side + 0.016), Palette.GILT.darkened(0.2))
		box(Rect2(corner.x, corner.y, side, side), col)
