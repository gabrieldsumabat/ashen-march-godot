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



## What you wear and carry, to compare a hovered item against (set by the camp and the raid).
static var wearing: Loadout = null
## The cellar's works, to say what an item still goes into (null in a raid).
static var works: CampWorks = null

const KIND := {"weapon": "Weapon", "head": "Armour for the head", "body": "Armour for the body", "legs": "Armour for the legs",
	"belt": "Belt", "pack": "Pack", "case": "Case", "med": "Physic", "food": "Food and drink", "mat": "Materials", "tool": "Tool",
	"valuable": "Valuables", "key": "Key", "quest": "Asked for"}


## The tooltip, as the browser version wrote it: the name in its value colour and what kind of
## thing it is; its numbers; how it measures against what you have on (better in green, worse in
## red); its state; what it is for; what it is worth. offer: what a trader would pay.
static func tooltip(item: Item, offer := "") -> Control:
	var p := UiKit.panel(Color(0.047, 0.043, 0.031, 0.97), Palette.value_tier(item.value()).darkened(0.3))
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.scroll_active = false
	t.custom_minimum_size = Vector2(340, 0)
	t.add_theme_font_size_override("normal_font_size", 13)
	t.add_theme_font_size_override("bold_font_size", 16)
	t.add_theme_font_size_override("italics_font_size", 13)
	t.text = tooltip_text(item, offer)
	p.add_child(t)
	return p


static func tooltip_text(item: Item, offer := "") -> String:
	var d := item.def()
	var cat := item.category()
	var lines: Array[String] = []
	lines.append("[b][color=#%s]%s[/color][/b]   [color=#%s]%s[/color]" % [_hex(Palette.value_tier(item.value()).lightened(0.25)), item.display_name(), _hex(Palette.TEXT_DIM), str(KIND.get(cat, "Goods")).to_upper()])
	if cat == "weapon" and d.has("dmg"):
		lines.append("%s %d · reach %.1f m · a blow every %.2fs" % [str(d.type).capitalize(), int(d.dmg), float(d.reach), float(d.blow)])
		var extra := "Stamina %d · guard cost ×%.2f" % [int(d.stam), float(d.guard)]
		if d.get("two_hand", false):
			extra += " · two-handed"
		if d.has("pen"):
			extra += " · ignores %d%% of armour" % roundi(float(d.pen) * 100.0)
		lines.append(extra)
	if d.has("prot"):
		var covers := "the head" if cat == "head" else ("the legs" if cat == "legs" else ("chest, belly and arms" if d.get("arms", false) else "chest and belly"))
		lines.append("Armour class %d · covers %s" % [int(d.cls), covers])
		lines.append("Stops cut %d%% · pierce %d%% · blunt %d%%" % [roundi(float(d.prot.cut) * 100.0), roundi(float(d.prot.pierce) * 100.0), roundi(float(d.prot.blunt) * 100.0)])
		if d.get("closed", false):
			lines.append("Closed helm: you see through a slit.")
	if d.has("box"):
		var holds := "Holds %d×%d" % [int(d.box[0]), int(d.box[1])]
		if item.contents and not item.contents.is_empty():
			var names := PackedStringArray()
			for it in item.contents.items():
				names.append(it.display_name())
			holds += ": " + ", ".join(names)
		lines.append(holds)
	if cat == "key":
		lines.append("Keys are not used up. Fall with one outside the secure pouch and it is gone.")
	if d.get("cond", false):
		lines.append("Condition [color=#%s]%d%%[/color]" % [_hex(Palette.meter(item.condition)), roundi(item.condition * 100.0)])
	if d.has("energy") or d.has("water") or d.has("portions"):
		var parts := PackedStringArray()
		if float(d.get("energy", 0)) != 0.0:
			parts.append("Food %+d" % int(d.energy))
		if float(d.get("water", 0)) != 0.0:
			parts.append("Water %+d" % int(d.water))
		if d.has("portions"):
			parts.append("%d larder portion%s" % [int(d.portions), "s" if int(d.portions) > 1 else ""])
		lines.append(" · ".join(parts))
	if d.has("pool"):
		var heal_pot: bool = (d.get("fx", {}) as Dictionary).has("heal")
		lines.append("%d of %d %s" % [item.uses, int(d.pool), "health left in the pot" if heal_pot else "uses left"])
	if d.has("fx"):
		lines.append(_effect(d.fx))
	if d.has("use"):
		lines.append("Takes %.1fs to use%s" % [float(d.use), " · key %d" % int(d.key) if d.has("key") else ""])
	if d.has("medicine"):
		lines.append("[color=#%s]%d medicine for the journey[/color]" % [_hex(Palette.COLD), int(d.medicine)])
	var vs := versus(item)
	if vs != "":
		lines.append(vs)
	if item.found_in_raid:
		lines.append("[color=#%s]Found in the ruins[/color]" % _hex(Palette.GOOD))
	if d.get("quest", false):
		lines.append("[color=#%s]Asked for by a quest: it cannot be sold[/color]" % _hex(Palette.GOLD))
	lines.append("[i][color=#%s]%s[/color][/i]" % [_hex(Palette.TEXT_DIM), str(d.get("desc", ""))])
	for u in _uses(item.id):
		lines.append("[color=#%s]%s[/color]" % [_hex(Palette.WARN), u])
	var worth := "Worth ~%d s · %.1f kg" % [roundi(item.value()), item.weight()]
	if offer != "":
		worth += " · " + offer
	lines.append("[color=#%s]%s[/color]" % [_hex(Palette.TEXT_DIM), worth])
	return "\n".join(lines)


static func _hex(c: Color) -> String:
	return c.to_html(false)


static func _effect(fx: Dictionary) -> String:
	if fx.has("bleed"):
		return "Stops a light bleed; slows a heavy one."
	if fx.has("heavy"):
		return "Stops a heavy bleed."
	if fx.has("heal"):
		return "Mends the worst hurt first, up to 35 at a time."
	if fx.has("frac"):
		return "Sets a broken arm or leg."
	if fx.has("surgery"):
		return "Brings a ruined limb back to use, smaller than it was."
	if fx.has("pain"):
		return "For %d s you feel no broken or ruined limb." % int(fx.pain)
	return ""


## How it measures against the one you have on: better in green, worse in red.
static func versus(item: Item) -> String:
	if wearing == null:
		return ""
	var d := item.def()
	var slot := Loadout.slot_for(item)
	if slot == "" or not (d.has("dmg") or d.has("prot")):
		return ""
	var cur := wearing.item_in(slot)
	if cur == item:
		return ""
	if cur == null:
		return "[color=#%s]You have nothing there now.[/color]" % _hex(Palette.TEXT_DIM)
	var c := cur.def()
	var parts: Array[String] = []
	if d.has("dmg") and c.has("dmg"):
		parts.append(_diff(float(d.dmg) - float(c.dmg), " harm", true, 0))
		parts.append(_diff(float(d.reach) - float(c.reach), " m reach", true, 1))
		parts.append(_diff(float(d.blow) - float(c.blow), "s a blow", false, 2))
		parts.append(_diff(float(d.stam) - float(c.stam), " stamina", false, 0))
	elif d.has("prot") and c.has("prot"):
		for k in ["cut", "pierce", "blunt"]:
			parts.append(_diff((float(d.prot[k]) - float(c.prot[k])) * 100.0, "% " + k, true, 0))
		parts.append(_diff(float(d.weight) - float(c.weight), " kg", false, 1))
	else:
		return ""
	var shown := parts.filter(func(s: String) -> bool: return s != "")
	var name := cur.display_name().to_lower()
	if shown.is_empty():
		return "Much the same as your %s." % name
	return "Against your %s: %s" % [name, " · ".join(PackedStringArray(shown))]


## A difference shown signed, in green if it is better and red if worse.
static func _diff(v: float, unit: String, more_is_better: bool, places: int) -> String:
	var n := snappedf(v, pow(10.0, -places))
	if absf(n) < 0.00001:
		return ""
	var good := (n > 0.0) == more_is_better
	var text := ("+" if n > 0.0 else "−") + (("%." + str(places) + "f") % absf(n)) + unit
	return "[color=#%s]%s[/color]" % [_hex(Palette.GOOD if good else Palette.BAD), text]


## What it still goes into: a cellar work not yet built, or something that can be made.
static func _uses(item_id: String) -> Array[String]:
	var out: Array[String] = []
	var for_works := PackedStringArray()
	for m in CampWorks.ORDER:
		var lv: int = int(works.levels.get(m, 0)) if works else 0
		var levels: Array = CampWorks.MODULES[m].levels
		if lv < levels.size():
			var next: Dictionary = levels[lv]
			if next.need.has(item_id):
				for_works.append("%s (%d)" % [CampWorks.MODULES[m].name, int(next.need[item_id])])
			if next.get("tool", []).has(item_id):
				for_works.append("%s (as a tool)" % CampWorks.MODULES[m].name)
	if not for_works.is_empty():
		out.append("For the cellar: " + ", ".join(for_works))
	var makes := PackedStringArray()
	for r in CampWorks.RECIPES:
		var made := ItemDb.display_name(r.out).to_lower()
		if r.need.has(item_id) and not makes.has(made):
			makes.append(made)
	if not makes.is_empty():
		out.append("Goes into: " + ", ".join(makes))
	return out
