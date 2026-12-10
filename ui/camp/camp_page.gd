class_name CampPage
extends VBoxContainer
## A page of the camp or a panel on one: a column that knows the camp and the screen it stands on.
## What it does to the campaign it ends with screen.did, which saves it.

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen, gap := UiSpace.GAP) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", gap)
