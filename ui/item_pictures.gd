class_name ItemPictures
extends RefCounted
## Every item's picture. A thing with a forged model (every weapon and shield) is shown as a
## photograph of that model (tools/bake_item_pictures.gd, assets/ui/items/<id>.png), so what is in
## the stash is the thing you will hold: the user (2026-12-01) wanted the UI to "shift away from
## the blocky style to match the new graphics direction". Everything else (a loaf, a helm, a key)
## is an icon of the game-icons.net set (tools/make_item_icons.gd, assets/ui/icons/<id>.png;
## credited in assets/CREDITS.md), a white shape drawn in the item's own colour over its shadow.
## An item with neither falls back to the browser version's shapes drawn in code (Painter), in the
## browser's own space (40 px to a grid cell), as a pen-and-wash drawing.

const CELL := 40.0
const PHOTOS := "res://assets/ui/items/%s.png"
const ICONS := "res://assets/ui/icons/%s.png"
const SHOWS_AT := 0.62   # how bright an icon must be to read on a dark tile
const STEEL := Color("#a3a9af")
const DARK := Color("#5f656b")
const WOOD := Color("#6b4a2b")
const LEATHER := Color("#4a321f")
const LINEN := Color("#d8d0b8")

static var _photos := {}   # item id -> its photograph, or null
static var _icons := {}    # item id -> its icon, or null

## item id -> [picture, colour, options]
const PIC := {
	"hatchet": ["axe"], "rough_hatchet": ["axe"], "bearded_axe": ["axe", "", {"beard": true}], "falchion": ["sword", "", {"bw": 0.13}],
	"arming_sword": ["sword"], "spear": ["spear"], "boar_spear": ["spear", "", {"lugs": true}], "longsword": ["sword"],
	"greatsword": ["sword", "", {"bw": 0.1}], "halberd": ["halberd"],
	"rusty_knife": ["sword", "#7d6a58"], "seax": ["sword", "", {"bw": 0.11}], "rondel_dagger": ["sword", "", {"bw": 0.06}], "estoc": ["sword", "", {"bw": 0.05}],
	"cudgel": ["club"], "flanged_mace": ["mace"], "war_hammer": ["hammer"], "quarterstaff": ["staff"], "pitchfork": ["fork"],
	"billhook": ["bill"], "poleaxe": ["poleaxe"], "sabre": ["sword", "", {"bw": 0.1}],
	"lamellar_coat": ["torso", "#7a6a3a"], "turban_helm": ["helm", "#e2dccb"], "gilded_casket": ["box", "#c8a83a"],
	"buckler": ["shieldR", "#70757a", {"steel": true}], "round_shield": ["shieldR", "#6b4a2b"], "kite_shield": ["shieldK", "#3d4a5a"],
	"heater_shield": ["shieldH", "#5a2420"],
	"coif": ["coif", "#b3a488"], "nasal_helm": ["helm", "#7d8389", {"nasal": true}], "kettle_helm": ["helm", "#8d9399"],
	"bascinet": ["helm", "#aab0b6", {"closed": true}], "great_helm": ["ghelm", "#b4bac0"],
	"leather_jack": ["torso", "#5d4129"], "gambeson": ["torso", "#b9aa8a", {"arms": true}], "mail_hauberk": ["torso", "#80868c", {"arms": true}],
	"brigandine": ["torso", "#4f2a26"], "plate_harness": ["torso", "#b4bac0", {"arms": true}],
	"padded_chausses": ["legs", "#a8997b"], "mail_chausses": ["legs", "#80868c"], "plate_greaves": ["legs", "#b4bac0"],
	"sack": ["bag", "#9c8a66"], "satchel": ["bag", "#6b4a2b"], "rucksack": ["bag", "#5a4a34"], "pack_frame": ["bag", "#4a3a2a"],
	"rope_belt": ["belt", "#a08a58", {"cw": 3, "ch": 1}], "leather_belt": ["belt", "#5a3d25", {"cw": 4, "ch": 1}],
	"pouch_belt": ["belt", "#3a2a1c", {"cw": 4, "ch": 2}], "baldric": ["belt", "#2a1f16", {"cw": 5, "ch": 2}],
	"keyring": ["keyring"], "bandage": ["bandage"], "ligature": ["strap"], "salve": ["jar", "#b9b08a"], "poultice": ["jar"],
	"splint": ["splint"], "surgeon_roll": ["roll"], "willow": ["bark"], "tincture": ["vial"],
	"bread": ["bread"], "turnip": ["turnip", "#c8b8c0"], "apple": ["apple"], "cheese": ["cheese"], "dried_fish": ["fish"],
	"salt_pork": ["meat", "#9a5a4a"], "venison": ["meat", "#7a3a34"], "grain": ["grain", "#b39a5e"], "honey": ["jar", "#c89a3a"],
	"waterskin": ["skin"], "ale": ["mug"],
	"timber": ["plank", "#7a5632"], "nails": ["nails", "#70757a"], "iron_ingot": ["ingot", "#5f656b"], "cloth": ["rag", "#c9c0a6"],
	"rope": ["rope", "#a08a58"], "herbs": ["herb", "#6f8a4a"], "leather": ["hide", "#6a4a2e"], "pitch": ["jar", "#1c1814"],
	"charcoal": ["coal", "#2a2826"], "tallow": ["candle", "#cdbf96"], "flint": ["flint", "#5a5a58"], "wheel": ["wheel", "#5a4026"],
	"whetstone": ["stone", "#7a7c78"], "hammer": ["toolh"], "saw": ["saw"], "tongs": ["tongs"], "needle": ["needle"],
	"coin": ["coin", "#b9b9b0"], "tally": ["tally", "#8a6a42"], "silver_ring": ["ring", "#c9c9c0"], "rosary": ["beads", "#6b4a2b"],
	"comb": ["comb", "#e0d8c0"], "amber": ["beads", "#c8862a"], "candlestick": ["candle", "#8a8f94"], "goblet": ["goblet", "#c9c9c0"],
	"spice": ["pouch", "#7a3b20"], "saffron": ["pouch", "#c8641e"], "silk": ["cloth", "#7b2f4a"],
	"reliquary": ["box", "#b89a3e"], "psalter": ["book", "#2a3f5a"], "chalice": ["goblet", "#c8a83a"], "gold_cross": ["cross", "#c8a83a"],
	"silver_dish": ["dish", "#c9c9c0"], "tapestry": ["tapestry", "#5a2a3a"], "dispatch": ["scroll", "#d8cfae"], "writ": ["scroll", "#d8cfae"],
	"tithe_ledger": ["book", "#5a3a1c"], "company_colours": ["banner", "#6e7378"], "tom_seal": ["seal", "#5a1a14"], "route_map": ["scroll", "#c9b98e"],
	"reeve_key": ["key"], "undercroft_key": ["key"], "sacristy_key": ["key"], "postern_key": ["key"],
}


## The photograph of an item's forged model, or null for an item that has none.
static func photograph(item_id: String) -> Texture2D:
	if not _photos.has(item_id):
		var path := PHOTOS % item_id
		_photos[item_id] = load(path) if ResourceLoader.exists(path) else null
	return _photos[item_id]


## The icon of an item that has no forged model, or null for an item that has none.
static func icon(item_id: String) -> Texture2D:
	if not _icons.has(item_id):
		var path := ICONS % item_id
		_icons[item_id] = load(path) if ResourceLoader.exists(path) else null
	return _icons[item_id]


## The colour an icon is drawn in: the item's own, lifted until it shows on a dark tile.
static func shown_in(own: Color) -> Color:
	var lifted := own.lerp(Color("#e8dcc6"), 0.3)
	return lifted if lifted.v >= SHOWS_AT else Color.from_hsv(lifted.h, lifted.s * 0.8, SHOWS_AT)


## Draws the item's picture to fill r. rotated: the item lies on its side in the grid.
static func draw(ci: CanvasItem, item_id: String, cells: Vector2i, r: Rect2, rotated := false) -> void:
	var photo := photograph(item_id)
	if photo:
		if rotated:
			ci.draw_set_transform(r.position + Vector2(r.size.x, 0), PI / 2.0, Vector2.ONE)
			ci.draw_texture_rect(photo, Rect2(Vector2.ZERO, Vector2(r.size.y, r.size.x)), false)
		else:
			ci.draw_texture_rect(photo, r, false)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var spec: Array = PIC.get(item_id, ["box", "#777777"])
	var shape := icon(item_id)
	if shape:
		var side := minf(r.size.x, r.size.y) * 0.84
		var at := Rect2(r.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side)
		ci.draw_texture_rect(shape, Rect2(at.position + Vector2(1.5, 2.0), at.size), false, Color(0, 0, 0, 0.6))
		ci.draw_texture_rect(shape, at, false, shown_in(Color(spec[1]) if spec.size() > 1 and spec[1] != "" else STEEL))
		return
	var w := cells.x * CELL
	var h := cells.y * CELL
	var size := Vector2(w, h)
	if rotated:
		ci.draw_set_transform(r.position + Vector2(r.size.x, 0), PI / 2.0, Vector2(r.size.y / w, r.size.x / h))
	else:
		ci.draw_set_transform(r.position, 0.0, r.size / size)
	var p := Painter.new(ci, w, h)
	var col := Color(spec[1]) if spec.size() > 1 and spec[1] != "" else STEEL
	var opt: Dictionary = spec[2] if spec.size() > 2 else {}
	p.paint(str(spec[0]), col, opt, spec.size() > 1 and spec[1] != "")
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## The browser's canvas helpers, in unit coordinates of the picture (0..1 across and down), each
## drawing as a pen would: a solid shape is filled, then inked round its edge, the edges that face
## the light (up and to the left) left pale. A wash laid over a shape (anything see-through) is
## not inked.
class Painter:
	const INK := Color(0.09, 0.06, 0.04, 0.9)
	const LIT := Color(1.0, 0.96, 0.86, 0.38)
	const PEN := 1.25
	const SOLID := 0.9   # a colour less see-through than this is a shape; more, a wash over one
	var ci: CanvasItem
	var w: float
	var h: float
	var px: float
	var e: float

	func _init(c: CanvasItem, width: float, height: float) -> void:
		ci = c
		w = width
		h = height
		px = minf(w, h)
		e = 8.0 / h

	func at(x: float, y: float) -> Vector2:
		return Vector2(x * w, y * h)

	func py(v: float) -> float:
		return v / h

	## Inks round a closed shape: dark, but pale where an edge faces the light.
	func inked(shape: PackedVector2Array) -> void:
		var middle := Vector2.ZERO
		for point in shape:
			middle += point
		middle /= maxf(shape.size(), 1.0)
		for i in shape.size():
			var a := shape[i]
			var b := shape[(i + 1) % shape.size()]
			var out := (b - a).orthogonal().normalized()
			if out.dot((a + b) * 0.5 - middle) < 0.0:
				out = -out
			ci.draw_line(a, b, LIT if out.dot(Vector2(-0.707, -0.707)) > 0.3 else INK, PEN, true)

	func poly(pts: Array, col: Color) -> void:
		var out := PackedVector2Array()
		for q in pts:
			out.append(at(q[0], q[1]))
		ci.draw_colored_polygon(out, col)
		if col.a >= SOLID:
			inked(out)

	func line(x1: float, y1: float, x2: float, y2: float, col: Color, width: float) -> void:
		var a := at(x1, y1)
		var b := at(x2, y2)
		if width >= 3.0 and col.a >= SOLID:   # a shaft or a strap: inked down both sides
			ci.draw_line(a, b, INK, width + PEN * 1.4, true)
			ci.draw_circle(a, width * 0.5 + PEN * 0.7, INK)
			ci.draw_circle(b, width * 0.5 + PEN * 0.7, INK)
		ci.draw_line(a, b, col, width, true)
		ci.draw_circle(a, width * 0.5, col)
		ci.draw_circle(b, width * 0.5, col)
		if width >= 3.0 and col.a >= SOLID:
			var lit := (b - a).orthogonal().normalized() * width * 0.25
			if lit.dot(Vector2(-1, -1)) < 0.0:
				lit = -lit
			ci.draw_line(a + lit, b + lit, Color(LIT, 0.22), maxf(1.0, width * 0.25), true)

	func circ(x: float, y: float, r: float, col: Color) -> void:
		ci.draw_circle(at(x, y), r, col)
		if col.a >= SOLID and r >= 2.5:
			ci.draw_arc(at(x, y), r, 0.0, TAU, 28, INK, PEN, true)
			ci.draw_arc(at(x, y), r * 0.62, PI * 1.05, PI * 1.5, 8, LIT, PEN, true)

	func ring(x: float, y: float, r: float, col: Color, width: float) -> void:
		ci.draw_arc(at(x, y), r, 0, TAU, 32, col, width, true)

	func rect(x: float, y: float, rw: float, rh: float, col: Color) -> void:
		var box := Rect2(at(x, y), Vector2(rw * w, rh * h)).abs()
		if col.a < SOLID or minf(box.size.x, box.size.y) < 3.0:
			ci.draw_rect(box, col)
			return
		UiKit.rounded(ci, box, col, minf(3.0, minf(box.size.x, box.size.y) * 0.3), INK, 1.0)
		ci.draw_line(box.position + Vector2(2.5, 1.6), Vector2(box.end.x - 2.5, box.position.y + 1.6), LIT, 1.0, true)

	func ellipse(cx: float, cy: float, rx: float, ry: float, rot: float, col: Color) -> void:
		var out := PackedVector2Array()
		var c := at(cx, cy)
		for i in 24:
			var a := TAU * i / 24.0
			out.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
		ci.draw_colored_polygon(out, col)
		if col.a >= SOLID and minf(rx, ry) >= 2.5:
			inked(out)

	## The upper half of a circle (canvas angles PI to 2 PI), then on through the given points.
	func dome(cx: float, cy: float, r: float, then: Array, col: Color) -> void:
		var out := PackedVector2Array()
		var c := at(cx, cy)
		for i in 17:
			var a := PI + PI * i / 16.0
			out.append(c + Vector2(cos(a), sin(a)) * r)
		for q in then:
			out.append(at(q[0], q[1]))
		ci.draw_colored_polygon(out, col)
		if col.a >= SOLID:
			inked(out)

	func curve(a: Vector2, ctrl: Vector2, b: Vector2, col: Color, width: float) -> void:
		var pts := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			pts.append(at(a.x, a.y).lerp(at(ctrl.x, ctrl.y), t).lerp(at(ctrl.x, ctrl.y).lerp(at(b.x, b.y), t), t))
		ci.draw_polyline(pts, col, width, true)

	func shaft(top: float) -> void:
		line(0.5, top, 0.5, 1.0 - e, WOOD, 4)

	func paint(kind: String, col: Color, opt: Dictionary, own_colour: bool) -> void:
		var shade := Color(0, 0, 0, 0.25)
		match kind:
			"sword":
				var bw: float = float(opt.get("bw", 0.08)) * 40.0 / w
				var gy := 1.0 - 15.0 / h
				poly([[0.5 - bw, gy], [0.5 - bw, py(12)], [0.5, py(4)], [0.5 + bw, py(12)], [0.5 + bw, gy]], col if own_colour else STEEL)
				line(0.5, py(12), 0.5, gy, Color(0, 0, 0, 0.2), 1)
				line(0.5 - 9.0 / w, gy, 0.5 + 9.0 / w, gy, DARK, 3)
				line(0.5, gy, 0.5, 1.0 - 7.0 / h, LEATHER, 4)
				circ(0.5, 1.0 - 5.0 / h, 3, DARK)
			"axe":
				shaft(e)
				poly([[0.5, py(8)], [0.86, py(5)], [0.9, py(24)], [0.5, py(19)]], STEEL)
				if opt.get("beard", false):
					poly([[0.6, py(19)], [0.86, py(24)], [0.72, py(40)], [0.6, py(30)]], STEEL)
			"halberd":
				shaft(py(12))
				poly([[0.5, py(2)], [0.58, py(16)], [0.42, py(16)]], STEEL)
				poly([[0.5, py(14)], [0.9, py(9)], [0.96, py(36)], [0.5, py(28)]], STEEL)
				poly([[0.5, py(18)], [0.16, py(22)], [0.24, py(30)], [0.5, py(26)]], DARK)
			"club":
				poly([[0.44, 1.0 - e], [0.56, 1.0 - e], [0.66, 0.14], [0.34, 0.14]], WOOD)
				circ(0.5, 0.14, 6.5, WOOD)
			"staff":
				line(0.5, e, 0.5, 1.0 - e, WOOD, 4.5)
				line(0.5, e, 0.5, py(14), DARK, 5)
				line(0.5, 1.0 - py(14), 0.5, 1.0 - e, DARK, 5)
			"mace":
				shaft(0.2)
				circ(0.5, py(12), 8, DARK)
				for i in 6:
					line(0.5, py(12), 0.5 + cos(i * 1.05) * 11.0 / w, (12.0 + sin(i * 1.05) * 11.0) / h, DARK, 3)
			"hammer":
				shaft(e)
				rect(0.3, py(6), 0.34, py(12), DARK)
				poly([[0.64, py(7)], [0.95, py(12)], [0.64, py(17)]], STEEL)
			"fork":
				shaft(py(22))
				for x in [0.35, 0.5, 0.65]:
					line(x, py(5), x, py(22), DARK, 2.5)
				line(0.35, py(22), 0.65, py(22), DARK, 2.5)
			"poleaxe":
				shaft(py(12))
				poly([[0.5, py(3)], [0.56, py(16)], [0.44, py(16)]], STEEL)
				poly([[0.5, py(16)], [0.86, py(12)], [0.9, py(32)], [0.5, py(27)]], STEEL)
				poly([[0.5, py(18)], [0.22, py(17)], [0.22, py(27)], [0.5, py(26)]], DARK)
			"bill":
				shaft(py(20))
				poly([[0.44, py(34)], [0.44, py(9)], [0.56, py(3)], [0.8, py(9)], [0.66, py(15)], [0.58, py(34)]], STEEL)
			"spear":
				shaft(py(18))
				poly([[0.5, py(3)], [0.62, py(15)], [0.5, py(24)], [0.38, py(15)]], STEEL)
				if opt.get("lugs", false):
					line(0.34, py(28), 0.66, py(28), DARK, 3)
			"shieldR":
				var sr := px * 0.5 - 6.0
				circ(0.5, 0.5, sr, col)
				ring(0.5, 0.5, sr, col.darkened(0.45), 2.5)
				if not opt.get("steel", false):
					for x in [0.36, 0.64]:
						line(x, 0.5 - sr / h * 0.9, x, 0.5 + sr / h * 0.9, col.darkened(0.3), 1.5)   # planks
				circ(0.5, 0.5, 6.0, STEEL)
			"shieldH":
				poly([[0.14, 0.1], [0.86, 0.1], [0.86, 0.5], [0.5, 0.92], [0.14, 0.5]], col)
				for seg in [[0.14, 0.1, 0.86, 0.1], [0.86, 0.1, 0.86, 0.5], [0.86, 0.5, 0.5, 0.92], [0.5, 0.92, 0.14, 0.5], [0.14, 0.5, 0.14, 0.1]]:
					line(seg[0], seg[1], seg[2], seg[3], col.darkened(0.45), 2.5)
			"shieldK":
				poly([[0.18, 0.2], [0.3, 0.08], [0.7, 0.08], [0.82, 0.2], [0.82, 0.45], [0.5, 0.95], [0.18, 0.45]], col)
				for seg in [[0.18, 0.2, 0.3, 0.08], [0.3, 0.08, 0.7, 0.08], [0.7, 0.08, 0.82, 0.2], [0.82, 0.2, 0.82, 0.45], [0.82, 0.45, 0.5, 0.95], [0.5, 0.95, 0.18, 0.45], [0.18, 0.45, 0.18, 0.2]]:
					line(seg[0], seg[1], seg[2], seg[3], col.darkened(0.45), 2.5)
				circ(0.5, 0.36, 4.0, STEEL)
			"helm":
				dome(0.5, 0.55, px * 0.3, [[0.8, 0.72], [0.2, 0.72]], col)
				if opt.get("nasal", false):
					line(0.5, 0.5, 0.5, 0.86, DARK, 4)
				else:
					line(0.1, 0.73, 0.9, 0.73, DARK, 4)
				if opt.get("closed", false):
					poly([[0.3, 0.56], [0.7, 0.56], [0.62, 0.9], [0.38, 0.9]], col)
					line(0.34, 0.62, 0.66, 0.62, Color("#0a0a0a"), 2.5)
			"ghelm":
				rect(0.24, 0.22, 0.52, 0.64, col)
				rect(0.2, 0.16, 0.6, 0.08, DARK)
				line(0.3, 0.46, 0.7, 0.46, Color("#0a0a0a"), 3)
				line(0.5, 0.46, 0.5, 0.84, DARK, 2)
				for o in [0.36, 0.64]:
					for y in [0.6, 0.7]:
						circ(o, y, 1.3, Color("#0a0a0a"))
			"coif":
				dome(0.5, 0.48, px * 0.31, [[0.84, 0.88], [0.16, 0.88]], col)
				circ(0.5, 0.52, px * 0.16, Color("#1a1612"))
			"torso":
				if opt.get("arms", false):
					poly([[0.26, 0.14], [0.4, 0.08], [0.6, 0.08], [0.74, 0.14], [0.94, 0.4], [0.78, 0.48], [0.72, 0.36], [0.72, 0.92], [0.28, 0.92], [0.28, 0.36], [0.22, 0.48], [0.06, 0.4]], col)
				else:
					poly([[0.26, 0.12], [0.4, 0.08], [0.6, 0.08], [0.74, 0.12], [0.76, 0.3], [0.72, 0.36], [0.72, 0.92], [0.28, 0.92], [0.28, 0.36], [0.24, 0.3]], col)
				line(0.5, 0.1, 0.5, 0.92, shade, 1.5)
			"legs":
				poly([[0.22, 0.1], [0.78, 0.1], [0.8, 0.92], [0.56, 0.92], [0.5, 0.34], [0.44, 0.92], [0.2, 0.92]], col)
			"bag":
				poly([[0.22, 0.3], [0.78, 0.3], [0.88, 0.88], [0.12, 0.88]], col)
				poly([[0.36, 0.14], [0.64, 0.14], [0.7, 0.3], [0.3, 0.3]], col)
				line(0.3, 0.3, 0.7, 0.3, Color(0, 0, 0, 0.4), 2.5)
			"belt":
				line(0.05, 0.5, 0.95, 0.5, col, 9 if h > 50 else 7)
				ci.draw_rect(Rect2(at(0.44, 0.5) - Vector2(0, 7), Vector2(0.12 * w, 14)), Color("#8d9399"), false, 2)
				for i in (2 if int(opt.get("cw", 3)) > 3 else 1):
					rect(0.14 + i * 0.56, 0.5, 0.14, 0.3 if h > 50 else 0.34, col)
				if int(opt.get("ch", 1)) > 1:
					rect(0.14, 0.14, 0.16, 0.22, col)
					rect(0.7, 0.14, 0.16, 0.22, col)
			"bandage":
				rect(0.22, 0.34, 0.56, 0.34, LINEN)
				ring(0.5, 0.51, 4, Color("#a09880"), 1.5)
				line(0.78, 0.4, 0.9, 0.62, LINEN, 4)
			"strap":
				ring(0.44, 0.54, 9, Color("#5a3d25"), 4.5)
				line(0.56, 0.22, 0.82, 0.8, WOOD, 3.5)
			"jar":
				rect(0.26, 0.34, 0.48, 0.48, col if own_colour else Color("#7a5a3c"))
				rect(0.3, 0.24, 0.4, 0.12, Color("#4f6a3a"))
			"splint":
				line(0.32, 0.12, 0.32, 0.88, WOOD, 4)
				line(0.68, 0.12, 0.68, 0.88, WOOD, 4)
				for y in [0.25, 0.5, 0.75]:
					line(0.26, y, 0.74, y, LINEN, 3)
			"roll":
				rect(0.26, 0.14, 0.48, 0.72, Color("#6a4a2e"))
				for y in [0.3, 0.7]:
					line(0.24, y, 0.76, y, LINEN, 2.5)
				line(0.4, 0.38, 0.4, 0.62, STEEL, 1.5)
				line(0.5, 0.38, 0.5, 0.62, STEEL, 1.5)
				line(0.6, 0.4, 0.6, 0.6, STEEL, 2.5)
			"bark":
				for q in [[0.3, -0.2], [0.5, 0.1], [0.68, -0.1]]:
					var c := at(q[0], 0.5)
					var a: float = q[1]
					var corners := PackedVector2Array([c + Vector2(-4, -13).rotated(a), c + Vector2(4, -13).rotated(a), c + Vector2(4, 13).rotated(a), c + Vector2(-4, 13).rotated(a)])
					ci.draw_colored_polygon(corners, Color("#7a5a3c"))
			"mug":
				rect(0.24, 0.3, 0.42, 0.5, WOOD)
				ring(0.74, 0.54, 6, WOOD, 3)
				rect(0.24, 0.24, 0.42, 0.08, LINEN)
			"vial":
				rect(0.38, 0.36, 0.24, 0.5, Color("#5a7a8a"))
				rect(0.42, 0.2, 0.16, 0.16, WOOD)
			"skin":
				ellipse(0.5, 0.6, w * 0.32, h * 0.3, 0, Color("#6a4a2e"))
				rect(0.42, 0.1, 0.16, 0.24, Color("#6a4a2e"))
				rect(0.4, 0.08, 0.2, 0.06, Color("#2a1f16"))
				line(0.3, 0.3, 0.7, 0.3, Color("#a08a58"), 2)
			"bread":
				ellipse(0.5, 0.56, px * 0.36, px * 0.24, 0, Color("#5c4026"))
				line(0.36, 0.46, 0.44, 0.6, Color("#3a2816"), 2)
				line(0.54, 0.44, 0.62, 0.58, Color("#3a2816"), 2)
			"apple":
				circ(0.4, 0.6, 9, Color("#8a3a2a"))
				circ(0.64, 0.56, 8, Color("#7a8a3a"))
				line(0.4, 0.38, 0.44, 0.28, WOOD, 2)
			"cheese":
				poly([[0.14, 0.7], [0.86, 0.46], [0.86, 0.7]], Color("#c8a84a"))
				poly([[0.14, 0.7], [0.86, 0.46], [0.6, 0.34]], Color("#d8bc5e"))
				circ(0.6, 0.6, 2, Color("#a8883a"))
				circ(0.74, 0.56, 1.6, Color("#a8883a"))
			"fish":
				for y in [0.36, 0.62]:
					ellipse(0.46, y, w * 0.3, h * 0.07, 0, Color("#6a6a5a"))
					poly([[0.76, y], [0.92, y - 0.08], [0.92, y + 0.08]], Color("#6a6a5a"))
					circ(0.24, y - 0.01, 1.2, Color("#111111"))
			"meat":
				ellipse(0.5, 0.55, px * 0.34, px * 0.22, -0.3, col)
				line(0.3, 0.62, 0.66, 0.46, Color("#e0d0c0"), 2.5)
			"turnip":
				circ(0.5, 0.6, px * 0.24, col)
				poly([[0.5, 0.95], [0.44, 0.8], [0.56, 0.8]], col)
				line(0.5, 0.38, 0.36, 0.14, Color("#4f6a34"), 3)
				line(0.5, 0.38, 0.64, 0.14, Color("#4f6a34"), 3)
			"grain":
				poly([[0.24, 0.22], [0.76, 0.22], [0.86, 0.92], [0.14, 0.92]], col)
				poly([[0.38, 0.08], [0.62, 0.08], [0.68, 0.22], [0.32, 0.22]], col)
				line(0.3, 0.22, 0.7, 0.22, Color(0, 0, 0, 0.4), 2.5)
				for o in [0.36, 0.5, 0.64]:
					circ(o, 0.6, 2, Color("#6f5a2e"))
			"plank":
				rect(0.3, 0.06, 0.4, 0.88, col)
				for o in [0.4, 0.5, 0.6]:
					line(o, 0.1, o, 0.9, Color(0, 0, 0, 0.22), 1)
				circ(0.5, 0.3, 2.5, Color(0, 0, 0, 0.35))
			"nails":
				for o in [-0.16, 0.0, 0.16]:
					line(0.5 + o, 0.3, 0.5 + o * 0.4, 0.8, col, 2)
					line(0.44 + o, 0.3, 0.56 + o, 0.3, col, 2.5)
			"ingot":
				poly([[0.2, 0.7], [0.3, 0.4], [0.7, 0.4], [0.8, 0.7]], col)
				poly([[0.3, 0.4], [0.36, 0.32], [0.76, 0.32], [0.7, 0.4]], Color("#7a8087"))
			"rag":
				poly([[0.18, 0.3], [0.5, 0.2], [0.84, 0.34], [0.74, 0.62], [0.86, 0.8], [0.5, 0.72], [0.3, 0.84], [0.24, 0.6]], col)
				line(0.32, 0.42, 0.68, 0.46, Color(0, 0, 0, 0.2), 1.5)
			"rope":
				for i in 4:
					ring(0.5, 0.3 + i * 0.13, 9, Color("#8a7648") if i % 2 else col, 3.5)
			"herb":
				for o in [-0.2, 0.0, 0.2]:
					line(0.5, 0.9, 0.5 + o, 0.3, Color("#4f6a34"), 2)
					circ(0.5 + o, 0.26, 4, Color("#e0dcc8"))
			"hide":
				poly([[0.1, 0.2], [0.3, 0.28], [0.5, 0.16], [0.7, 0.28], [0.9, 0.2], [0.84, 0.5], [0.92, 0.8], [0.7, 0.72], [0.5, 0.86], [0.3, 0.72], [0.08, 0.8], [0.16, 0.5]], col)
			"coal":
				circ(0.38, 0.6, 7, col)
				circ(0.6, 0.5, 8, Color("#1c1a18"))
				circ(0.54, 0.7, 5, Color("#34322e"))
			"flint":
				poly([[0.22, 0.7], [0.34, 0.34], [0.52, 0.26], [0.6, 0.66], [0.4, 0.8]], col)
				ci.draw_arc(at(0.72, 0.5), 7, 0.6, 5.6, 16, STEEL, 3, true)
			"stone":
				rect(0.16, 0.36, 0.68, 0.3, col)
				rect(0.16, 0.36, 0.68, 0.08, Color(1, 1, 1, 0.18))
			"toolh":
				line(0.5, 0.3, 0.5, 0.94, WOOD, 4)
				rect(0.26, 0.12, 0.48, 0.2, DARK)
				poly([[0.26, 0.12], [0.14, 0.08], [0.14, 0.2], [0.26, 0.32]], DARK)
			"saw":
				line(0.3, 0.06, 0.3, 0.94, WOOD, 3)
				line(0.7, 0.06, 0.7, 0.94, WOOD, 3)
				line(0.3, 0.1, 0.7, 0.1, WOOD, 3)
				line(0.3, 0.5, 0.7, 0.5, WOOD, 2)
				line(0.3, 0.9, 0.7, 0.9, STEEL, 2)
				for i in 6:
					line(0.33 + i * 0.06, 0.9, 0.36 + i * 0.06, 0.93, STEEL, 1)
			"tongs":
				line(0.36, 0.08, 0.6, 0.94, DARK, 3)
				line(0.64, 0.08, 0.4, 0.94, DARK, 3)
				circ(0.5, 0.46, 2.5, STEEL)
			"needle":
				line(0.3, 0.8, 0.72, 0.22, STEEL, 1.6)
				ring(0.74, 0.2, 2, STEEL, 1)
				line(0.26, 0.3, 0.52, 0.72, WOOD, 4)
				line(0.52, 0.72, 0.6, 0.86, STEEL, 1.6)
			"coin":
				circ(0.4, 0.6, 8, Color("#8f8f88"))
				circ(0.6, 0.46, 8, col)
				ring(0.6, 0.46, 8, Color("#77776f"), 1.5)
			"tally":
				line(0.3, 0.84, 0.7, 0.16, col, 5)
				for i in 4:
					line(0.36 + i * 0.08, 0.62 - i * 0.12, 0.46 + i * 0.08, 0.68 - i * 0.12, Color("#2a1f16"), 1.5)
			"ring":
				ring(0.5, 0.56, 8, col, 3.5)
				circ(0.5, 0.32, 3.5, col)
			"beads":
				for i in 12:
					circ(0.5 + cos(i * 0.52) * 0.28, 0.5 + sin(i * 0.52) * 0.28, 2.6, col)
				line(0.5, 0.78, 0.5, 0.94, col, 2)
				line(0.42, 0.86, 0.58, 0.86, col, 2)
			"comb":
				rect(0.2, 0.28, 0.6, 0.16, col)
				for i in 8:
					line(0.24 + i * 0.075, 0.44, 0.24 + i * 0.075, 0.76, col, 1.6)
			"candle":
				rect(0.4, 0.22, 0.2, 0.62, col)
				rect(0.24, 0.84, 0.52, 0.08, col)
				circ(0.5, 0.16, 2.6, Color("#d8a84a"))
			"goblet":
				poly([[0.24, 0.2], [0.76, 0.2], [0.6, 0.52], [0.4, 0.52]], col)
				line(0.5, 0.52, 0.5, 0.8, col, 3)
				line(0.32, 0.82, 0.68, 0.82, col, 4)
			"cross":
				line(0.5, 0.08, 0.5, 0.92, col, 6)
				line(0.24, 0.3, 0.76, 0.3, col, 6)
				circ(0.5, 0.3, 3, Color("#8a1c2a"))
			"dish":
				circ(0.5, 0.5, px * 0.36, col)
				ring(0.5, 0.5, px * 0.24, Color("#9a9a92"), 2)
				ring(0.5, 0.5, px * 0.36, Color("#8a8a82"), 2)
			"tapestry":
				rect(0.2, 0.06, 0.6, 0.84, col)
				for i in 5:
					line(0.24 + i * 0.13, 0.9, 0.24 + i * 0.13, 0.97, Color("#c8a83a"), 2)
				ring(0.5, 0.34, 9, Color("#c8a83a"), 2)
				poly([[0.36, 0.56], [0.64, 0.56], [0.5, 0.78]], Color("#2a3f5a"))
			"banner":
				line(0.08, 0.1, 0.08, 0.95, WOOD, 3)
				poly([[0.1, 0.12], [0.92, 0.12], [0.92, 0.78], [0.62, 0.62], [0.1, 0.78]], col)
				line(0.3, 0.3, 0.72, 0.3, Color("#2a2a2a"), 4)
				line(0.3, 0.46, 0.72, 0.46, Color("#2a2a2a"), 4)
			"seal":
				circ(0.5, 0.5, px * 0.32, col)
				ring(0.5, 0.5, px * 0.24, Color("#2a0a08"), 2)
				line(0.42, 0.42, 0.58, 0.58, Color("#2a0a08"), 2)
				line(0.58, 0.42, 0.42, 0.58, Color("#2a0a08"), 2)
			"wheel":
				ring(0.5, 0.5, px * 0.4, col, 5)
				for i in 8:
					var a := i * PI / 4.0
					ci.draw_line(at(0.5, 0.5), at(0.5, 0.5) + Vector2(cos(a), sin(a)) * px * 0.38, WOOD, 2.5, true)
				circ(0.5, 0.5, px * 0.09, Color("#33271c"))
			"box":
				rect(0.12, 0.3, 0.76, 0.5, col)
				poly([[0.12, 0.3], [0.5, 0.1], [0.88, 0.3]], col)
				line(0.5, 0.34, 0.5, 0.76, Color("#5a4410"), 2)
				line(0.38, 0.5, 0.62, 0.5, Color("#5a4410"), 2)
			"pouch":
				circ(0.5, 0.62, px * 0.26, col)
				poly([[0.38, 0.2], [0.62, 0.2], [0.56, 0.4], [0.44, 0.4]], col)
				line(0.38, 0.38, 0.62, 0.38, LINEN, 2)
			"cloth":
				rect(0.08, 0.28, 0.84, 0.44, col)
				for i in range(1, 5):
					line(0.08 + i * 0.17, 0.3, 0.08 + i * 0.17, 0.7, Color(0, 0, 0, 0.25), 1.5)
			"book":
				rect(0.2, 0.14, 0.6, 0.72, col)
				rect(0.74, 0.17, 0.06, 0.66, Color("#c9bf9f"))
				line(0.34, 0.3, 0.62, 0.3, Color("#b89a3e"), 1.5)
				line(0.34, 0.38, 0.62, 0.38, Color("#b89a3e"), 1.5)
			"scroll":
				rect(0.24, 0.16, 0.52, 0.68, col)
				line(0.2, 0.16, 0.8, 0.16, Color("#a89a78"), 4)
				line(0.2, 0.84, 0.8, 0.84, Color("#a89a78"), 4)
				for y in [0.32, 0.42, 0.52]:
					line(0.32, y, 0.68, y, Color(0.24, 0.16, 0.08, 0.6), 1.2)
				circ(0.6, 0.7, 4, Color("#8a1c14"))
			"keyring":
				ring(0.5, 0.34, 9, Color("#8a8f94"), 2.5)
				for o in [-0.2, 0.0, 0.2]:
					line(0.5 + o * 0.4, 0.5, 0.5 + o, 0.86, Color("#8a8f94"), 2.5)
					line(0.5 + o, 0.8, 0.58 + o, 0.8, Color("#8a8f94"), 2)
			"key":
				ring(0.5, 0.26, 7, Color("#8a8f94"), 3)
				line(0.5, 0.4, 0.5, 0.88, Color("#8a8f94"), 3)
				line(0.5, 0.76, 0.66, 0.76, Color("#8a8f94"), 3)
				line(0.5, 0.88, 0.62, 0.88, Color("#8a8f94"), 3)
			_:
				rect(0.25, 0.25, 0.5, 0.5, Color("#777777"))
