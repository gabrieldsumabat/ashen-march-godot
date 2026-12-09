class_name StoryPictures
extends RefCounted
## The story's pictures, each a window of stained glass (the user, 2026-12-07: "make it out of
## stained glass and way higher def"): every shape a pane of coloured glass, lit from behind so it
## is brightest at its middle, set in black lead; the sky and the ground leaded into quarries and
## blocks of their own; faces, folds and timbers painted on the glass in thin dark lines; names on
## scrolls of pale glass; a border of jewels round it and a stone arch over it. One to a page of
## the first day's telling (Prologue.PAGES "picture"):
##   hired    Dunmere pays the Grey Company: the town, a purse changing hands, the Company's file
##   duke     the Duke's host, a wood of spears under his banners, rolls over the Company's few
##   cellar   the alehouse burning above by night, and under the ground the cellar: Maud's people
##            in the light of a candle, and you coming down the ladder
##   road     the road south out of the ruins, past the Duke's pickets, a cart on it, home under the sun
##   colours  what each colour of the game says, a roundel each
## Everything is placed in units of the picture's height (x from 0 to WIDE, y from 0 down to 1).

const WIDE := 16.0 / 9.0
const KINDS: Array[String] = ["hired", "duke", "cellar", "road", "colours"]
const LEAD := Color("120f0d")
const LEAD_WIDE := 0.0062       # the lead between panes, of the picture's height
const PAINT := Color(0.07, 0.05, 0.04, 0.8)   # what is painted on the glass
const STONE := Color("3a352f")
const STONE_LIT := Color("5a534a")
const BORDER := 0.05            # how wide the border of jewels is
const SPRING := 0.36            # where the arch springs from, down each side
const GROUND := 0.8
const IVORY := Color("efe6c8")
const RUBY := Color("b3202a")
const SAPPHIRE := Color("2a56b0")
const EMERALD := Color("2f8a4a")
const AMBER := Color("e0a030")
const GOLD := Color("f2c84a")
const GREY := Color("8a94a0")
const STEEL := Color("b8c0c8")
const FLESH := Color("f0c8a0")
const LEATHER := Color("6a4426")
const TIMBER := Color("5a3a20")
const DAUB := Color("e8dcb4")
const THATCH := Color("c9a044")
const SLATE := Color("5a6480")
const HOSE := Color("4a5a78")
## What each colour says of a thing you might do, on the colours page.
const COLOURS := [
	[Palette.GOOD, "Green", "you can"],
	[Palette.WARN, "Amber", "you can, at a cost"],
	[Palette.BAD, "Red", "you can't"],
	[Palette.GOLD, "Gold", "the story wants it"],
	[Palette.COLD, "Blue", "not open to you yet"],
]


static func has(kind: String) -> bool:
	return KINDS.has(kind) or WarWindows.has(kind)


## Draws the window of that kind into r on ci (a Control, for its font).
static func draw(ci: Control, kind: String, r: Rect2) -> void:
	var q := Glazier.new(ci, r)
	match kind:
		"hired":
			_hired(q)
		"duke":
			_duke(q)
		"cellar":
			_cellar(q)
		"road":
			_road(q)
		"colours":
			_colours(q)
		_:
			WarWindows.draw(q, kind)   # the holy war's (ui/raid/war_windows.gd)
	q.frame()


static func _hired(q: Glazier) -> void:
	q.quarries(0.0, GROUND, Color("8fc0e8"), Color("d8ecf4"))
	q.sun(Vector2(0.52, 0.3), 0.085, 14, GOLD, Color("f8e08a"))
	q.land(GROUND, EMERALD.lightened(0.15), Color("7ab04a"))
	q.church(Vector2(0.24, GROUND), 0.5)
	q.house(Vector2(0.12, GROUND), 0.22, false)
	q.house(Vector2(0.5, GROUND), 0.27, false)
	q.house(Vector2(0.68, GROUND), 0.3, false)
	q.scroll("Dunmere", Vector2(0.72, 0.36), 0.05)
	q.man(Vector2(0.94, GROUND), 0.3, 1.0, Color("9a6a3a"), {"hood": EMERALD, "arm": "give"})
	q.man(Vector2(1.1, GROUND), 0.32, -1.0, GREY, {"helm": true, "sword": true, "arm": "give", "cloak": GREY.darkened(0.3)})
	q.purse(Vector2(1.02, GROUND - 0.2))
	q.banner(Vector2(1.64, GROUND), 0.56, GREY, IVORY, "chevron")
	for i in 5:
		q.man(Vector2(1.24 + i * 0.085, GROUND), 0.31, -1.0, GREY.darkened(0.08 * (i % 2)), {"helm": true, "spear": 1.55, "shield": STEEL, "device": GREY.darkened(0.4)})
	q.scroll("the Grey Company", Vector2(1.3, 0.3), 0.05)


static func _duke(q: Glazier) -> void:
	q.quarries(0.0, GROUND, Color("e86a3a"), Color("f4b060"))
	q.land(GROUND, Color("8a7a3a"), Color("b09a4a"))
	q.banner(Vector2(0.34, GROUND), 0.66, RUBY, GOLD, "crown")
	q.banner(Vector2(0.66, GROUND), 0.6, GOLD, RUBY, "pale")
	for i in 16:
		q.spear(Vector2(0.1 + i * 0.045, GROUND - 0.28), 0.2 + 0.03 * ((i * 5) % 4))
	for i in 9:
		q.helm_only(Vector2(0.12 + i * 0.075, GROUND - 0.27), 0.3)
	for i in 8:
		var red := i % 2 == 0
		q.man(Vector2(0.14 + i * 0.09, GROUND), 0.32, 1.0, RUBY if red else AMBER, {"helm": true, "spear": 1.5 + 0.08 * ((i * 3) % 3), "shield": GOLD if red else RUBY, "device": RUBY if red else GOLD, "kite": true})
	q.scroll("the Duke's host", Vector2(1.3, 0.3), 0.05)
	q.man(Vector2(1.06, GROUND), 0.31, -1.0, GREY, {"helm": true, "arm": "up", "sword_up": true, "shield": STEEL, "device": GREY.darkened(0.4)})
	q.man(Vector2(1.34, GROUND + 0.035), 0.3, 1.0, GREY.darkened(0.1), {"fallen": true, "helm": true})
	q.man(Vector2(1.2, GROUND + 0.075), 0.3, -1.0, GREY, {"fallen": true})
	q.broken_banner(Vector2(1.44, GROUND + 0.01), GREY)
	q.man(Vector2(1.6, GROUND), 0.3, 1.0, GREY, {"running": true, "arm": "give"})


static func _cellar(q: Glazier) -> void:
	var top := 0.47
	q.quarries(0.0, top, Color("1e2a5a"), Color("3a4a8a"))
	for star: Array in [[0.3, 0.2], [0.44, 0.33], [1.2, 0.22], [1.46, 0.3], [1.05, 0.34], [0.2, 0.36], [1.58, 0.2]]:
		q.star(Vector2(star[0], star[1]), 0.012)
	q.masonry(Rect2(0.0, top, WIDE, 1.0 - top), Color("6a4a30"), Color("4a3422"))
	q.house(Vector2(0.74, top), 0.33, true)
	q.fire(Vector2(0.7, top - 0.26), 0.2)
	q.fire(Vector2(0.9, top - 0.24), 0.14)
	q.scroll("the alehouse", Vector2(0.34, 0.38), 0.045)
	q.man(Vector2(1.2, top), 0.23, -1.0, RUBY, {"helm": true, "arm": "up", "torch": true, "shield": GOLD, "device": RUBY, "kite": true})
	q.man(Vector2(1.36, top), 0.23, -1.0, AMBER, {"helm": true, "spear": 1.4})
	var room := Rect2(0.52, top + 0.1, 0.92, 0.36)
	var candle := Vector2(room.position.x + 0.52, room.end.y - 0.06)
	q.vault(room, candle, Color("f4d070"), Color("c8862a"))
	q.ladder(Vector2(room.position.x + 0.07, top - 0.01), room.end.y)
	q.man(Vector2(room.position.x + 0.2, room.end.y - 0.06), 0.24, 1.0, GREY, {"helm": true, "sword": true, "cloak": GREY.darkened(0.3)})
	q.barrel(Vector2(room.end.x - 0.09, room.end.y), 0.12)
	q.barrel(Vector2(room.end.x - 0.2, room.end.y), 0.1)
	q.man(Vector2(room.position.x + 0.38, room.end.y), 0.23, 1.0, Color("a0452f"), {"kerchief": IVORY, "gown": true, "arm": "give"})
	q.candle(Vector2(candle.x, room.end.y))
	q.man(Vector2(room.position.x + 0.64, room.end.y), 0.17, -1.0, EMERALD, {"hood": Color("8a7a3a")})
	q.man(Vector2(room.position.x + 0.74, room.end.y), 0.21, -1.0, Color("9a6a3a"), {"arm": "give"})
	q.man(Vector2(room.position.x + 0.29, room.end.y), 0.14, 1.0, SAPPHIRE.lightened(0.2), {})
	q.scroll("the cellar", Vector2(0.3, room.position.y + 0.2), 0.045)


static func _road(q: Glazier) -> void:
	var sky := 0.36
	q.quarries(0.0, sky, Color("f0b848"), Color("f8e08a"))
	q.sun(Vector2(1.44, sky), 0.12, 18, GOLD, Color("f08a2a"))
	q.fields(sky)
	q.hill(Vector2(0.62, sky), 0.5, 0.1, EMERALD)
	q.hill(Vector2(1.08, sky), 0.4, 0.07, EMERALD.lightened(0.12))
	var way: Array[Vector2] = [Vector2(0.24, 0.47), Vector2(0.46, 0.55), Vector2(0.58, 0.7), Vector2(0.86, 0.8), Vector2(1.14, 0.7), Vector2(1.3, 0.52), Vector2(1.42, 0.4)]
	q.road(way, 0.055)
	q.house(Vector2(0.1, 0.5), 0.2, true)
	q.house(Vector2(0.27, 0.46), 0.16, true)
	q.fire(Vector2(0.2, 0.3), 0.08)
	q.scroll("Dunmere", Vector2(0.26, 0.6), 0.042)
	q.tent(Vector2(0.98, 0.57), 0.14, RUBY, GOLD)
	q.tent(Vector2(1.12, 0.55), 0.11, GOLD, RUBY)
	q.banner(Vector2(0.88, 0.57), 0.26, RUBY, GOLD, "crown")
	q.man(Vector2(0.8, 0.62), 0.14, -1.0, RUBY, {"helm": true, "spear": 1.5})
	q.scroll("the Duke's pickets", Vector2(1.36, 0.63), 0.04)
	q.man(Vector2(0.5, 0.82), 0.13, 1.0, EMERALD, {})
	q.man(Vector2(0.59, 0.85), 0.17, 1.0, Color("a0452f"), {"kerchief": IVORY, "gown": true})
	q.cart(Vector2(0.76, 0.88), 0.22)
	q.man(Vector2(0.96, 0.9), 0.19, 1.0, GREY, {"helm": true, "sword": true, "cloak": GREY.darkened(0.3)})
	q.scroll("home", Vector2(1.44, 0.185), 0.05)
	q.arrow_south(Vector2(1.6, 0.8), 0.13)


static func _colours(q: Glazier) -> void:
	q.quarries(0.0, 1.0, Color("c8b890"), Color("e8dcb4"))
	var y := 0.2
	for c: Array in COLOURS:
		q.roundel(Vector2(0.46, y), 0.058, c[0])
		q.scroll("%s:  %s" % [c[1], c[2]], Vector2(1.02, y + 0.012), 0.05, 0.74)
		y += 0.148


## The glazier: every pane the windows are made of, placed in units of the picture's height.
class Glazier:
	extends RefCounted

	var ci: Control
	var rect: Rect2
	var unit := 1.0
	var origin := Vector2.ZERO

	func _init(on: Control, r: Rect2) -> void:
		ci = on
		rect = r
		unit = minf(r.size.y, r.size.x / StoryPictures.WIDE)
		origin = r.position + (r.size - Vector2(StoryPictures.WIDE, 1.0) * unit) * 0.5
		ci.draw_rect(r, StoryPictures.LEAD)

	func at(p: Vector2) -> Vector2:
		return origin + p * unit

	func pts(points: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p: Vector2 in points:
			out.append(at(p))
		return out

	func px(of_height: float) -> float:
		return maxf(1.0, of_height * unit)

	## A number from 0 to 1 that is always the same for the same two numbers: what makes one pane
	## a little unlike its neighbour.
	static func chance(a: float, b: float) -> float:
		return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)

	# -------------------------------------------------------------- glass, lead and paint

	## A pane of glass: lit from behind, so brightest at its middle and deeper at its edge, no two
	## corners quite alike; set in lead (lead: times the usual width, 0 for none). The shape must
	## be seen whole from its own middle (a fan is drawn from there).
	func glass(points: Array, col: Color, lead := 1.0, lit := 0.3) -> void:
		var poly := pts(points)
		var mid := Vector2.ZERO
		for p in poly:
			mid += p
		mid /= poly.size()
		var bright := col.lightened(lit)
		var n := poly.size()
		for i in n:
			var a := poly[i]
			var b := poly[(i + 1) % n]
			var deep_a := col.darkened(0.06 + 0.22 * chance(a.x, a.y))
			var deep_b := col.darkened(0.06 + 0.22 * chance(b.x, b.y))
			ci.draw_polygon(PackedVector2Array([mid, a, b]), PackedColorArray([bright, deep_a, deep_b]))
		if lead > 0.0:
			leaded(points, lead)

	## The lead round a shape, closed.
	func leaded(points: Array, times := 1.0) -> void:
		var poly := pts(points)
		poly.append(poly[0])
		ci.draw_polyline(poly, StoryPictures.LEAD, px(StoryPictures.LEAD_WIDE * times), true)

	## A line of lead, not closed.
	func came(points: Array, times := 1.0) -> void:
		ci.draw_polyline(pts(points), StoryPictures.LEAD, px(StoryPictures.LEAD_WIDE * times), true)

	## What is painted on the glass: a thin dark line.
	func paint(points: Array, times := 1.0) -> void:
		ci.draw_polyline(pts(points), StoryPictures.PAINT, px(0.0024 * times), true)

	func dot(c: Vector2, radius: float) -> void:
		ci.draw_circle(at(c), radius * unit, StoryPictures.PAINT)

	static func circle(c: Vector2, radius: float, count := 20, from := 0.0, to := TAU) -> Array[Vector2]:
		var out: Array[Vector2] = []
		for i in count:
			var a := from + (to - from) * i / float(count if to - from >= TAU - 0.001 else count - 1)
			out.append(c + Vector2(cos(a), sin(a)) * radius)
		return out

	func roundel_pane(c: Vector2, radius: float, col: Color, lead := 1.0, lit := 0.3) -> void:
		glass(circle(c, radius), col, lead, lit)

	func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color, lead := 1.0, lit := 0.3) -> void:
		glass([a, b, c, d], col, lead, lit)

	func box(r: Rect2, col: Color, lead := 1.0, lit := 0.3) -> void:
		quad(r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), col, lead, lit)

	# -------------------------------------------------------------- the ground of a window

	## The sky, leaded into diamond quarries from one height down to another, each a little its own
	## colour between two.
	func quarries(from_y: float, to_y: float, deep: Color, pale: Color, size := 0.085) -> void:
		var half := Vector2(size * 0.62, size * 0.5)
		var rows := int(ceil((to_y - from_y) / half.y)) + 2
		var cols := int(ceil(StoryPictures.WIDE / half.x)) + 2
		for j in rows:
			for i in cols:
				if (i + j) % 2 != 0:
					continue
				var c := Vector2(i * half.x, from_y + j * half.y - half.y)
				var tint := deep.lerp(pale, chance(i, j))
				if c.y - half.y >= to_y:
					continue
				if c.y >= to_y:   # cut off by what lies under the sky: only its top corner is left
					var share := (to_y - (c.y - half.y)) / half.y
					glass([c + Vector2(0, -half.y), Vector2(c.x + half.x * share, to_y), Vector2(c.x - half.x * share, to_y)], tint, 0.42, 0.22)
					continue
				var bottom := minf(c.y + half.y, to_y)
				var cut := (bottom - c.y) / half.y
				glass([c + Vector2(0, -half.y), c + Vector2(half.x, 0), Vector2(c.x + half.x * (1.0 - cut), bottom), Vector2(c.x - half.x * (1.0 - cut), bottom), c + Vector2(-half.x, 0)] if cut < 1.0
					else [c + Vector2(0, -half.y), c + Vector2(half.x, 0), Vector2(c.x, bottom), c + Vector2(-half.x, 0)], tint, 0.42, 0.22)

	## The land from a height down: two courses of panes, their joints not in line.
	func land(y: float, deep: Color, pale: Color) -> void:
		var course := (1.0 - y) / 2.0
		for j in 2:
			var x := -0.05 - 0.07 * j
			var i := 0
			while x < StoryPictures.WIDE:
				var w := 0.16 + 0.1 * chance(i, j + 3.0)
				box(Rect2(x, y + j * course, w, course), deep.lerp(pale, chance(i + 7.0, j)), 0.6, 0.2)
				x += w
				i += 1
		came([Vector2(0, y), Vector2(StoryPictures.WIDE, y)], 1.2)

	## Coursed stone or packed earth: blocks in rows, each row's joints off the last's.
	func masonry(r: Rect2, deep: Color, pale: Color, course := 0.075) -> void:
		var j := 0
		var y := r.position.y
		while y < r.end.y - 0.001:
			var x := r.position.x - 0.1 * chance(j, 1.0)
			var i := 0
			while x < r.end.x:
				var w := 0.14 + 0.1 * chance(i, j)
				box(Rect2(x, y, w, minf(course, r.end.y - y)), deep.lerp(pale, chance(i + 3.0, j + 5.0)), 0.55, 0.16)
				x += w
				i += 1
			y += course
			j += 1
		came([r.position, Vector2(r.end.x, r.position.y)], 1.2)

	## Fields from a height down to the foot of the window: a patchwork of strips in greens and golds.
	func fields(y: float) -> void:
		var tints := [Color("6aa84a"), Color("9ab84a"), Color("c8b04a"), Color("4a9a5a"), Color("8ac06a")]
		var rows := 4
		var course := (1.0 - y) / rows
		for j in rows:
			var x := -0.1 * chance(j, 2.0) - 0.05
			var i := 0
			while x < StoryPictures.WIDE:
				var w := 0.2 + 0.16 * chance(i, j + 9.0)
				var lean := 0.05 * (chance(i, j) - 0.5)
				var tint: Color = tints[int(chance(i + 1.0, j + 4.0) * tints.size()) % tints.size()]
				quad(Vector2(x, y + j * course), Vector2(x + w, y + j * course), Vector2(x + w + lean, y + (j + 1) * course), Vector2(x + lean, y + (j + 1) * course), tint, 0.5, 0.2)
				x += w
				i += 1
		came([Vector2(0, y), Vector2(StoryPictures.WIDE, y)], 1.2)

	func hill(foot: Vector2, wide: float, high: float, col: Color) -> void:
		var ridge: Array[Vector2] = []
		for i in 15:
			var t := i / 14.0
			ridge.append(Vector2(foot.x + (t - 0.5) * wide, foot.y - sin(t * PI) * high))
		glass(ridge, col, 0.9)

	## The sun: a disc of gold, and round it rays of glass, one colour and the other by turns.
	func sun(c: Vector2, radius: float, rays: int, core: Color, other: Color) -> void:
		for i in rays:
			var a := TAU * i / rays
			var b := TAU * (i + 1) / rays
			var out := radius * (1.9 if i % 2 == 0 else 1.55)
			glass([c + Vector2(cos(a), sin(a)) * radius, c + Vector2(cos((a + b) * 0.5), sin((a + b) * 0.5)) * out, c + Vector2(cos(b), sin(b)) * radius], core if i % 2 == 0 else other, 0.6, 0.35)
		roundel_pane(c, radius, core, 1.0, 0.45)

	func star(c: Vector2, radius: float) -> void:
		glass([c + Vector2(0, -radius), c + Vector2(radius * 0.3, -radius * 0.3), c + Vector2(radius, 0), c + Vector2(radius * 0.3, radius * 0.3),
			c + Vector2(0, radius), c + Vector2(-radius * 0.3, radius * 0.3), c + Vector2(-radius, 0), c + Vector2(-radius * 0.3, -radius * 0.3)], StoryPictures.GOLD, 0.35, 0.5)

	# -------------------------------------------------------------- things

	## A house of timber and daub under thatch, the middle of its foot at p; burnt: its roof gone
	## to black rafters, its daub smoked.
	func house(p: Vector2, high: float, burnt: bool) -> void:
		var w := high * 0.95
		var wall := high * 0.55
		var x := p.x - w * 0.5
		var daub := StoryPictures.DAUB.darkened(0.4) if burnt else StoryPictures.DAUB
		for i in 3:
			box(Rect2(x + w * i / 3.0, p.y - wall, w / 3.0, wall), daub.darkened(0.05 * i), 0.0, 0.25)
		for i in 4:
			var u := x + w * i / 3.0
			came([Vector2(u, p.y), Vector2(u, p.y - wall)], 0.9)
		came([Vector2(x, p.y - wall), Vector2(x + w / 3.0, p.y)], 0.7)
		came([Vector2(x + w, p.y - wall), Vector2(x + w * 2.0 / 3.0, p.y)], 0.7)
		came([Vector2(x, p.y - wall), Vector2(x + w, p.y - wall)], 0.9)
		box(Rect2(x + w * 0.4, p.y - wall * 0.6, w * 0.2, wall * 0.6), StoryPictures.TIMBER, 0.8, 0.15)
		box(Rect2(x + w * 0.08, p.y - wall * 0.8, w * 0.17, wall * 0.3), StoryPictures.LEAD.lightened(0.1) if burnt else StoryPictures.GOLD, 0.6, 0.4)
		var peak := Vector2(p.x, p.y - high)
		if burnt:
			for i in 6:
				came([Vector2(x - w * 0.06 + w * 1.12 * i / 5.0, p.y - wall), peak], 0.8)
			return
		var eave_l := Vector2(x - w * 0.09, p.y - wall)
		var eave_r := Vector2(x + w * 1.09, p.y - wall)
		var under := Vector2(p.x, p.y - wall)
		glass([eave_l, peak, under], StoryPictures.THATCH, 0.9)
		glass([under, peak, eave_r], StoryPictures.THATCH.darkened(0.12), 0.9)
		for i in 3:
			var t := (i + 1) / 4.0
			paint([eave_l.lerp(peak, t), under.lerp(peak, t), eave_r.lerp(peak, t)], 0.8)

	func church(p: Vector2, high: float) -> void:
		var w := high * 0.3
		var nave := Rect2(p.x + w * 0.5, p.y - high * 0.42, high * 0.52, high * 0.42)
		box(nave, Color("d0c8b4"), 0.9, 0.2)
		glass([nave.position, Vector2(nave.position.x + nave.size.x * 0.5, nave.position.y - high * 0.2), Vector2(nave.end.x, nave.position.y)], StoryPictures.SLATE, 0.9)
		for i in 2:
			var c := Vector2(nave.position.x + nave.size.x * (0.3 + 0.4 * i), nave.position.y + nave.size.y * 0.5)
			glass([c + Vector2(-0.016, 0.05), c + Vector2(-0.016, -0.02), c + Vector2(0, -0.05), c + Vector2(0.016, -0.02), c + Vector2(0.016, 0.05)], StoryPictures.SAPPHIRE, 0.6, 0.45)
		var tower := Rect2(p.x - w * 0.5, p.y - high * 0.7, w, high * 0.7)
		box(Rect2(tower.position.x, tower.position.y, w, tower.size.y * 0.5), Color("dcd4c0"), 0.9, 0.2)
		box(Rect2(tower.position.x, tower.position.y + tower.size.y * 0.5, w, tower.size.y * 0.5), Color("c8c0aa"), 0.9, 0.2)
		glass([Vector2(tower.position.x - w * 0.1, tower.position.y), Vector2(p.x, p.y - high), Vector2(tower.end.x + w * 0.1, tower.position.y)], StoryPictures.SLATE.darkened(0.1), 0.9)
		roundel_pane(Vector2(p.x, tower.position.y + tower.size.y * 0.25), w * 0.26, StoryPictures.RUBY, 0.7, 0.45)
		box(Rect2(p.x - w * 0.18, p.y - high * 0.2, w * 0.36, high * 0.2), StoryPictures.TIMBER, 0.8, 0.15)
		came([Vector2(p.x, p.y - high), Vector2(p.x, p.y - high * 1.14)], 0.9)
		came([Vector2(p.x - w * 0.2, p.y - high * 1.07), Vector2(p.x + w * 0.2, p.y - high * 1.07)], 0.9)

	## A banner on its pole, the pole's foot at p: a field, and on it a device in another colour
	## ("chevron", "crown" or "pale").
	func banner(p: Vector2, high: float, field: Color, device: Color, kind: String) -> void:
		came([p, p - Vector2(0, high)], 1.3)
		var top := p - Vector2(0, high)
		var w := high * 0.36
		var h := high * 0.3
		glass([top, top + Vector2(w * 0.5, 0), top + Vector2(w * 0.5, h), top + Vector2(0, h)], field, 0.0)
		glass([top + Vector2(w * 0.5, 0), top + Vector2(w, 0), top + Vector2(w * 0.8, h * 0.5), top + Vector2(w * 0.5, h * 0.5)], field.darkened(0.08), 0.0)
		glass([top + Vector2(w * 0.5, h * 0.5), top + Vector2(w * 0.8, h * 0.5), top + Vector2(w, h), top + Vector2(w * 0.5, h)], field.darkened(0.14), 0.0)
		leaded([top, top + Vector2(w, 0), top + Vector2(w * 0.8, h * 0.5), top + Vector2(w, h), top + Vector2(0, h)])
		var c := top + Vector2(w * 0.4, h * 0.5)
		match kind:
			"chevron":
				glass([c + Vector2(-w * 0.26, h * 0.26), c + Vector2(-w * 0.16, h * 0.26), c + Vector2(0, -h * 0.02), c + Vector2(0, -h * 0.24)], device, 0.5, 0.2)
				glass([c + Vector2(w * 0.26, h * 0.26), c + Vector2(w * 0.16, h * 0.26), c + Vector2(0, -h * 0.02), c + Vector2(0, -h * 0.24)], device, 0.5, 0.2)
			"crown":
				box(Rect2(c.x - w * 0.24, c.y + h * 0.04, w * 0.48, h * 0.2), device, 0.5)
				for i in 3:
					var foot := c.x - w * 0.24 + w * 0.16 * i
					glass([Vector2(foot, c.y + h * 0.04), Vector2(foot + w * 0.08, c.y - h * 0.26), Vector2(foot + w * 0.16, c.y + h * 0.04)], device, 0.5)
			"pale":
				box(Rect2(c.x - w * 0.1, top.y, w * 0.2, h), device, 0.5)

	func broken_banner(p: Vector2, field: Color) -> void:
		came([p, p + Vector2(0.03, -0.15)], 1.3)
		came([p + Vector2(0.05, 0.0), p + Vector2(0.22, -0.02)], 1.3)
		glass([p + Vector2(0.11, -0.014), p + Vector2(0.22, -0.02), p + Vector2(0.25, 0.035), p + Vector2(0.18, 0.02), p + Vector2(0.13, 0.045)], field, 0.8)

	## A purse and the silver falling from it.
	func purse(c: Vector2) -> void:
		glass([c + Vector2(-0.024, 0.0), c + Vector2(-0.012, -0.034), c + Vector2(0.012, -0.034), c + Vector2(0.024, 0.0), c + Vector2(0.0, 0.018)], StoryPictures.LEATHER, 0.6)
		for i in 3:
			roundel_pane(c + Vector2(-0.018 + i * 0.018, 0.044 + 0.016 * (i % 2)), 0.0095, Color("e8e8e0"), 0.4, 0.5)

	## A spear standing on its own (a rank behind): its shaft from p up, and its head.
	func spear(p: Vector2, high: float) -> void:
		came([p, p - Vector2(0, high)], 0.7)
		glass([p + Vector2(-0.008, -high), p + Vector2(0, -high - 0.04), p + Vector2(0.008, -high)], StoryPictures.STEEL, 0.35, 0.4)

	## A man of a rank behind: his helm and face over the heads of the rank before him.
	func helm_only(p: Vector2, high: float) -> void:
		roundel_pane(p + Vector2(0, -high * 0.02), high * 0.1, StoryPictures.FLESH.darkened(0.15), 0.6)
		glass(circle(p + Vector2(0, -high * 0.03), high * 0.12, 9, PI, TAU), StoryPictures.STEEL.darkened(0.15), 0.6)

	## A figure, feet at p, `high` tall, facing right (1) or left (-1), in a tunic of that colour.
	## what: "helm", "hood" (its colour), "kerchief" (its colour), "gown" (to the feet), "cloak" (its
	## colour), "spear" (how long, in his own heights), "sword" (at his side), "sword_up", "shield"
	## (its colour) with "device" (the other colour on it) and "kite" (its shape), "torch", "arm"
	## ("give": held out; "up": raised), "fallen" (lying where he fell), "running".
	func man(p: Vector2, high: float, facing: float, tunic: Color, what: Dictionary) -> void:
		var turn := 0.0
		if what.get("fallen", false):
			turn = -PI * 0.5 * facing
		elif what.get("running", false):
			turn = 0.2 * facing
		var f := func(x: float, y: float) -> Vector2: return p + Vector2(x * facing, y).rotated(turn) * high
		var stride := 0.17 if what.get("running", false) else 0.0
		var sleeve := tunic.darkened(0.14)
		if what.has("spear"):
			var len := float(what.spear)
			came([f.call(0.27, 0.0), f.call(0.3, -len)], 0.75)
			glass([f.call(0.27, -len), f.call(0.3, -len - 0.15), f.call(0.33, -len)], StoryPictures.STEEL, 0.4, 0.4)
		if what.has("cloak"):
			glass([f.call(-0.15, -0.84), f.call(-0.05, -0.84), f.call(-0.2, -0.2), f.call(-0.32, -0.26)], what.cloak, 0.8)
		glass([f.call(-0.16, -0.84), f.call(-0.25, -0.79), f.call(-0.27, -0.5), f.call(-0.18, -0.5)], sleeve, 0.7)   # the arm behind
		if what.get("gown", false):
			glass([f.call(-0.17, -0.6), f.call(0.17, -0.6), f.call(0.25, -0.02), f.call(-0.25, -0.02)], tunic.darkened(0.06), 0.9)
			paint([f.call(-0.06, -0.56), f.call(-0.1, -0.06)])
			paint([f.call(0.07, -0.56), f.call(0.12, -0.06)])
		else:
			for side: float in [-1.0, 1.0]:
				var out := 0.075 * side + stride * side
				glass([f.call(0.075 * side - 0.055, -0.4), f.call(0.075 * side + 0.055, -0.4), f.call(out + 0.045, -0.08), f.call(out - 0.045, -0.08)], StoryPictures.HOSE.darkened(0.1 if side < 0.0 else 0.0), 0.7)
				glass([f.call(out - 0.05, -0.08), f.call(out + 0.05, -0.08), f.call(out + 0.11, 0.0), f.call(out - 0.05, 0.0)], StoryPictures.LEATHER.darkened(0.2), 0.6, 0.15)
			glass([f.call(-0.17, -0.6), f.call(0.17, -0.6), f.call(0.22, -0.36), f.call(-0.22, -0.36)], tunic.darkened(0.06), 0.9)
			paint([f.call(-0.05, -0.57), f.call(-0.07, -0.38)])
			paint([f.call(0.06, -0.57), f.call(0.09, -0.38)])
		glass([f.call(-0.16, -0.84), f.call(0.16, -0.84), f.call(0.17, -0.6), f.call(-0.17, -0.6)], tunic, 0.9)
		glass([f.call(-0.175, -0.63), f.call(0.175, -0.63), f.call(0.175, -0.58), f.call(-0.175, -0.58)], StoryPictures.LEATHER, 0.5, 0.15)
		if what.get("sword", false):
			glass([f.call(-0.16, -0.6), f.call(-0.12, -0.58), f.call(-0.3, -0.1), f.call(-0.34, -0.13)], StoryPictures.LEATHER.darkened(0.3), 0.5, 0.15)
		_head(f, what)
		var hand: Vector2
		match str(what.get("arm", "down")):
			"give":
				glass([f.call(0.15, -0.84), f.call(0.2, -0.76), f.call(0.37, -0.62), f.call(0.32, -0.55), f.call(0.13, -0.68)], sleeve.lightened(0.1), 0.7)
				hand = f.call(0.37, -0.57)
			"up":
				glass([f.call(0.1, -0.84), f.call(0.17, -0.86), f.call(0.36, -1.02), f.call(0.3, -1.08), f.call(0.12, -0.74)], sleeve.lightened(0.1), 0.7)
				hand = f.call(0.35, -1.07)
			_:
				glass([f.call(0.16, -0.84), f.call(0.25, -0.79), f.call(0.26, -0.5), f.call(0.17, -0.5)], sleeve.lightened(0.1), 0.7)
				hand = f.call(0.215, -0.47)
		roundel_pane(hand, 0.04 * high, StoryPictures.FLESH, 0.45)
		if what.get("sword_up", false):
			var grip: Vector2 = f.call(0.35, -1.07)
			var tip: Vector2 = f.call(0.52, -1.62)
			var side := (tip - grip).normalized().orthogonal() * 0.022 * high
			glass([grip - side, grip + side, tip], StoryPictures.STEEL, 0.5, 0.45)
			came([grip - side * 3.0, grip + side * 3.0], 0.9)
		if what.get("torch", false):
			came([f.call(0.35, -1.0), f.call(0.4, -1.28)], 1.1)
			fire(f.call(0.41, -1.42), 0.2 * high)
		if what.has("shield"):
			var device: Color = what.get("device", what.shield)
			if what.get("kite", false):
				glass([f.call(0.04, -0.8), f.call(0.165, -0.8), f.call(0.165, -0.3), f.call(0.03, -0.56)], what.shield, 0.0)
				glass([f.call(0.165, -0.8), f.call(0.29, -0.8), f.call(0.3, -0.56), f.call(0.165, -0.3)], device, 0.0)
				leaded([f.call(0.04, -0.8), f.call(0.29, -0.8), f.call(0.3, -0.56), f.call(0.165, -0.3), f.call(0.03, -0.56)], 0.9)
				came([f.call(0.165, -0.8), f.call(0.165, -0.3)], 0.5)
			else:
				roundel_pane(f.call(0.17, -0.58), 0.16 * high, what.shield, 0.9, 0.4)
				roundel_pane(f.call(0.17, -0.58), 0.055 * high, device, 0.5)

	func _head(f: Callable, what: Dictionary) -> void:
		var c: Vector2 = f.call(0.0, -0.93)
		var r: float = c.distance_to(f.call(0.1, -0.93))
		if what.get("helm", false):
			roundel_pane(c, r * 1.18, StoryPictures.STEEL.darkened(0.3), 0.6)   # the mail about his face
		roundel_pane(c, r, StoryPictures.FLESH, 0.7, 0.25)
		dot(f.call(0.045, -0.945), r * 0.11)
		paint([f.call(0.085, -0.93), f.call(0.1, -0.9), f.call(0.075, -0.895)], 0.8)
		paint([f.call(0.03, -0.875), f.call(0.07, -0.872)], 0.8)
		if what.get("helm", false):
			glass([f.call(-0.105, -0.95), f.call(-0.09, -1.02), f.call(0.0, -1.06), f.call(0.09, -1.02), f.call(0.105, -0.95)], StoryPictures.STEEL, 0.7, 0.4)
			glass([f.call(-0.16, -0.95), f.call(0.16, -0.95), f.call(0.17, -0.925), f.call(-0.17, -0.925)], StoryPictures.STEEL.darkened(0.12), 0.6, 0.3)
		elif what.has("hood"):
			glass([f.call(-0.115, -0.84), f.call(-0.12, -0.97), f.call(-0.05, -1.05), f.call(0.05, -1.04), f.call(0.02, -0.98), f.call(-0.06, -0.9)], what.hood, 0.7)
		elif what.has("kerchief"):
			glass([f.call(-0.12, -0.82), f.call(-0.12, -0.98), f.call(-0.03, -1.05), f.call(0.08, -1.02), f.call(0.02, -0.97), f.call(-0.06, -0.9)], what.kerchief, 0.7)
		else:
			glass([f.call(-0.105, -0.93), f.call(-0.09, -1.01), f.call(0.0, -1.04), f.call(0.08, -1.0), f.call(0.0, -0.99), f.call(-0.06, -0.94)], Color("5a3a22"), 0.5, 0.2)

	## Flames: tongues of red, amber and gold glass, the gold innermost.
	func fire(c: Vector2, high: float) -> void:
		var h := high
		glass([c + Vector2(-h * 0.42, h * 0.5), c + Vector2(-h * 0.3, -h * 0.1), c + Vector2(-h * 0.12, h * 0.5)], StoryPictures.RUBY.lightened(0.15), 0.5, 0.3)
		glass([c + Vector2(0.12 * h, h * 0.5), c + Vector2(h * 0.34, -h * 0.2), c + Vector2(h * 0.44, h * 0.5)], StoryPictures.RUBY.lightened(0.15), 0.5, 0.3)
		glass([c + Vector2(-h * 0.26, h * 0.5), c + Vector2(-h * 0.02, -h * 0.55), c + Vector2(h * 0.26, h * 0.5)], Color("f08a2a"), 0.5, 0.35)
		glass([c + Vector2(-h * 0.12, h * 0.5), c + Vector2(h * 0.02, -h * 0.12), c + Vector2(h * 0.14, h * 0.5)], StoryPictures.GOLD.lightened(0.2), 0.4, 0.5)

	## The cellar under the ground: a vaulted room, its glass rays of light going out from a candle.
	func vault(r: Rect2, light: Vector2, bright: Color, deep: Color) -> void:
		var rim: Array[Vector2] = [Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y + 0.11)]
		for i in 13:
			var t := i / 12.0
			rim.append(Vector2(r.position.x + r.size.x * t, r.position.y + 0.11 - sin(t * PI) * 0.11))
		rim.append(Vector2(r.end.x, r.end.y))
		var n := rim.size()
		for i in n:
			var a := rim[i]
			var b := rim[(i + 1) % n]
			var tint := deep.lerp(bright, 0.5 if i % 2 == 0 else 0.25)
			ci.draw_polygon(PackedVector2Array([at(light), at(a), at(b)]), PackedColorArray([bright.lightened(0.5), tint, tint]))
			came([light, a], 0.35)
		leaded(rim, 1.3)

	func candle(foot: Vector2) -> void:
		box(Rect2(foot.x - 0.009, foot.y - 0.065, 0.018, 0.065), StoryPictures.IVORY, 0.45)
		glass([foot + Vector2(-0.012, -0.065), foot + Vector2(0.0, -0.115), foot + Vector2(0.012, -0.065)], StoryPictures.GOLD.lightened(0.3), 0.35, 0.6)

	func ladder(top: Vector2, foot_y: float) -> void:
		for dx: float in [0.0, 0.065]:
			came([top + Vector2(dx, 0.0), Vector2(top.x + dx, foot_y)], 1.1)
		var y := top.y + 0.04
		while y < foot_y - 0.02:
			came([Vector2(top.x, y), Vector2(top.x + 0.065, y)], 0.8)
			y += 0.045

	func barrel(foot: Vector2, high: float) -> void:
		var w := high * 0.72
		for i in 3:
			var a := -w * 0.5 + w * i / 3.0
			var b := a + w / 3.0
			glass([foot + Vector2(a * 0.86, 0.0), foot + Vector2(a, -high * 0.5), foot + Vector2(a * 0.86, -high), foot + Vector2(b * 0.86, -high), foot + Vector2(b, -high * 0.5), foot + Vector2(b * 0.86, 0.0)],
				Color("8a5a30").darkened(0.08 * i), 0.5)
		for t: float in [0.22, 0.78]:
			came([foot + Vector2(-w * 0.47, -high * t), foot + Vector2(w * 0.47, -high * t)], 0.8)

	## A road through its points, as wide as said (wider nearer the eye): a run of ochre panes, a
	## joint at each point.
	func road(points: Array, wide: float) -> void:
		var left: Array[Vector2] = []
		var right: Array[Vector2] = []
		for i in points.size():
			var p: Vector2 = points[i]
			var along: Vector2 = (points[mini(i + 1, points.size() - 1)] as Vector2) - (points[maxi(i - 1, 0)] as Vector2)
			var across := along.normalized().orthogonal() * wide * 0.5 * (1.25 - 0.5 * i / float(points.size() - 1))
			left.append(p + across)
			right.append(p - across)
		for i in points.size() - 1:
			quad(left[i], left[i + 1], right[i + 1], right[i], Color("d8b070").darkened(0.07 * (i % 2)), 0.7, 0.3)

	func tent(foot: Vector2, high: float, col: Color, other: Color) -> void:
		glass([foot + Vector2(-high * 0.62, 0.0), foot + Vector2(0.0, -high), foot + Vector2(-high * 0.14, 0.0)], col, 0.8)
		glass([foot + Vector2(high * 0.14, 0.0), foot + Vector2(0.0, -high), foot + Vector2(high * 0.62, 0.0)], col.darkened(0.12), 0.8)
		glass([foot + Vector2(-high * 0.14, 0.0), foot + Vector2(0.0, -high), foot + Vector2(high * 0.14, 0.0)], other, 0.8)
		glass([foot + Vector2(-0.012, -high), foot + Vector2(0.0, -high * 1.22), foot + Vector2(0.03, -high * 1.1)], other, 0.4)

	## A two-wheeled cart, loaded with sacks and timber.
	func cart(c: Vector2, wide: float) -> void:
		came([Vector2(c.x - wide * 0.46, c.y - wide * 0.56), Vector2(c.x + wide * 0.52, c.y - wide * 0.64)], 1.3)
		for i in 3:
			roundel_pane(Vector2(c.x - wide * 0.28 + i * wide * 0.26, c.y - wide * 0.44), wide * 0.135, StoryPictures.IVORY.darkened(0.08 * i), 0.6)
		for i in 3:
			box(Rect2(c.x - wide * 0.5 + wide * i / 3.0, c.y - wide * 0.36, wide / 3.0, wide * 0.2), Color("8a5a30").darkened(0.07 * i), 0.6)
		came([Vector2(c.x + wide * 0.5, c.y - wide * 0.24), Vector2(c.x + wide * 0.92, c.y - wide * 0.34)], 1.0)
		var hub := Vector2(c.x - wide * 0.08, c.y - wide * 0.1)
		for i in 8:
			var a := TAU * i / 8.0
			var b := TAU * (i + 1) / 8.0
			glass([hub, hub + Vector2(cos(a), sin(a)) * wide * 0.17, hub + Vector2(cos(b), sin(b)) * wide * 0.17], Color("b08040").darkened(0.1 * (i % 2)), 0.45)
		leaded(circle(hub, wide * 0.17), 0.9)

	## The way south: an arrow of ruby glass down the window, an S under its point.
	func arrow_south(c: Vector2, high: float) -> void:
		box(Rect2(c.x - high * 0.05, c.y - high * 0.5, high * 0.1, high * 0.72), StoryPictures.RUBY, 0.6)
		glass([c + Vector2(-high * 0.2, high * 0.2), c + Vector2(high * 0.2, high * 0.2), c + Vector2(0, high * 0.6)], StoryPictures.RUBY, 0.6)
		scroll("S", c + Vector2(0, high * 0.92), high * 0.34, 0.07)

	## A name, on a scroll of pale glass: its middle at c, its letters `high` tall; wide: the
	## scroll's width, or as wide as its words want.
	func scroll(text: String, c: Vector2, high: float, wide := 0.0) -> void:
		var font := ci.get_theme_default_font()
		var size := maxi(8, int(high * unit))
		var w := wide if wide > 0.0 else font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / unit + high * 1.3
		var h := high * 1.55
		var curl := high * 0.45
		glass([c + Vector2(-w * 0.5 - curl, -h * 0.3), c + Vector2(-w * 0.5, -h * 0.5), c + Vector2(-w * 0.5, h * 0.5), c + Vector2(-w * 0.5 - curl, h * 0.7)], StoryPictures.IVORY.darkened(0.25), 0.7, 0.1)
		glass([c + Vector2(w * 0.5 + curl, -h * 0.7), c + Vector2(w * 0.5, -h * 0.5), c + Vector2(w * 0.5, h * 0.5), c + Vector2(w * 0.5 + curl, h * 0.3)], StoryPictures.IVORY.darkened(0.25), 0.7, 0.1)
		box(Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h), StoryPictures.IVORY, 0.8, 0.12)
		ci.draw_string(font, at(c + Vector2(-w * 0.5, high * 0.36)), text, HORIZONTAL_ALIGNMENT_CENTER, w * unit, size, Color("1a1410"))

	## A roundel: a jewel of one colour, cut into wedges, in a ring of gold.
	func roundel(c: Vector2, radius: float, col: Color) -> void:
		roundel_pane(c, radius * 1.22, StoryPictures.GOLD.darkened(0.15), 1.0, 0.2)
		for i in 8:
			var a := TAU * i / 8.0
			var b := TAU * (i + 1) / 8.0
			glass([c, c + Vector2(cos(a), sin(a)) * radius, c + Vector2(cos((a + b) * 0.5), sin((a + b) * 0.5)) * radius * 1.03, c + Vector2(cos(b), sin(b)) * radius], col.darkened(0.12 * (i % 2)), 0.4, 0.45)
		leaded(circle(c, radius), 0.8)

	# -------------------------------------------------------------- the window itself

	## The border of jewels round the window, and the stone it is set in: a low pointed arch over it.
	func frame() -> void:
		var b := StoryPictures.BORDER
		var w := StoryPictures.WIDE
		var jewels := [StoryPictures.RUBY, StoryPictures.GOLD, StoryPictures.SAPPHIRE, StoryPictures.GOLD]
		var across := int(w / 0.11)
		for i in across:
			var x := w * i / across
			for y: float in [0.0, 1.0 - b]:
				box(Rect2(x, y, w / across, b), jewels[i % jewels.size()], 0.6, 0.4)
		var down := int(1.0 / 0.11)
		for j in down:
			var y := float(j) / down
			for x: float in [0.0, w - b]:
				box(Rect2(x, y, b, 1.0 / down), jewels[(j + 1) % jewels.size()], 0.6, 0.4)
		var apex := Vector2(w * 0.5, 0.0)
		for side: float in [0.0, 1.0]:
			var corner := Vector2(w * side, 0.0)
			var spring := Vector2(w * side, StoryPictures.SPRING)
			var pull := Vector2(lerpf(w * side, apex.x, 0.42), 0.02)
			var arch: Array[Vector2] = []
			for i in 17:
				var t := i / 16.0
				arch.append(spring.lerp(pull, t).lerp(pull.lerp(apex, t), t))
			var stone: Array[Vector2] = [corner]
			stone.append_array(arch)
			ci.draw_colored_polygon(pts(stone), StoryPictures.STONE)
			ci.draw_polyline(pts(arch), StoryPictures.STONE_LIT, px(0.012), true)
			ci.draw_polyline(pts(arch), StoryPictures.LEAD, px(0.005), true)
		ci.draw_rect(rect, StoryPictures.STONE, false, px(0.016))
		ci.draw_rect(rect.grow(-px(0.008)), StoryPictures.LEAD, false, px(0.004))
