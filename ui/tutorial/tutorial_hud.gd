class_name TutorialHud
extends Control
## What you see over the tutorial: the lesson in hand at the top (what the captain says, what to
## do with your own keys for it, how often you have done it), what is said to you in the fight
## under that, the day's goal, yourself and the man before you as the raid's HUD shows them
## (HudVitals: the figure of your body, your breath, his body), what your last blow came to, how
## far the way out is once the day is lost, and the words the scene ends on.

const LESSON_WIDE := 780.0
const TOP := 26.0
const SPEECH_WIDE := 820.0
const SPEECH_HIGH := 0.22         # of the screen's height, from the top
const SPEECH_LIFE := 9.0
const BAR_FRAME := 2.0
const BAR_LABEL_GAP := 12.0
const EVENT_HIGH := 0.64
const EVENT_WIDE := 400.0
const EVENT_SECONDS := 1.4
const CROSSHAIR_RADIUS := 2.0
const GOAL_Y := 44.0
const LEAVING_SIZE := Vector2(260, 10)
const LEAVING_HIGH := 0.72
const FADE_RATE := 0.6            # of full black a second, once the day is over

var scene: TutorialScene
var _lesson: PanelContainer
var _lesson_head: Label
var _says: Label
var _task: Label
var _done: Label
var _speech: PanelContainer
var _speech_who: Label
var _speech_line: Label
var _speech_t := SPEECH_LIFE
var _shade: ColorRect
var _end: VBoxContainer
var _fade_to := 0.0
var _drill: Drill
var _beat := 0.0


func setup(tutorial: TutorialScene) -> void:
	scene = tutorial
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_lesson()
	_build_speech()
	_build_end()
	Options.changed.connect(_reword)


func _build_lesson() -> void:
	_lesson = _top_panel(LESSON_WIDE, Palette.GILT)
	_lesson.position.y = TOP
	var v := UiKit.vbox(UiSpace.CLOSE)
	_lesson.add_child(v)
	_lesson_head = UiKit.label("", TextSize.SMALL, Palette.GILT)
	v.add_child(_lesson_head)
	_says = UiKit.label("", TextSize.LEAD, Palette.TEXT, true)
	v.add_child(_says)
	_task = UiKit.label("", TextSize.HEADING, Palette.WARN, true)
	v.add_child(_task)
	_done = UiKit.label("", TextSize.SMALL, Palette.TEXT_DIM)
	v.add_child(_done)
	_lesson.visible = false


func _build_speech() -> void:
	_speech = _top_panel(SPEECH_WIDE, Palette.BORDER)
	var v := UiKit.vbox(UiSpace.HAIR)
	_speech.add_child(v)
	_speech_who = UiKit.label("", TextSize.SMALL, Palette.GILT)
	v.add_child(_speech_who)
	_speech_line = UiKit.label("", TextSize.HEADING, Palette.TEXT, true)
	v.add_child(_speech_line)
	_speech.visible = false


func _build_end() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_end = UiKit.vbox(UiSpace.WIDE)
	_end.visible = false
	center.add_child(_end)


## A panel hung from the middle of the top of the screen, as wide as said, for text nobody clicks.
func _top_panel(wide: float, edge: Color) -> PanelContainer:
	var p := UiKit.panel(Color(Palette.PANEL, 0.86), edge)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.custom_minimum_size.x = wide
	add_child(p)
	return p


## The lesson in hand, from the drill: the captain's words and the task in the player's own keys.
func show_lesson(drill: Drill) -> void:
	_drill = drill
	_lesson.visible = true
	_reword()


func clear_lesson() -> void:
	_drill = null
	_lesson.visible = false


## What somebody says to you in the fight: the latest only, for a few seconds.
func speak(who: String, line: String) -> void:
	_speech_who.text = who
	_speech_line.text = line
	_speech_t = 0.0
	_speech.visible = true


## The words the scene ends on. away: you got out (the screen goes dark); else you fell.
func end_with(words: String, under: String, away: bool) -> void:
	clear_lesson()
	_speech.visible = false
	var big := UiKit.label(words, TextSize.BANNER, Palette.GOOD if away else Palette.BAD)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end.add_child(big)
	var small := UiKit.label(under, TextSize.HEADING, Palette.TEXT)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end.add_child(small)
	_end.visible = true
	_fade_to = 1.0 if away else 0.7


## The lesson's words again: a new lesson, or the player has changed their keys.
func _reword() -> void:
	if _drill == null or _drill.finished():
		return
	var l := _drill.lesson()
	_lesson_head.text = "%s · lesson %d of %d" % [Prologue.CAPTAIN, _drill.index + 1, Drill.LESSONS.size()]
	_says.text = str(l.says)
	_task.text = Drill.worded(str(l.task), _key_names(Drill.actions_in(str(l.task))))


static func _key_names(actions: Array[String]) -> Dictionary:
	var out := {}
	for action in actions:
		out[action] = Controls.keys_named(Options.settings.keys.get(action, []))
	return out


func _process(dt: float) -> void:
	size = get_viewport_rect().size
	_speech.position.y = size.y * SPEECH_HIGH
	_speech_t += dt
	_beat += dt
	if _speech_t >= SPEECH_LIFE:
		_speech.visible = false
	if _drill and not _drill.finished():
		var times := int(_drill.lesson().times)
		_done.text = "%d of %d" % [_drill.count, times] if times > 1 else ""
		_done.visible = times > 1
	_shade.color.a = move_toward(_shade.color.a, _fade_to, FADE_RATE * dt)
	queue_redraw()


func _draw() -> void:
	var player := scene.player if scene else null
	if player == null:
		return
	var font := get_theme_default_font()
	HudVitals.hurt_edges(self, player)
	draw_circle(size * 0.5, CROSSHAIR_RADIUS, Palette.CROSSHAIR)
	HudVitals.body(self, font, player, _beat)
	HudVitals.breath(self, player)
	HudVitals.foe(self, font, player, _beat, _side_of)
	if Fighter.now() - player.last_event_at < EVENT_SECONDS and not player.dead:
		UiKit.outlined(self, font, Vector2(size.x * 0.5 - EVENT_WIDE * 0.5, size.y * EVENT_HIGH), player.last_event, HORIZONTAL_ALIGNMENT_CENTER, EVENT_WIDE, TextSize.LARGE, Palette.TEXT)
	var goal := scene.day.goal()
	if scene.day.exit_open():
		var off := scene.way_out.global_position - player.global_position
		goal += "  (%d m)" % int(Vector2(off.x, off.z).length())
	if not _lesson.visible:
		HudVitals.text(self, font, Vector2(0, GOAL_Y), goal, HORIZONTAL_ALIGNMENT_CENTER, size.x, TextSize.HEADING, Palette.GOLD)
	if scene.day.leaving() > 0.0:
		var at := Vector2(size.x * 0.5 - LEAVING_SIZE.x * 0.5, size.y * LEAVING_HIGH)
		draw_rect(Rect2(at - Vector2.ONE * BAR_FRAME, LEAVING_SIZE + Vector2.ONE * BAR_FRAME * 2.0), Palette.SHADE_BAR)
		draw_rect(Rect2(at, Vector2(LEAVING_SIZE.x * scene.day.leaving(), LEAVING_SIZE.y)), Palette.GOOD)
		UiKit.outlined(self, font, at + Vector2(0, -BAR_LABEL_GAP), "Getting away down %s" % Prologue.EXIT_NAME.to_lower(), HORIZONTAL_ALIGNMENT_CENTER, LEAVING_SIZE.x, TextSize.LEAD, Palette.GOOD)


## Whose man he is, for the colour of his name (HudVitals.foe).
static func _side_of(f: Fighter) -> String:
	return (f as Raider).side if f is Raider else ""
