class_name TraderFace
extends Control
## A trader's face, wherever the camp shows one: the day's greeting, a quest's card, a rumour, a
## conversation. Every face is their live portrait (PortraitStudio: one render per trader however
## many times it is on screen) in a frame of their colour; talking and moods go through here too
## (set_talking, set_mood), so the faces change in one place.

static var _locket: ShaderMaterial

var trader_id := ""
var _size := 48.0


## A face of a given size (square).
static func make(id: String, px: float) -> TraderFace:
	var f := TraderFace.new()
	f.trader_id = id
	f._size = px
	f.custom_minimum_size = Vector2(px, px)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.tooltip_text = TraderDb.get_trader(id).get("name", id)
	var live := PortraitStudio.texture(id)
	if live:
		var pic := TextureRect.new()
		pic.texture = live
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.add_child(pic)
		var frame := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = Palette.trader(id).darkened(0.2)
		sb.set_border_width_all(maxi(2, roundi(px * 0.05)))
		sb.set_corner_radius_all(roundi(px * 0.5))
		sb.anti_aliasing = true
		pic.material = _round()
		frame.add_theme_stylebox_override("panel", sb)
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.add_child(frame)
	return f


## Cuts a face to a round, as a portrait in a locket is: everything outside the circle is clear.
static func _round() -> ShaderMaterial:
	if _locket == null:
		var cut := Shader.new()
		cut.code = "shader_type canvas_item;\nvoid fragment() {\n\tCOLOR = texture(TEXTURE, UV);\n\tCOLOR.a *= 1.0 - smoothstep(0.47, 0.5, distance(UV, vec2(0.5)));\n}\n"
		_locket = ShaderMaterial.new()
		_locket.shader = cut
	return _locket


## Their mouth moves while their words come.
static func set_talking(id: String, on: bool) -> void:
	PortraitStudio.set_talking(id, on)


## Their brows and mouth for a mood (PeopleDb.MOODS).
static func set_mood(id: String, mood: String) -> void:
	PortraitStudio.set_mood(id, mood)


## Without a live face (an id with no portrait): their initial in a frame of their colour.
func _draw() -> void:
	var col := Palette.trader(trader_id)
	var r := Rect2(Vector2.ZERO, Vector2(_size, _size))
	if get_child_count() == 0:
		UiKit.rounded(self, r, Palette.PANEL_HI, _size * 0.5, col.darkened(0.2), maxf(2.0, _size * 0.05))
		var font := get_theme_default_font()
		var px := int(_size * 0.5)
		var letter := str(TraderDb.get_trader(trader_id).get("name", "?")).trim_prefix("Brother ").trim_prefix("Sergeant ").left(1)
		var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(font, Vector2((_size - w) * 0.5, _size * 0.5 + px * 0.35), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
