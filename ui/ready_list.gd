class_name ReadyList
extends VBoxContainer
## What you would go up with, a line to each thing that decides how a raid goes (ReadyCheck):
## a seal in the line's colour (green: in hand, amber: lacking, red: do not go like this), its
## name, and the one short line on it.

const SEAL := {ReadyCheck.GOOD: Palette.GOOD, ReadyCheck.WARN: Palette.WARN, ReadyCheck.BAD: Palette.BAD}


func _init(lines: Array[Dictionary], px := TextSize.SMALL) -> void:
	add_theme_constant_override("separation", UiSpace.TIGHT)
	for line in lines:
		var row := UiKit.hbox(UiSpace.GAP)
		row.add_child(Seal.new(str(line.state), px + 5.0))
		var what := UiKit.label(str(line.what), px, Palette.TEXT)
		what.custom_minimum_size.x = px * 8.5
		row.add_child(what)
		row.add_child(UiKit.label(str(line.says), px, (SEAL[line.state] as Color).lightened(0.25) if line.state != ReadyCheck.GOOD else Palette.TEXT_DIM, true))
		add_child(row)


## A small wax seal: a tick pressed into green wax, a bar into amber, a cross into red.
class Seal:
	extends Control
	var state := ReadyCheck.GOOD

	func _init(of_state: String, px: float) -> void:
		state = of_state
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		var wax: Color = ReadyList.SEAL[state]
		draw_circle(c, r, wax.darkened(0.45))
		draw_arc(c, r - 1.0, 0.0, TAU, 20, wax.darkened(0.1), 1.5, true)
		var ink := wax.lightened(0.35)
		match state:
			ReadyCheck.GOOD:
				draw_polyline(PackedVector2Array([c + Vector2(-r * 0.45, 0.0), c + Vector2(-r * 0.1, r * 0.38), c + Vector2(r * 0.5, -r * 0.38)]), ink, 2.0, true)
			ReadyCheck.WARN:
				draw_line(c + Vector2(-r * 0.45, 0.0), c + Vector2(r * 0.45, 0.0), ink, 2.0, true)
			_:
				draw_line(c + Vector2(-r * 0.4, -r * 0.4), c + Vector2(r * 0.4, r * 0.4), ink, 2.0, true)
				draw_line(c + Vector2(-r * 0.4, r * 0.4), c + Vector2(r * 0.4, -r * 0.4), ink, 2.0, true)
