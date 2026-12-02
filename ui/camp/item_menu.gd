class_name ItemMenu
extends RefCounted
## The right-click menu on an item in the camp: draws what ItemActions offers (an action that cannot
## be done is greyed, with why as its tooltip) and does the one chosen.

const TONES := {ItemActions.GOOD: Palette.GOOD, ItemActions.BAD: Palette.BAD, ItemActions.DIM: Palette.TEXT_DIM, ItemActions.GOLD: Palette.GOLD}
const SOUND_DB := -6.0


## `source` is the GridView or SlotView the item was clicked in.
static func open(screen: CampScreen, item: Item, source: Object) -> void:
	var from: ItemGrid = (source as GridView).grid if source is GridView else null
	var slot: String = (source as SlotView).slot if source is SlotView else ""
	var actions := ItemActions.list(screen.camp, item, from, slot)
	if actions.is_empty():
		return
	var menu := PopupMenu.new()
	screen.add_child(menu)
	for i in actions.size():
		menu.add_item(actions[i].label)
		if actions[i].why != "":
			menu.set_item_disabled(i, true)
			menu.set_item_tooltip(i, actions[i].why)
	menu.id_pressed.connect(func(i: int) -> void:
		var said := ItemActions.run(screen.camp, item, actions[i].id, from, slot)
		if said.sound != "":
			Sounds.flat(screen, said.sound, SOUND_DB)
		if said.text != "":
			screen.toast(said.text, TONES[said.tone])
		Game.save()
		screen.refresh())
	menu.popup_hide.connect(menu.queue_free)
	menu.position = Vector2i(screen.get_global_mouse_position())
	menu.popup()
