class_name UiKit
extends RefCounted
## Builders for the code-made UI, so every screen shares one look: the inside of a book of
## hours kept in a cellar. Panels are boards of old oak framed in tarnished brass, with a thin
## rule of gold leaf inside the frame and a stud at each corner; headings are written in gold
## after a scribe's mark and ruled off; buttons are tooled leather, raised. Nothing is a bare
## square: every board, button, slot and tile has worn, rounded corners and stands a little off
## what is behind it (the user, of the UI itself: "shift away from the blocky style to match the
## new graphics direction"). The user (2026-12-01):
## "keep the medieval fantasy theme evident on the UI while making it much easier for the player
## to process whats going".


const ROUND := 10    # pixels a board's corners are worn round
const SMALL := 6     # and a button's, a slot's or a tile's

static var _boxes := {}


static func panel_style(bg := Palette.PANEL, border := Palette.BORDER, border_px := 1, radius := ROUND, left_stripe := Color.TRANSPARENT) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_px)
	if left_stripe.a > 0.0:
		sb.border_width_left = 5
		sb.border_color = left_stripe
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 6
	sb.anti_aliasing = true
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	return sb


## Draws a rounded shape on anything that draws: filled with a colour, or (fill transparent)
## only its edge. For the slots, tiles, trays and meters that draw themselves.
static func rounded(ci: CanvasItem, r: Rect2, fill: Color, radius := float(SMALL), edge := Color.TRANSPARENT, edge_px := 1.0) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var key := "%s %s %s %s" % [fill.to_html(), radius, edge.to_html(), edge_px]
	if not _boxes.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.draw_center = fill.a > 0.0
		sb.set_corner_radius_all(int(radius))
		sb.corner_detail = 5
		sb.anti_aliasing = true
		if edge.a > 0.0:
			sb.border_color = edge
			sb.set_border_width_all(int(edge_px))
		_boxes[key] = sb
	ci.draw_style_box(_boxes[key], r)


## Text with a dark outline round it, so it reads against bright sky and dark wood alike.
static func outlined(ci: CanvasItem, font: Font, at: Vector2, text: String, align: HorizontalAlignment, width: float, px: int, col: Color, outline_px := 3, shade := Palette.OUTLINE) -> void:
	ci.draw_string_outline(font, at, text, align, width, px, outline_px, shade)
	ci.draw_string(font, at, text, align, width, px, col)


static func panel(bg := Palette.PANEL, border := Palette.BORDER, stripe := Color.TRANSPARENT) -> PanelContainer:
	var p := Framed.new()
	p.add_theme_stylebox_override("panel", panel_style(bg, border, 2, ROUND, stripe))
	return p


## A heading's words alone, in gold after a scribe's mark: for a heading that shares its line.
static func title(text: String, px := TextSize.TITLE) -> Control:
	var row := hbox(7)
	row.add_child(Mark.new(px * 0.5))
	row.add_child(label(text, px, Palette.GILT))
	return row


## A heading on a line of its own: its words in gold after a scribe's mark, ruled off to the
## edge of the page, with a line under it saying what the section is for, if one is given.
static func heading(text: String, px := TextSize.TITLE, sub := "") -> Control:
	var row := title(text, px)
	row.add_child(Rule.new())
	if sub == "":
		return row
	var both := vbox(2)
	both.add_child(row)
	both.add_child(label(sub, 12, Palette.TEXT_DIM, true))
	return both


static func label(text: String, px := TextSize.BODY, col := Palette.TEXT, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # wrapped text in a row takes the room it is given, not none
	return l


static func button(text: String, accent := Palette.EMBER, px := TextSize.BODY) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_color", Palette.TEXT)
	b.add_theme_color_override("font_disabled_color", Palette.TEXT_FAINT)
	b.add_theme_stylebox_override("normal", _raised(Palette.PANEL_HI, accent.darkened(0.35), 3))
	b.add_theme_stylebox_override("hover", _raised(Palette.PANEL_HI.lightened(0.08), accent, 3))
	b.add_theme_stylebox_override("pressed", _raised(accent.darkened(0.55), accent, 1))
	b.add_theme_stylebox_override("disabled", _raised(Palette.PANEL, Palette.BORDER.darkened(0.45), 1))
	b.add_theme_stylebox_override("focus", _raised(Palette.PANEL_HI, accent, 3))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


## Tooled leather, standing proud of the board by its lower edge (less when pressed).
static func _raised(bg: Color, border: Color, proud: int) -> StyleBoxFlat:
	var sb := panel_style(bg, border, 1, SMALL)
	sb.shadow_size = 2 + proud
	sb.border_width_bottom = proud
	sb.content_margin_bottom = 8 + (3 - proud)
	sb.content_margin_top = 8 - (3 - proud)
	return sb


## A panel with a rule of gold leaf inside its frame and a stud at each corner.
class Framed:
	extends PanelContainer

	func _draw() -> void:
		var inner := Rect2(Vector2.ONE * 5.0, size - Vector2.ONE * 10.0)
		if inner.size.x < 40.0 or inner.size.y < 30.0:
			return
		UiKit.rounded(self, inner, Color.TRANSPARENT, UiKit.ROUND - 4.0, Color(Palette.GILT, 0.16), 1.0)
		var in_by := Vector2.ONE * 5.0
		for corner: Vector2 in [inner.position + in_by, Vector2(inner.end.x - in_by.x, inner.position.y + in_by.y), inner.end - in_by, Vector2(inner.position.x + in_by.x, inner.end.y - in_by.y)]:
			draw_circle(corner, 2.2, Color(Palette.GILT, 0.5))


## A scribe's mark before a heading: a lozenge of gold between two points of red.
class Mark:
	extends Control

	func _init(px := 10.0) -> void:
		custom_minimum_size = Vector2(px * 1.9, px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := size.y * 0.5
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r, 0), c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r)]), Palette.GILT)
		for side: float in [-1.0, 1.0]:
			draw_circle(c + Vector2(side * r * 1.55, 0.0), r * 0.3, Palette.RUBRIC)


## The rule that runs from a heading to the edge of the page: a line of gold thinning out.
class Rule:
	extends Control

	func _init() -> void:
		custom_minimum_size = Vector2(24, 8)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := size.y * 0.5
		var steps := 12
		for i in steps:
			var from := size.x * i / float(steps)
			draw_line(Vector2(from, y), Vector2(size.x * (i + 1) / float(steps), y), Color(Palette.GILT, 0.55 * (1.0 - i / float(steps))), 1.0)


## A button for something you may or may not do now: in its colour when you can, greyed out with
## why not (its tooltip) when you can't.
static func act(text: String, why: String, accent := Palette.GOOD, px := TextSize.SMALL) -> Button:
	var b := button(text, accent if why == "" else Palette.BORDER, px)
	b.disabled = why != ""
	b.tooltip_text = why
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## A line to type in, in the panels' look.
static func field(text: String, hint := "", px := TextSize.BODY) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = hint
	e.add_theme_font_size_override("font_size", px)
	e.add_theme_color_override("font_color", Palette.TEXT)
	e.add_theme_color_override("font_placeholder_color", Palette.TEXT_FAINT)
	e.add_theme_color_override("caret_color", Palette.EMBER)
	e.add_theme_stylebox_override("normal", panel_style(Palette.BG, Palette.BORDER))
	e.add_theme_stylebox_override("focus", panel_style(Palette.BG, Palette.EMBER))
	e.custom_minimum_size = Vector2(220, 36)
	return e


## A dimmed layer over the whole screen: what stands over it is all there is to look at.
static func dim(shade: Color) -> ColorRect:
	var d := ColorRect.new()
	d.color = shade
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return d


## A dimmed screen with a panel of the given width (and least height) in its middle, edged in
## `edge`: put what it says into `panel`.
class Modal:
	extends ColorRect
	var panel: PanelContainer

	func _init(shade: Color, edge: Color, width: float, height := 0.0) -> void:
		color = shade
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(center)
		panel = UiKit.panel(Palette.PANEL, edge)
		panel.custom_minimum_size = Vector2(width, height)
		center.add_child(panel)


static func hbox(gap := UiSpace.GAP) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func vbox(gap := UiSpace.CLOSE) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


## Scrolls to `to` as soon as the content is laid out, before it is drawn, so a redrawn page does
## not show at the top for a moment; tries a few layouts in case the content is still growing,
## then calls `then`.
static func restore_scroll(scroll: ScrollContainer, to: int, then := Callable()) -> void:
	var holder := []
	holder.append(func() -> void:
		scroll.scroll_vertical = to
		holder.append(true)
		if scroll.scroll_vertical >= to or holder.size() > 4:
			scroll.sort_children.disconnect(holder[0])
			if then.is_valid():
				then.call())
	scroll.sort_children.connect(holder[0])


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


## A horizontal meter coloured by how full it is (or a fixed colour), with a caption.
class Meter:
	extends Control
	var frac := 0.0
	var colour := Color.TRANSPARENT     # transparent: colour by fullness
	var caption := ""

	func _init(w := 180.0, h := 14.0) -> void:
		custom_minimum_size = Vector2(w, h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(have: float, need: float, text := "") -> void:
		frac = clampf(have / maxf(need, 0.0001), 0.0, 1.0)
		caption = text
		queue_redraw()

	func _draw() -> void:
		var round := size.y * 0.5
		UiKit.rounded(self, Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45), round)
		var col := colour if colour.a > 0.0 else Palette.meter(frac)
		if frac > 0.0:
			UiKit.rounded(self, Rect2(Vector2.ZERO, Vector2(maxf(size.x * frac, size.y), size.y)), col, round)
		UiKit.rounded(self, Rect2(Vector2.ZERO, size), Color.TRANSPARENT, round, Palette.BORDER, 1.0)
		if caption != "":
			var f := get_theme_default_font()
			draw_string(f, Vector2(6, size.y * 0.5 + 5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.FINE, Palette.TEXT)


## Progress as pips: filled ones in a colour, empty ones as outlines.
class Pips:
	extends Control
	var have := 0
	var need := 1
	var colour := Palette.GOLD

	func _init(h := 0, n := 1, col := Palette.GOLD) -> void:
		have = h
		need = n
		colour = col
		custom_minimum_size = Vector2(minf(n, 10) * 13.0, 12.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if need > 10:
			var frac := float(have) / float(need)
			UiKit.rounded(self, Rect2(0, 2, size.x, 8), Color(0, 0, 0, 0.4), 4.0)
			if frac > 0.0:
				UiKit.rounded(self, Rect2(0, 2, maxf(size.x * frac, 8.0), 8), colour, 4.0)
			return
		for i in need:
			var c := Vector2(i * 13.0 + 5.0, 6.0)
			if i < have:
				draw_circle(c, 5.0, colour)
			else:
				draw_arc(c, 4.2, 0.0, TAU, 16, colour.darkened(0.4), 1.5, true)
