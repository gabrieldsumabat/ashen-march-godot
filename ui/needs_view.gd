class_name NeedsView
extends HFlowContainer
## What something needs or gives, as item pictures with counts rather than names (each name is in
## its tooltip): a need is green when there is enough, amber when some can be had now, red when
## there is none; a tool in blue when it is at hand; a reward in gold.

const SIZE := 42.0


## need: {item id: n}. have: item id -> how many count towards it. given: item id -> how many are
## already in (a cellar work's handed-over materials), shown as part of the count.
static func of_needs(need: Dictionary, have: Callable, tools: Array = [], given := Callable()) -> NeedsView:
	var v := NeedsView.new()
	for id in need:
		var n := int(need[id])
		var already := int(given.call(id)) if given.is_valid() else 0
		var got := mini(n, already + int(have.call(id)))
		var col := Palette.GOOD if got >= n else (Palette.WARN if got > already else Palette.BAD)
		var text := "%d/%d" % [already if given.is_valid() else got, n]
		var tip := "Handed over %d of %d; %d in the stash" % [already, n, int(have.call(id))] if given.is_valid() else "You have %d of %d" % [int(have.call(id)), n]
		v.add_child(Tile.new(id, text, col, tip))
	for t in tools:
		var has := int(have.call(t)) > 0
		v.add_child(Tile.new(t, "tool", Palette.COLD if has else Palette.BAD, "A tool: kept, not spent. " + ("You have one." if has else "You have none.")))
	return v


## A price in silver: the coin with the price on it, green when you have that much, red when not.
static func of_silver(price: int, camp: Campaign) -> NeedsView:
	var v := NeedsView.new()
	var enough := camp.can_afford({"silver": price}) == ""
	v.add_child(Tile.new("coin", str(price), Palette.GOOD if enough else Palette.BAD, "%d silver; you have %d" % [price, camp.coin]))
	return v


## pairs: [[item id, n], ...], in gold.
static func of_gifts(pairs: Array) -> NeedsView:
	var v := NeedsView.new()
	for pair in pairs:
		v.add_child(Tile.new(str(pair[0]), "×%d" % int(pair[1]) if int(pair[1]) > 1 else "", Palette.GOLD, ""))
	return v


func _init() -> void:
	add_theme_constant_override("h_separation", UiSpace.CLOSE)
	add_theme_constant_override("v_separation", UiSpace.CLOSE)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL   # take the width given, wrap within it


## One item's picture with a count in its corner and a coloured edge.
class Tile:
	extends Control
	var item: Item
	var text := ""
	var colour := Palette.TEXT
	var tip := ""

	func _init(item_id: String, count_text: String, edge: Color, hint: String) -> void:
		item = Item.make(item_id)
		text = count_text
		colour = edge
		tip = hint
		custom_minimum_size = Vector2(SIZE, SIZE)
		tooltip_text = " "

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		ItemArt.draw_item(self, item, r, false, false, true)
		draw_rect(r.grow(-1), colour, false, 2.0)
		if text != "":
			var f := ThemeDB.fallback_font
			var at := Vector2(2, size.y - 4)
			draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 5, TextSize.FINE, 3, Color(0, 0, 0, 0.9))
			draw_string(f, at, text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 5, TextSize.FINE, colour.lightened(0.25))

	func _make_custom_tooltip(_t: String) -> Object:
		return ItemArt.tooltip(item, tip)
