class_name ItemArt
extends RefCounted
## How an item tile is drawn, shared by grids and equipment slots:
##   fill    category tint (food green, medicine red, armour steel...)
##   border  value tier (grey, green, blue, purple, gold)
##   star    gold, top-left: a quest wants this
##   dot     green, top-right: found in raid
##   bar     condition or uses left, along the bottom

const CATEGORY_ICON := {"weapon": "sword", "head": "shield", "body": "shield", "legs": "shield", "pack": "pack",
	"belt": "pack", "case": "lock", "med": "cross", "food": "bowl", "mat": "wheel", "tool": "hand",
	"valuable": "coin", "key": "lock", "quest": "star"}


static func draw_item(ci: CanvasItem, item: Item, r: Rect2, wanted := false, hovered := false) -> void:
	var fill := Palette.category(item.category())
	if hovered:
		fill = fill.lightened(0.15)
	ci.draw_rect(r.grow(-2), fill)
	ci.draw_rect(r.grow(-2), Palette.value_tier(item.value()), false, 2.0)
	var font := ThemeDB.fallback_font
	if r.size.x < 50.0:
		# too narrow for a name: the category's icon, and the name in the tooltip
		var icon_size := minf(r.size.x, r.size.y) * 0.55
		Icons.draw(ci, CATEGORY_ICON.get(item.category(), "dot"), r.get_center(), icon_size, Palette.TEXT.darkened(0.15))
	else:
		var px := 11 if minf(r.size.x, r.size.y) < 60 else 13
		var lines := _wrap(item.display_name(), int(r.size.x / (px * 0.55)))
		for i in mini(lines.size(), int((r.size.y - 8) / (px + 2))):
			ci.draw_string(font, r.position + Vector2(5, 14 + i * (px + 2)), lines[i], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, px, Palette.TEXT)
	if item.count > 1:
		ci.draw_string(font, r.position + Vector2(r.size.x - 6, r.size.y - 6), "×%d" % item.count, HORIZONTAL_ALIGNMENT_RIGHT, -1, 12, Palette.TEXT)
	var d := item.def()
	var frac := -1.0
	if d.get("cond", false):
		frac = item.condition
	elif d.has("pool"):
		frac = float(item.uses) / float(d.pool)
	if frac >= 0.0:
		var bar := Rect2(r.position + Vector2(4, r.size.y - 6), Vector2((r.size.x - 8) * frac, 3))
		ci.draw_rect(bar, Palette.meter(frac))
	if item.found_in_raid:
		ci.draw_circle(r.position + Vector2(r.size.x - 8, 8), 3.0, Palette.GOOD)
	if wanted:
		Icons.draw(ci, "star", r.position + Vector2(10, 10), 14.0, Palette.GOLD)
	if item.contents and not item.contents.is_empty():
		Icons.draw(ci, "pack", r.position + Vector2(r.size.x - 10, r.size.y - 18), 12.0, Palette.TEXT_DIM)


static func _wrap(text: String, max_chars: int) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" "):
		if line == "":
			line = word
		elif (line + " " + word).length() <= max_chars:
			line += " " + word
		else:
			out.append(line)
			line = word
	if line != "":
		out.append(line)
	return out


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
