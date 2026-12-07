class_name LoadingScreen
extends CanvasLayer
## What you look at while a raid is built (RaidLoading): the name of the place, what is being done,
## how far along it is, and in a party who is still building. It stands over everything, from the
## moment you choose to go up until the raid begins for everyone at once.

const LAYER := 100
const WIDE := 520.0
const BAR_HIGH := 10.0
const FADE := 0.35   # seconds it takes to lift once the raid begins

var _shade: ColorRect
var _doing: Label
var _waiting: Label
var _bar: UiKit.Meter


## place: the map's name.
func _init(place: String) -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade = UiKit.dim(Palette.BG)
	add_child(_shade)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.add_child(middle)
	var column := UiKit.vbox(UiSpace.GAP)
	column.custom_minimum_size = Vector2(WIDE, 0.0)
	middle.add_child(column)
	var title := UiKit.label(place, TextSize.DISPLAY, Palette.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_bar = UiKit.Meter.new(WIDE, BAR_HIGH)
	_bar.colour = Palette.EMBER
	column.add_child(_bar)
	_doing = UiKit.label("", TextSize.BODY, Palette.TEXT_DIM)
	_doing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_doing)
	_waiting = UiKit.label("", TextSize.SMALL, Palette.TEXT)
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_waiting)


## A step begins: the screen says so and shows how far along the whole is. Await it: it comes back
## once that has been drawn, so the step's own work does not hold up its being told.
func step(name: String, place: String) -> void:
	_doing.text = RaidLoading.says(name, place)
	_bar.set_value(RaidLoading.done_before(name), 1.0)
	_waiting.text = ""
	await get_tree().process_frame
	await get_tree().process_frame


## Who of the party is still building the raid, by name; nobody: the line is cleared.
func waiting_for(names: Array) -> void:
	_waiting.text = "" if names.is_empty() else "Still making ready: %s" % ", ".join(PackedStringArray(names))


## The raid begins: the screen lifts and is gone.
func lift() -> void:
	var fade := create_tween()
	fade.tween_property(_shade, "modulate:a", 0.0, FADE)
	fade.tween_callback(queue_free)
