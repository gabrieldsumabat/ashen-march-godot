class_name BodyPanel
extends Control
## The body drawn large (BodyFigure), each part's health in numbers, and what is wrong with it.

var body: Body


func _init(b: Body = null) -> void:
	body = b
	custom_minimum_size = Vector2(300, 196)


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if body == null:
		return
	BodyFigure.draw_leaf(self, Vector2(14, 12), 1.2)
	BodyFigure.draw_figure(self, body, Vector2(14, 12), 1.2, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
	BodyFigure.draw_numbers(self, body, Vector2(112, 14), 13)
	var y := 150.0
	for s in BodyFigure.states(body):
		draw_string(ThemeDB.fallback_font, Vector2(112, y), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.COMPACT, s[1])
		y += 18.0
