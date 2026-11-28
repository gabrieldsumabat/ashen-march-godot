class_name UiKit
extends RefCounted
## Builders for the code-made UI, so every screen shares one look.


static func panel_style(bg := Palette.PANEL, border := Palette.BORDER, border_px := 1, radius := 4, left_stripe := Color.TRANSPARENT) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_px)
	if left_stripe.a > 0.0:
		sb.border_width_left = 5
		sb.border_color = left_stripe
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func panel(bg := Palette.PANEL, border := Palette.BORDER, stripe := Color.TRANSPARENT) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style(bg, border, 1, 4, stripe))
	return p


static func label(text: String, px := 15, col := Palette.TEXT, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # wrapped text in a row takes the room it is given, not none
	return l


static func button(text: String, accent := Palette.EMBER, px := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_color", Palette.TEXT)
	b.add_theme_color_override("font_disabled_color", Palette.TEXT_FAINT)
	b.add_theme_stylebox_override("normal", panel_style(Palette.PANEL_HI, accent.darkened(0.35)))
	b.add_theme_stylebox_override("hover", panel_style(Palette.PANEL_HI.lightened(0.08), accent))
	b.add_theme_stylebox_override("pressed", panel_style(accent.darkened(0.55), accent))
	b.add_theme_stylebox_override("disabled", panel_style(Palette.PANEL, Palette.BORDER.darkened(0.3)))
	b.add_theme_stylebox_override("focus", panel_style(Palette.PANEL_HI, accent))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


## A button for something you may or may not do now: in its colour when you can, greyed out with
## why not (its tooltip) when you can't.
static func act(text: String, why: String, accent := Palette.GOOD, px := 13) -> Button:
	var b := button(text, accent if why == "" else Palette.BORDER, px)
	b.disabled = why != ""
	b.tooltip_text = why
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## A line to type in, in the panels' look.
static func field(text: String, hint := "", px := 15) -> LineEdit:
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


static func hbox(gap := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func vbox(gap := 6) -> VBoxContainer:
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
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
		var col := colour if colour.a > 0.0 else Palette.meter(frac)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * frac, size.y)), col)
		draw_rect(Rect2(Vector2.ZERO, size), Palette.BORDER, false, 1.0)
		if caption != "":
			var f := get_theme_default_font()
			draw_string(f, Vector2(6, size.y * 0.5 + 5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Palette.TEXT)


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
			draw_rect(Rect2(0, 2, size.x, 8), Color(0, 0, 0, 0.4))
			draw_rect(Rect2(0, 2, size.x * frac, 8), colour)
			return
		for i in need:
			var r := Rect2(i * 13.0, 1, 10, 10)
			if i < have:
				draw_rect(r, colour)
			else:
				draw_rect(r, colour.darkened(0.4), false, 1.5)
