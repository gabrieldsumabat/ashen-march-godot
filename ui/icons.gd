class_name Icons
extends RefCounted
## Small vector icons drawn with canvas primitives, so quests and prompts can lean on pictures
## rather than text (decided in the browser version). draw() works on any CanvasItem.

const KINDS := ["skull", "crown", "hand", "eye", "door", "chain", "coin", "bowl", "sun", "wheel", "lock", "hourglass",
	"star", "cross", "flask", "sword", "shield", "dot", "check", "flag", "pack", "moon"]


static func draw(ci: CanvasItem, kind: String, c: Vector2, s: float, col: Color) -> void:
	var w := maxf(1.5, s * 0.12)
	match kind:
		"skull":
			ci.draw_circle(c + Vector2(0, -s * 0.08), s * 0.36, col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.2, s * 0.12), Vector2(s * 0.4, s * 0.26)), col)
			ci.draw_circle(c + Vector2(-s * 0.14, -s * 0.08), s * 0.1, Palette.BG)
			ci.draw_circle(c + Vector2(s * 0.14, -s * 0.08), s * 0.1, Palette.BG)
			ci.draw_line(c + Vector2(0, s * 0.18), c + Vector2(0, s * 0.36), Palette.BG, maxf(1.0, w * 0.6))
		"crown":
			var p := PackedVector2Array([c + Vector2(-s * 0.42, s * 0.3), c + Vector2(-s * 0.42, -s * 0.22), c + Vector2(-s * 0.2, s * 0.02),
				c + Vector2(0, -s * 0.34), c + Vector2(s * 0.2, s * 0.02), c + Vector2(s * 0.42, -s * 0.22), c + Vector2(s * 0.42, s * 0.3)])
			ci.draw_colored_polygon(p, col)
		"hand":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.26, -s * 0.05), Vector2(s * 0.48, s * 0.42)), col)
			for i in 4:
				ci.draw_rect(Rect2(c + Vector2(-s * 0.26 + i * s * 0.125, -s * 0.38), Vector2(s * 0.09, s * 0.36)), col)
			ci.draw_rect(Rect2(c + Vector2(s * 0.2, -s * 0.04), Vector2(s * 0.18, s * 0.09)), col)
		"eye":
			var e := PackedVector2Array()
			for i in 17:
				var a := PI * i / 16.0
				e.append(c + Vector2(cos(a) * s * 0.45, -sin(a) * s * 0.26))
			for i in range(1, 16):
				var a := PI * i / 16.0
				e.append(c + Vector2(-cos(a) * s * 0.45, sin(a) * s * 0.26))
			ci.draw_colored_polygon(e, col)
			ci.draw_circle(c, s * 0.15, Palette.BG)
			ci.draw_circle(c, s * 0.07, col)
		"door":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.26, -s * 0.12), Vector2(s * 0.52, s * 0.5)), col)
			ci.draw_circle(c + Vector2(0, -s * 0.12), s * 0.26, col)
			ci.draw_circle(c + Vector2(s * 0.12, s * 0.12), s * 0.05, Palette.BG)
		"chain":
			ci.draw_arc(c + Vector2(-s * 0.16, 0), s * 0.2, 0, TAU, 16, col, w)
			ci.draw_arc(c + Vector2(s * 0.16, 0), s * 0.2, 0, TAU, 16, col, w)
		"coin":
			ci.draw_circle(c, s * 0.38, col)
			ci.draw_arc(c, s * 0.26, 0, TAU, 20, Palette.BG, maxf(1.0, w * 0.6))
		"bowl":
			ci.draw_colored_polygon(_half_disc(c + Vector2(0, -s * 0.05), s * 0.42), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.15, s * 0.32), Vector2(s * 0.3, s * 0.08)), col)
		"sun":
			ci.draw_circle(c, s * 0.2, col)
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.28, c + Vector2(cos(a), sin(a)) * s * 0.44, col, w)
		"moon":
			ci.draw_circle(c, s * 0.36, col)
			ci.draw_circle(c + Vector2(s * 0.16, -s * 0.1), s * 0.3, Palette.BG)
		"wheel":
			ci.draw_arc(c, s * 0.38, 0, TAU, 24, col, w)
			for i in 6:
				var a := TAU * i / 6.0
				ci.draw_line(c, c + Vector2(cos(a), sin(a)) * s * 0.36, col, maxf(1.0, w * 0.7))
			ci.draw_circle(c, s * 0.08, col)
		"lock":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.3, -s * 0.04), Vector2(s * 0.6, s * 0.42)), col)
			ci.draw_arc(c + Vector2(0, -s * 0.06), s * 0.2, PI, TAU, 12, col, w)
		"hourglass":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.3, -s * 0.4), c + Vector2(s * 0.3, -s * 0.4), c]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.3, s * 0.4), c + Vector2(s * 0.3, s * 0.4), c]), col)
		"star":
			var st := PackedVector2Array()
			for i in 10:
				var a := -PI / 2.0 + TAU * i / 10.0
				var r := s * (0.44 if i % 2 == 0 else 0.18)
				st.append(c + Vector2(cos(a), sin(a)) * r)
			ci.draw_colored_polygon(st, col)
		"cross":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.1, -s * 0.38), Vector2(s * 0.2, s * 0.76)), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.38, -s * 0.1), Vector2(s * 0.76, s * 0.2)), col)
		"flask":
			ci.draw_circle(c + Vector2(0, s * 0.12), s * 0.28, col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.08, -s * 0.38), Vector2(s * 0.16, s * 0.3)), col)
		"sword":
			ci.draw_line(c + Vector2(-s * 0.36, s * 0.36), c + Vector2(s * 0.36, -s * 0.36), col, w * 1.2)
			ci.draw_line(c + Vector2(-s * 0.32, s * 0.08), c + Vector2(-s * 0.08, s * 0.32), col, w)
		"shield":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.34, -s * 0.36), c + Vector2(s * 0.34, -s * 0.36),
				c + Vector2(s * 0.3, s * 0.1), c + Vector2(0, s * 0.42), c + Vector2(-s * 0.3, s * 0.1)]), col)
		"check":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.34, 0), c + Vector2(-s * 0.08, s * 0.28), c + Vector2(s * 0.38, -s * 0.3)]), col, w * 1.3)
		"flag":
			ci.draw_line(c + Vector2(-s * 0.3, -s * 0.42), c + Vector2(-s * 0.3, s * 0.42), col, w)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.3, -s * 0.4), c + Vector2(s * 0.38, -s * 0.2), c + Vector2(-s * 0.3, 0)]), col)
		"pack":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.3, -s * 0.2), Vector2(s * 0.6, s * 0.56)), col)
			ci.draw_arc(c + Vector2(0, -s * 0.2), s * 0.18, PI, TAU, 10, col, w)
		_:
			ci.draw_circle(c, s * 0.2, col)


static func _half_disc(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		p.append(c + Vector2(cos(a) * r, sin(a) * r))
	return p


## An icon as a Control, for putting in containers.
class Glyph:
	extends Control
	var kind := "dot"
	var colour := Palette.TEXT

	func _init(icon_kind := "dot", icon_colour := Palette.TEXT, px := 20.0) -> void:
		kind = icon_kind
		colour = icon_colour
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Icons.draw(self, kind, size * 0.5, minf(size.x, size.y), colour)
