class_name ItemArt
extends RefCounted
## How an item tile is drawn, shared by grids, equipment slots and trader shelves, in the
## Tarkov manner: the item's picture (ItemPictures) on a dark tile tinted by category, a short
## name top-right, and around it:
##   underline  value tier (grey, green, blue, purple, gold)
##   star       gold, top-left: a quest wants this
##   dot        green, bottom-left: found in raid
##   bar        condition or uses left, along the bottom


## fit: a slot bigger than the item shows it whole and upright, centred. turn: drawn turned (an
## item being dragged that R has turned).
static func draw_item(ci: CanvasItem, item: Item, r: Rect2, wanted := false, hovered := false, fit := false, turn := false) -> void:
	var tier := Palette.value_tier(item.value())
	var base := Palette.category(item.category()).darkened(0.62)
	if hovered:
		base = base.lightened(0.14)
	ci.draw_rect(r.grow(-1), base)
	var d := item.def()
	var cells := Vector2i(int(d.w), int(d.h))
	var pic := r.grow(-3)
	if fit:
		var aspect := float(cells.x) / float(cells.y)
		var s := Vector2(pic.size.y * aspect, pic.size.y) if pic.size.x / pic.size.y > aspect else Vector2(pic.size.x, pic.size.x / aspect)
		pic = Rect2(pic.get_center() - s * 0.5, s)
	ItemPictures.draw(ci, item.id, cells, pic, (item.rotated != turn) and not fit)
	ci.draw_rect(r.grow(-1), Color(0, 0, 0, 0.5), false, 1.0)
	ci.draw_rect(Rect2(r.position + Vector2(2, r.size.y - 3), Vector2(r.size.x - 4, 2)), tier)
	var font := ThemeDB.fallback_font
	if r.size.x >= 38.0:
		var short := short_name(item)
		ci.draw_string_outline(font, r.position + Vector2(3, 12), short, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 7, 10, 3, Color(0, 0, 0, 0.8))
		ci.draw_string(font, r.position + Vector2(3, 12), short, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 7, 10, Palette.TEXT)
	if item.count > 1:
		var n := "×%d" % item.count
		ci.draw_string_outline(font, r.position + Vector2(3, r.size.y - 6), n, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 7, 12, 3, Color(0, 0, 0, 0.85))
		ci.draw_string(font, r.position + Vector2(3, r.size.y - 6), n, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 7, 12, Palette.TEXT)
	var frac := -1.0
	if d.get("cond", false):
		frac = item.condition
	elif d.has("pool"):
		frac = float(item.uses) / float(d.pool)
	if frac >= 0.0:
		ci.draw_rect(Rect2(r.position + Vector2(3, r.size.y - 7), Vector2((r.size.x - 6) * frac, 3)), Palette.meter(frac))
	if item.found_in_raid:
		ci.draw_circle(r.position + Vector2(7, r.size.y - 10), 3.0, Palette.GOOD)
	if wanted:
		Icons.draw(ci, "star", r.position + Vector2(10, 10), 14.0, Palette.GOLD)
	if item.contents and not item.contents.is_empty():
		Icons.draw(ci, "pack", r.position + Vector2(10, r.size.y - 22), 11.0, Palette.TEXT_DIM)


## The first word of the name, cut short: what Tarkov prints in a tile's corner.
static func short_name(item: Item) -> String:
	var words := item.display_name().split(" ")
	var w: String = words[words.size() - 1] if words.size() > 1 and words[0].length() <= 3 else words[0]
	return w.substr(0, 8)


## The tooltip: name in its value colour, what it is, its worth, and an offer if one is given.
static func tooltip(item: Item, offer := "") -> Control:
	var p := UiKit.panel(Palette.PANEL, Palette.value_tier(item.value()))
	var v := UiKit.vbox(3)
	p.add_child(v)
	v.add_child(UiKit.label(item.display_name(), 16, Palette.value_tier(item.value()).lightened(0.2)))
	var facts := "%s · %d silver · %.1f kg" % [item.category().capitalize(), int(item.value()), item.weight()]
	v.add_child(UiKit.label(facts, 12, Palette.TEXT_DIM))
	var d := item.def()
	if d.has("portions"):
		v.add_child(UiKit.label("%d portions for the larder" % int(d.portions), 12, Palette.GOOD))
	if d.has("medicine"):
		v.add_child(UiKit.label("%d medicine for the journey" % int(d.medicine), 12, Palette.COLD))
	if d.has("heal"):
		v.add_child(UiKit.label("Heals %d" % int(d.heal), 12, Palette.HEALTH.lightened(0.3)))
	if item.found_in_raid:
		v.add_child(UiKit.label("Found in raid", 12, Palette.GOOD))
	if d.get("quest", false):
		v.add_child(UiKit.label("Wanted for a quest: cannot be sold", 12, Palette.GOLD))
	var desc := UiKit.label(str(d.get("desc", "")), 13, Palette.TEXT, true)
	desc.custom_minimum_size.x = 240
	v.add_child(desc)
	if offer != "":
		v.add_child(UiKit.label(offer, 12, Palette.WARN))
	return p
