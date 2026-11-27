class_name TraderFace
extends Control
## A trader's face, wherever the camp shows one: the day's greeting, a quest's card, a rumour, a
## conversation. Every face comes from here, so whatever draws the faces changes in one place;
## talking and moods go through here too (set_talking, set_mood). Until the animated faces are in,
## a face is their colour and initial in a frame.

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
	return f


## Their mouth moves while their words come.
static func set_talking(_id: String, _on: bool) -> void:
	pass


## Their brows and mouth for a mood (PeopleDb.MOODS).
static func set_mood(_id: String, _mood: String) -> void:
	pass


func _draw() -> void:
	var col := Palette.trader(trader_id)
	var r := Rect2(Vector2.ZERO, Vector2(_size, _size))
	draw_rect(r, Palette.PANEL_HI)
	draw_rect(r, col.darkened(0.2), false, maxf(1.0, _size * 0.04))
	var font := get_theme_default_font()
	var px := int(_size * 0.5)
	var letter := str(TraderDb.get_trader(trader_id).get("name", "?")).trim_prefix("Brother ").trim_prefix("Sergeant ").left(1)
	var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, Vector2((_size - w) * 0.5, _size * 0.5 + px * 0.35), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
