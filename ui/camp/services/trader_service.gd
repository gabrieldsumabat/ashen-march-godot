class_name TraderService
extends VBoxContainer
## What a trader does for you besides barter (TraderDb "services"), shown on their page: each
## service is its own panel, so a new one is a new file and a word in the trader's entry.

var screen: CampScreen
var camp: Campaign


static func make(service: String, s: CampScreen) -> TraderService:
	match service:
		"tending":
			return TendingService.new(s)
		"church":
			return ChurchService.new(s)
		"mending":
			return MendingService.new(s)
		"retraining":
			return RetrainingService.new(s)
	push_error("unknown trader service " + service)
	return TraderService.new(s)


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", UiSpace.CLOSE)


## Saves and redraws the camp after the service did something, with a word about it.
func _done(text: String, col: Color) -> void:
	screen.toast(text, col)
	Game.save()
	screen.refresh()
