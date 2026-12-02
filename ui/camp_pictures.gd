class_name CampPictures
extends RefCounted
## Small coloured pictures for the camp, drawn like the item pictures (flat shapes in the colours of
## the things): the cellar's works and the tabs along the top.
##   works  kitchen (a pot over the fire), door (an oak door barred with iron), shelves (jars and a
##          sack on planks), garden (a raised bed of yarrow), bench (a bench with an anvil)
##   tabs   today (a candle burning down), traders (a balance and coins: the Market), quests (a
##          sealed letter), journey (a cart), works (a hammer and saw: Build), chronicle (a scroll
##          and a quill), you, raid (a ladder up to the light)

const KINDS := ["kitchen", "door", "shelves", "garden", "bench", "today", "traders", "quests", "journey", "works", "chronicle", "you", "raid"]

const WOOD := Color(0.42, 0.28, 0.16)
const WOOD_LIGHT := Color(0.6, 0.42, 0.24)
const WOOD_DARK := Color(0.26, 0.17, 0.1)
const IRON := Color(0.46, 0.47, 0.5)
const IRON_DARK := Color(0.2, 0.21, 0.23)
const FIRE := Color(0.98, 0.5, 0.12)
const FLAME := Color(1.0, 0.85, 0.35)
const LEAF := Color(0.34, 0.55, 0.24)
const LEAF_DARK := Color(0.2, 0.36, 0.15)
const SOIL := Color(0.28, 0.19, 0.11)
const PARCHMENT := Color(0.86, 0.78, 0.6)
const WAX := Color(0.7, 0.14, 0.12)
const GOLD := Color(0.86, 0.69, 0.3)
const CLAY := Color(0.66, 0.4, 0.26)
const LINEN := Color(0.8, 0.74, 0.6)
const SKY := Color(0.86, 0.84, 0.68)


static func draw(ci: CanvasItem, kind: String, r: Rect2) -> void:
	var p := func(u: float, v: float) -> Vector2: return r.position + Vector2(u, v) * r.size
	match kind:
		"kitchen":
			_box(ci, r, 0.18, 0.84, 0.82, 0.9, WOOD_DARK)                       # logs
			_box(ci, r, 0.24, 0.78, 0.76, 0.84, WOOD)
			_tri(ci, p, [0.3, 0.8], [0.4, 0.6], [0.5, 0.8], FIRE)              # flames
			_tri(ci, p, [0.45, 0.8], [0.55, 0.55], [0.65, 0.8], FIRE)
			_tri(ci, p, [0.4, 0.8], [0.5, 0.66], [0.58, 0.8], FLAME)
			ci.draw_colored_polygon(_bowl(p, 0.5, 0.42, 0.3, 0.22), IRON_DARK)  # the pot
			_box(ci, r, 0.18, 0.4, 0.82, 0.46, IRON)                          # its rim
			ci.draw_arc(p.call(0.5, 0.4), r.size.x * 0.24, PI * 1.1, PI * 1.9, 12, IRON, maxf(1.5, r.size.x * 0.04))
			for i in 2:                                                         # steam
				ci.draw_arc(p.call(0.4 + i * 0.18, 0.26), r.size.x * 0.06, PI * 0.5, PI * 1.6, 8, LINEN, maxf(1.0, r.size.x * 0.03))
		"door":
			_box(ci, r, 0.22, 0.12, 0.78, 0.92, WOOD)
			for i in 4:                                                         # planks
				var u := 0.22 + 0.14 * (i + 1)
				ci.draw_line(p.call(u, 0.12), p.call(u, 0.92), WOOD_DARK, maxf(1.0, r.size.x * 0.02))
			_box(ci, r, 0.2, 0.28, 0.8, 0.34, IRON_DARK)                      # iron bands
			_box(ci, r, 0.2, 0.7, 0.8, 0.76, IRON_DARK)
			_box(ci, r, 0.1, 0.48, 0.9, 0.56, WOOD_LIGHT)                     # the bar across
			_box(ci, r, 0.08, 0.44, 0.16, 0.6, IRON)                          # its brackets
			_box(ci, r, 0.84, 0.44, 0.92, 0.6, IRON)
			ci.draw_arc(p.call(0.64, 0.64), r.size.x * 0.05, 0, TAU, 12, IRON, maxf(1.0, r.size.x * 0.025))
		"shelves":
			_box(ci, r, 0.12, 0.08, 0.18, 0.94, WOOD_DARK)                    # uprights
			_box(ci, r, 0.82, 0.08, 0.88, 0.94, WOOD_DARK)
			for v in [0.38, 0.66, 0.92]:
				_box(ci, r, 0.1, v - 0.05, 0.9, v, WOOD_LIGHT)
			_box(ci, r, 0.24, 0.18, 0.36, 0.33, CLAY)                         # jars
			_box(ci, r, 0.27, 0.14, 0.33, 0.18, WOOD_DARK)
			_box(ci, r, 0.44, 0.22, 0.56, 0.33, LINEN)
			_box(ci, r, 0.62, 0.17, 0.74, 0.33, CLAY.darkened(0.2))
			ci.draw_colored_polygon(_bowl(p, 0.36, 0.56, 0.16, 0.12), LINEN.darkened(0.1))   # a sack
			_box(ci, r, 0.52, 0.48, 0.76, 0.61, WOOD)                         # a box
			_box(ci, r, 0.22, 0.8, 0.44, 0.87, IRON)                          # tools
			_box(ci, r, 0.56, 0.76, 0.7, 0.87, CLAY)
		"garden":
			_box(ci, r, 0.08, 0.62, 0.92, 0.92, WOOD)                         # the bed
			_box(ci, r, 0.12, 0.62, 0.88, 0.7, SOIL)
			for i in 4:                                                         # yarrow
				var u := 0.2 + 0.2 * i
				ci.draw_line(p.call(u, 0.64), p.call(u + 0.02, 0.3), LEAF_DARK, maxf(1.0, r.size.x * 0.03))
				_tri(ci, p, [u - 0.08, 0.5], [u, 0.42], [u, 0.56], LEAF)
				_tri(ci, p, [u + 0.09, 0.44], [u + 0.01, 0.38], [u + 0.01, 0.5], LEAF)
				ci.draw_circle(p.call(u + 0.02, 0.26), r.size.x * 0.06, LINEN.lightened(0.2))
				ci.draw_circle(p.call(u + 0.02, 0.26), r.size.x * 0.025, FLAME)
		"bench":
			_box(ci, r, 0.08, 0.56, 0.92, 0.64, WOOD_LIGHT)                   # the top
			_box(ci, r, 0.14, 0.64, 0.22, 0.94, WOOD_DARK)                    # legs
			_box(ci, r, 0.78, 0.64, 0.86, 0.94, WOOD_DARK)
			_box(ci, r, 0.14, 0.8, 0.86, 0.85, WOOD)
			ci.draw_colored_polygon(PackedVector2Array([p.call(0.3, 0.36), p.call(0.74, 0.36), p.call(0.74, 0.44), p.call(0.62, 0.46),
				p.call(0.62, 0.56), p.call(0.42, 0.56), p.call(0.42, 0.46), p.call(0.2, 0.42)]), IRON)   # the anvil
			_box(ci, r, 0.3, 0.33, 0.74, 0.37, IRON.lightened(0.2))
			ci.draw_line(p.call(0.78, 0.18), p.call(0.62, 0.34), WOOD, maxf(1.5, r.size.x * 0.05))   # the hammer
			_box(ci, r, 0.72, 0.1, 0.9, 0.2, IRON_DARK)
		"traders":
			ci.draw_line(p.call(0.5, 0.14), p.call(0.5, 0.86), WOOD_DARK, maxf(1.5, r.size.x * 0.05))   # the post
			_box(ci, r, 0.32, 0.84, 0.68, 0.9, WOOD_DARK)
			ci.draw_line(p.call(0.14, 0.28), p.call(0.86, 0.22), GOLD, maxf(1.5, r.size.x * 0.04))     # the beam
			for side in [[0.18, 0.28], [0.82, 0.22]]:
				ci.draw_line(p.call(side[0], side[1]), p.call(side[0] - 0.1, side[1] + 0.26), GOLD.darkened(0.2), 1.0)
				ci.draw_line(p.call(side[0], side[1]), p.call(side[0] + 0.1, side[1] + 0.26), GOLD.darkened(0.2), 1.0)
				ci.draw_colored_polygon(_bowl(p, side[0], side[1] + 0.26, 0.12, 0.08), GOLD)
			ci.draw_circle(p.call(0.18, 0.5), r.size.x * 0.05, FLAME)                                  # coins in a pan
			ci.draw_circle(p.call(0.8, 0.74), r.size.x * 0.07, GOLD.lightened(0.2))
			ci.draw_circle(p.call(0.66, 0.78), r.size.x * 0.06, GOLD)
		"quests":
			_box(ci, r, 0.16, 0.2, 0.84, 0.8, PARCHMENT)                      # a letter
			ci.draw_circle(p.call(0.16, 0.5), r.size.x * 0.06, PARCHMENT.darkened(0.15))
			ci.draw_circle(p.call(0.84, 0.5), r.size.x * 0.06, PARCHMENT.darkened(0.15))
			for v in [0.32, 0.42, 0.52]:
				ci.draw_line(p.call(0.26, v), p.call(0.74, v), WOOD_DARK.lightened(0.2), 1.0)
			ci.draw_circle(p.call(0.5, 0.68), r.size.x * 0.11, WAX)          # the seal
			ci.draw_circle(p.call(0.5, 0.68), r.size.x * 0.05, WAX.darkened(0.3))
			_tri(ci, p, [0.44, 0.76], [0.4, 0.92], [0.5, 0.8], WAX)          # ribbons
			_tri(ci, p, [0.56, 0.76], [0.6, 0.92], [0.5, 0.8], WAX)
		"journey":
			_box(ci, r, 0.04, 0.84, 0.96, 0.88, SOIL)                         # the road
			_box(ci, r, 0.14, 0.38, 0.72, 0.62, WOOD)                         # the cart bed
			for i in 3:
				ci.draw_line(p.call(0.14, 0.44 + i * 0.07), p.call(0.72, 0.44 + i * 0.07), WOOD_DARK, 1.0)
			ci.draw_colored_polygon(_bowl(p, 0.43, 0.38, 0.27, -0.18), LINEN) # the load under cloth
			ci.draw_line(p.call(0.72, 0.56), p.call(0.96, 0.66), WOOD_DARK, maxf(1.5, r.size.x * 0.04))   # shafts
			ci.draw_circle(p.call(0.42, 0.7), r.size.x * 0.16, WOOD_DARK)   # the wheel
			ci.draw_arc(p.call(0.42, 0.7), r.size.x * 0.16, 0, TAU, 20, IRON, maxf(1.5, r.size.x * 0.035))
			for i in 4:
				var a := TAU * i / 8.0
				ci.draw_line(p.call(0.42, 0.7) - Vector2(cos(a), sin(a)) * r.size.x * 0.14, p.call(0.42, 0.7) + Vector2(cos(a), sin(a)) * r.size.x * 0.14, WOOD_LIGHT, 1.0)
		"works":
			ci.draw_colored_polygon(PackedVector2Array([p.call(0.14, 0.82), p.call(0.66, 0.3), p.call(0.74, 0.38), p.call(0.22, 0.9)]), WOOD_LIGHT)   # the hammer
			_box(ci, r, 0.56, 0.14, 0.86, 0.3, IRON)
			ci.draw_colored_polygon(PackedVector2Array([p.call(0.14, 0.24), p.call(0.28, 0.12), p.call(0.88, 0.72), p.call(0.74, 0.86)]), IRON.lightened(0.15))   # the saw
			for i in 6:
				var u := 0.22 + i * 0.1
				_tri(ci, p, [u, 0.3 + (u - 0.22) * 0.9], [u + 0.05, 0.38 + (u - 0.22) * 0.9], [u + 0.1, 0.3 + (u + 0.1 - 0.22) * 0.9], IRON_DARK)
			_box(ci, r, 0.68, 0.74, 0.92, 0.94, WOOD)
		"you":
			ci.draw_colored_polygon(_bowl(p, 0.5, 0.92, 0.36, -0.34), Color("6e7378"))   # the grey cloak of the company
			ci.draw_circle(p.call(0.5, 0.34), r.size.x * 0.17, Color("c89a72"))        # the head
			_box(ci, r, 0.33, 0.14, 0.67, 0.24, IRON)                                  # a helm
			ci.draw_line(p.call(0.5, 0.2), p.call(0.5, 0.46), IRON, maxf(1.0, r.size.x * 0.03))   # its nasal
		"today":
			_box(ci, r, 0.22, 0.84, 0.78, 0.92, IRON_DARK)                     # the dish
			_box(ci, r, 0.38, 0.4, 0.62, 0.86, LINEN.lightened(0.1))           # the candle
			_box(ci, r, 0.38, 0.4, 0.44, 0.86, LINEN.darkened(0.12))
			ci.draw_line(p.call(0.5, 0.4), p.call(0.5, 0.32), WOOD_DARK, 1.0)   # the wick
			ci.draw_colored_polygon(_bowl(p, 0.5, 0.3, 0.07, -0.2), FIRE)      # the flame
			ci.draw_colored_polygon(_bowl(p, 0.5, 0.29, 0.035, -0.12), FLAME)
		"chronicle":
			_box(ci, r, 0.2, 0.22, 0.74, 0.82, PARCHMENT)                      # the scroll
			for v in [0.22, 0.82]:
				_box(ci, r, 0.16, v - 0.05, 0.78, v + 0.05, PARCHMENT.darkened(0.2))
			for v in [0.36, 0.46, 0.56, 0.66]:
				ci.draw_line(p.call(0.28, v), p.call(0.64, v), WOOD_DARK.lightened(0.2), 1.0)
			ci.draw_line(p.call(0.86, 0.12), p.call(0.6, 0.62), LINEN, maxf(1.5, r.size.x * 0.04))   # the quill
			_tri(ci, p, [0.86, 0.12], [0.94, 0.3], [0.74, 0.34], LINEN.lightened(0.2))
		"raid":
			_box(ci, r, 0.24, 0.04, 0.76, 0.22, SKY)                          # the open trapdoor, daylight
			_box(ci, r, 0.2, 0.0, 0.8, 0.05, WOOD_DARK)
			for u in [0.32, 0.68]:                                              # the ladder
				ci.draw_line(p.call(u, 0.12), p.call(u, 0.96), WOOD_LIGHT, maxf(1.5, r.size.x * 0.05))
			for i in 5:
				var v := 0.24 + i * 0.16
				ci.draw_line(p.call(0.32, v), p.call(0.68, v), WOOD, maxf(1.5, r.size.x * 0.04))
			_tri(ci, p, [0.24, 0.22], [0.5, 0.6], [0.76, 0.22], Color(SKY, 0.25))   # light falling


const INK := Color(0.09, 0.06, 0.04, 0.85)   # the pen every solid shape is inked round with


## A board or a block: its corners worn, inked round (a wash over something else is left plain).
static func _box(ci: CanvasItem, r: Rect2, u0: float, v0: float, u1: float, v1: float, col: Color) -> void:
	var box := Rect2(r.position + Vector2(u0, v0) * r.size, Vector2(u1 - u0, v1 - v0) * r.size).abs()
	if col.a < 0.9 or minf(box.size.x, box.size.y) < 3.0:
		ci.draw_rect(box, col)
		return
	UiKit.rounded(ci, box, col, minf(3.0, minf(box.size.x, box.size.y) * 0.3), INK, 1.0)


static func _tri(ci: CanvasItem, p: Callable, a: Array, b: Array, c: Array, col: Color) -> void:
	var shape := PackedVector2Array([p.call(a[0], a[1]), p.call(b[0], b[1]), p.call(c[0], c[1])])
	ci.draw_colored_polygon(shape, col)
	if col.a >= 0.9:
		shape.append(shape[0])
		ci.draw_polyline(shape, INK, 1.0, true)


## Half an ellipse hanging below (depth > 0) or standing above (depth < 0) a line at v.
static func _bowl(p: Callable, u: float, v: float, half: float, depth: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		out.append(p.call(u - cos(a) * half, v + sin(a) * depth))
	return out


## A picture as a Control.
class Picture:
	extends Control
	var kind := ""

	func _init(picture_kind: String, px := 56.0) -> void:
		kind = picture_kind
		custom_minimum_size = Vector2(px, px)
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN   # stays square whatever is beside it
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		CampPictures.draw(self, kind, Rect2(Vector2.ZERO, size))
