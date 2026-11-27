class_name ItemTile
extends Control
## A single item drawn as a tile, for lists (barters, relics, mending, makings), with its tooltip.

var item: Item


func _init(it: Item) -> void:
	item = it
	custom_minimum_size = Vector2(48, 48)
	tooltip_text = " "


func _draw() -> void:
	ItemArt.draw_item(self, item, Rect2(Vector2.ZERO, size), false, false, true)


func _make_custom_tooltip(_t: String) -> Object:
	return ItemArt.tooltip(item)
