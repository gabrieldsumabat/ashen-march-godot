extends Control
## The five traders' faces side by side, shown the way the camp shows them (PortraitStudio), all
## talking, each in a different mood, the moods moving on every few seconds.
##   --mood=sly (everyone in one mood)   --quiet (nobody talks)   --mood-every=1.8 (seconds a mood holds)
##   --only=osric (one face, close up, rendered at 800 px)
##   godot --path . res://scenes/face_check.tscn -- --shot=shots/faces.png --wait=60

const SHOWN := 300.0
const CLOSE := 800

var _ids: Array[String] = []
var _moods: Array[String] = []
var _labels: Array[Label] = []
var _fixed := ""
var _quiet := false
var _every := 1.8
var _time := 0.0
var _round := -1
var _shown := SHOWN


func _ready() -> void:
	_fixed = Args.text("--mood", "")
	_quiet = Args.has("--quiet")
	_every = Args.number("--mood-every", _every)
	_ids = Faces.ids()
	if Args.given("--only"):
		_ids = [Args.text("--only")]
		_shown = CLOSE
	for m: String in Faces.MOODS:
		_moods.append(m)
	PortraitStudio.attach(self)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.055, 0.045)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiSpace.APART)
	centre.add_child(row)
	for id in _ids:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", UiSpace.TIGHT)
		row.add_child(col)
		var face := TextureRect.new()
		face.custom_minimum_size = Vector2(_shown, _shown)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.texture = PortraitStudio.texture(id)
		if _shown == CLOSE:
			PortraitStudio.portrait(id).size = Vector2i(CLOSE, CLOSE)
		col.add_child(face)
		var trader: Dictionary = TraderDb.TRADERS.get(id, {})
		var name_label := Label.new()
		name_label.text = String(trader.get("name", id))
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", TextSize.LARGE)
		col.add_child(name_label)
		var mood_label := Label.new()
		mood_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mood_label.modulate = Color(0.75, 0.7, 0.6)
		col.add_child(mood_label)
		_labels.append(mood_label)
		PortraitStudio.set_talking(id, not _quiet)
	_turn_moods()


func _process(delta: float) -> void:
	_time += delta
	_turn_moods()


## Each face in its own mood (or everyone in --mood), moving on every _every seconds.
func _turn_moods() -> void:
	var r := floori(_time / _every)
	if r == _round:
		return
	_round = r
	for i in _ids.size():
		var m := _fixed if _fixed != "" else _moods[(i + r) % _moods.size()]
		PortraitStudio.set_mood(_ids[i], m)
		_labels[i].text = m + ("" if _quiet else ", talking")
