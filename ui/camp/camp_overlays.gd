class_name CampOverlays
extends RefCounted
## What stands over the camp, dimmed: how the raid went, a morning's report, the first day's story.
## One at a time; closing it redraws the camp and lets a trader just come home introduce themself.

const WIDTH := 720.0
## What follows the story (Prologue.STORY) on the first day: what to do, and how to read the colours.
const HOW_TO_BEGIN: Array[String] = [
	"Go up into the ruins. Bring back food for the larder, timber and iron for a cart, and keep what physic you find to bind your own wounds. Maud's people are going the same way you are: when there is enough to feed everyone on a long road, you take it south together.",
	"Colour tells you what you can do: green you can, amber you can at a cost, red you can't, gold the story wants it.",
]

var screen: CampScreen
var _overlay: Control


func _init(s: CampScreen) -> void:
	screen = s


func is_open() -> bool:
	return _overlay != null


func show_summary(s: Dictionary) -> void:
	var lived: bool = s.outcome != "died"
	var title := "You fell in %s" % s.map
	if s.outcome == "extracted":
		title = "You got out by %s" % s.exit
	elif s.outcome == "left":
		title = "You made your way home from %s" % s.map
	var v := _open(title, Palette.GOOD if lived else Palette.BAD)
	var facts := UiKit.hbox(UiSpace.SPREAD)
	facts.add_child(_fact("hourglass", "%.0f min" % s.minutes, Palette.TEXT))
	facts.add_child(_fact("skull", "%d felled" % s.kills, Palette.TEXT))
	facts.add_child(_fact("chain", "%d freed" % s.freed, Palette.GOOD if s.freed > 0 else Palette.TEXT_DIM))
	v.add_child(facts)
	for line in s.lines:
		var col := Palette.GOLD if str(line).contains(" of ") or str(line).contains("done") else Palette.TEXT
		v.add_child(UiKit.label(str(line), TextSize.BODY, col, true))
	v.add_child(UiKit.heading("The night", TextSize.HEADING))
	for line in s.morning:
		v.add_child(UiKit.label(str(line), TextSize.COMPACT, Palette.TEXT_DIM, true))
	_close_button(v)


func show_report(title: String, lines: Array, col: Color) -> void:
	var v := _open(title, col)
	for line in lines:
		v.add_child(UiKit.label(str(line), TextSize.BODY, Palette.TEXT_DIM, true))
	_close_button(v)


func show_intro() -> void:
	var v := _open(Prologue.STORY_TITLE, Palette.EMBER)
	for line: String in Prologue.STORY + HOW_TO_BEGIN:
		v.add_child(UiKit.label(line, TextSize.BODY, Palette.TEXT, true))
	screen.camp.see_intro()
	Game.save()
	_close_button(v, "Begin")


func _open(title: String, title_col: Color) -> VBoxContainer:
	if _overlay:
		_overlay.queue_free()
	var modal := UiKit.Modal.new(Palette.DIM_MODAL, title_col, WIDTH)
	_overlay = modal
	screen.add_child(modal)
	var v := UiKit.vbox(UiSpace.GAP)
	modal.panel.add_child(v)
	v.add_child(UiKit.label(title, TextSize.OVERLAY, title_col))
	return v


func _close_button(v: VBoxContainer, text := "Carry on") -> void:
	var b := UiKit.button(text, Palette.EMBER, TextSize.LEAD)
	b.pressed.connect(func() -> void:
		_overlay.queue_free()
		_overlay = null
		screen.refresh()
		screen.talks.introduce())
	v.add_child(b)


func _fact(icon: String, text: String, col: Color) -> Control:
	var h := UiKit.hbox(UiSpace.CLOSE)
	h.add_child(Icons.Glyph.new(icon, col, 20))
	h.add_child(UiKit.label(text, TextSize.LEAD, col))
	return h
