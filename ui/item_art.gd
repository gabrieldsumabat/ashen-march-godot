class_name ItemArt
extends RefCounted
## How an item tile is drawn, shared by grids, equipment slots and trader shelves, in the
## browser version's manner: the item's picture (ItemPictures) on a dark tile tinted by category
## (its name is in the tooltip), and around it:
##   underline  value tier (grey, green, blue, purple, gold)
##   star       gold, top-left: a quest wants this
##   dot        green, bottom-left: found in raid
##   bar        condition or uses left, along the bottom

## What you wear and carry, to compare a hovered item against (set by the camp and the raid).
static var wearing: Loadout = null
## The cellar's works, to say what an item still goes into (null in a raid).
static var works: CampWorks = null
## What a piece of armour is made of, as said (BlowRules: a point goes through cloth, a club through
## anything but plate).
const STUFF := {"cloth": "cloth: points go through it", "mail": "mail: clubs go through it", "plate": "plate"}
## The colour each kind of damage is written in (a weapon's tooltip).
const KIND_COLOURS := {"cut": Palette.BAD, "pierce": Palette.COLD, "blunt": Palette.EMBER}
const KIND := {"weapon": "Weapon", "shield": "Shield", "head": "Armour for the head", "body": "Armour for the body", "legs": "Armour for the legs",
	"belt": "Belt", "pack": "Pack", "case": "Case", "med": "Medicine", "food": "Food and drink", "mat": "Materials", "tool": "Tool",
	"valuable": "Valuables", "key": "Key", "quest": "Asked for"}


## fit: a slot bigger than the item shows it whole and upright, centred. turn: drawn turned (an
## item being dragged that R has turned).
static func draw_item(ci: CanvasItem, item: Item, r: Rect2, wanted := false, hovered := false, fit := false, turn := false) -> void:
	var tier := Palette.value_tier(item.value())
	var base := Palette.category(item.category()).darkened(0.62)
	if hovered:
		base = base.lightened(0.14)
	UiKit.rounded(ci, r.grow(-1.5), base, UiKit.SMALL, tier.darkened(0.25), 1.0)
	var d := item.def()
	var cells := Vector2i(int(d.w), int(d.h))
	var pic := r.grow(-3)
	if fit:
		var aspect := float(cells.x) / float(cells.y)
		var s := Vector2(pic.size.y * aspect, pic.size.y) if pic.size.x / pic.size.y > aspect else Vector2(pic.size.x, pic.size.x / aspect)
		pic = Rect2(pic.get_center() - s * 0.5, s)
	ItemPictures.draw(ci, item.id, cells, pic, (item.rotated != turn) and not fit)
	UiKit.rounded(ci, Rect2(r.position + Vector2(6, r.size.y - 5), Vector2(r.size.x - 12, 3)), tier, 1.5)
	var font := ThemeDB.fallback_font
	if item.count > 1:
		var n := "×%d" % item.count
		ci.draw_string_outline(font, r.position + Vector2(3, r.size.y - 6), n, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 7, TextSize.FINE, 3, Color(0, 0, 0, 0.85))
		ci.draw_string(font, r.position + Vector2(3, r.size.y - 6), n, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 7, TextSize.FINE, Palette.TEXT)
	var frac := -1.0
	if d.get("cond", false):
		frac = item.condition
	elif d.has("pool"):
		frac = float(item.uses) / float(d.pool)
	if frac >= 0.0:
		UiKit.rounded(ci, Rect2(r.position + Vector2(6, r.size.y - 9), Vector2(maxf((r.size.x - 12) * frac, 3.0), 3)), Palette.meter(frac), 1.5)
	if item.found_in_raid:
		ci.draw_circle(r.position + Vector2(7, r.size.y - 10), 3.0, Palette.GOOD)
	if wanted:
		Icons.draw(ci, "star", r.position + Vector2(10, 10), 14.0, Palette.GOLD)
	if item.contents and not item.contents.is_empty():
		Icons.draw(ci, "pack", r.position + Vector2(10, r.size.y - 22), 11.0, Palette.TEXT_DIM)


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
	t.add_theme_font_size_override("normal_font_size", TextSize.SMALL)
	t.add_theme_font_size_override("bold_font_size", TextSize.LEAD)
	t.add_theme_font_size_override("italics_font_size", TextSize.SMALL)
	t.text = tooltip_text(item, offer)
	p.add_child(t)
	return p


## A weapon's damage, kind by kind, the most first, each in its colour: "23 cut · 8 pierce".
static func _damage_line(harm: float, mix: Dictionary) -> String:
	var kinds := mix.keys()
	kinds.sort_custom(func(a: String, b: String) -> bool: return float(mix[a]) > float(mix[b]))
	var parts := PackedStringArray()
	for k: String in kinds:
		parts.append("[color=#%s]%d %s[/color]" % [_hex(KIND_COLOURS[k]), roundi(harm * float(mix[k])), k])
	return " · ".join(parts)


## A weapon's numbers on one line, the names dim: reach, how long a blow takes, the stamina a light
## and a heavy cost, and what blocking with it costs (green better than most, red worse).
static func _weapon_numbers(d: Dictionary) -> String:
	var dim := _hex(Palette.TEXT_DIM)
	var guard := float(d.guard)
	var block_col := Palette.GOOD if guard < 0.95 else (Palette.BAD if guard > 1.05 else Palette.TEXT)
	return "[color=#%s]Reach[/color] %.1f m · [color=#%s]Speed[/color] %.2f s · [color=#%s]Stamina[/color] %d / %d · [color=#%s]Block[/color] [color=#%s]×%.2f[/color]" % [
		dim, float(d.reach), dim, float(d.blow), dim, roundi(BreathRules.swing_cost(float(d.stam), false)), roundi(BreathRules.swing_cost(float(d.stam), true)),
		dim, _hex(block_col), guard]


## What sets a weapon apart, as short tags in gold: "Two-handed · Free parries".
static func _weapon_tags(d: Dictionary) -> String:
	var tags := PackedStringArray()
	if d.get("two_hand", false):
		tags.append("Two-handed")
	if d.get("parry_free", false):
		tags.append("Free parries")
	if d.get("crush", false):
		tags.append("Crushes guards")
	if float(d.get("shield_wear", 1.0)) > 1.0:
		tags.append("Shield-biter ×%d" % roundi(float(d.shield_wear)))
	if float(d.get("windup", 1.0)) > 1.0:
		tags.append("Slow wind-up")
	if d.has("pen"):
		tags.append("Ignores %d%% armour" % roundi(float(d.pen) * 100.0))
	return "" if tags.is_empty() else "[color=#%s]%s[/color]" % [_hex(Palette.GILT), " · ".join(tags)]


static func tooltip_text(item: Item, offer := "") -> String:
	var d := item.def()
	var cat := item.category()
	var lines: Array[String] = []
	lines.append("[b][color=#%s]%s[/color][/b]   [color=#%s]%s[/color]" % [_hex(Palette.value_tier(item.value()).lightened(0.25)), item.display_name(), _hex(Palette.TEXT_DIM), str(KIND.get(cat, "Goods")).to_upper()])
	if cat == "weapon" and d.has("dmg"):
		lines.append(_damage_line(float(d.dmg), BlowRules.mix_of(d)))
		lines.append(_weapon_numbers(d))
		var tags := _weapon_tags(d)
		if tags != "":
			lines.append(tags)
	if cat == "shield":
		lines.append_array(_shield_lines(d))
	if d.has("prot"):
		var covers := "the head" if cat == "head" else ("the legs" if cat == "legs" else ("chest, belly and arms" if d.get("arms", false) else "chest and belly"))
		lines.append("Armour class %d · %s · covers %s" % [int(d.cls), STUFF.get(str(d.get("stuff", "cloth")), ""), covers])
		lines.append("Stops cut %d%% · pierce %d%% · blunt %d%% when whole" % [roundi(BlowRules.stops_worn(d, "cut") * 100.0), roundi(BlowRules.stops_worn(d, "pierce") * 100.0), roundi(BlowRules.stops_worn(d, "blunt") * 100.0)])
		if d.get("closed", false):
			lines.append("Closed helm: you see through a slit.")
		if d.get("heavy", false):
			lines.append("Heavy: there is no wading out by water in it.")
	if d.has("box"):
		var holds := "Holds %d×%d" % [int(d.box[0]), int(d.box[1])]
		if d.has("only"):
			holds += " of %ss only" % str(KIND.get(str(d.only), d.only)).to_lower()
		if item.contents and not item.contents.is_empty():
			var names := PackedStringArray()
			for it in item.contents.items():
				names.append(it.display_name())
			holds += ": " + ", ".join(names)
		lines.append(holds)
		if cat in ["pack", "belt"]:
			lines.append("No pack or belt goes inside another.")
	if cat == "key":
		lines.append("[color=#%s]Turns once: it stays in the first lock it opens, and every lock of its own on that map opens with it for the rest of the raid.[/color]" % _hex(Palette.COLD))
		lines.append("Fall with it outside the secure pouch and it is gone.")
	if d.get("cond", false):
		lines.append(_condition(item))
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
	if item.id == "whetstone":
		lines.append("Each use puts back %d%% of a weapon's edge, up to whole." % roundi(ItemUse.HONE * 100.0))
	if d.has("use"):
		lines.append("Takes %.1fs to use%s" % [float(d.use), " · quick use %d" % int(d.key) if d.has("key") else ""])
	var how := _how_to_use(item)
	if how != "":
		lines.append(how)
	var vs := versus(item)
	if vs != "":
		lines.append(vs)
	if item.found_in_raid:
		lines.append("[color=#%s]Found in the ruins[/color]" % _hex(Palette.GOOD))
	var where := LootTables.found_at(item.id)
	if where != "":
		lines.append("[color=#%s]Up there, look %s[/color]" % [_hex(Palette.COLD), where])
	if d.get("quest", false):
		lines.append("[color=#%s]%s[/color]" % [_hex(Palette.GOLD), _quest_line(item.id)])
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


## What a shield does for your guard (ShieldRules): the breath blows on it cost, the parry window
## it gives, and what it needs.
static func _shield_lines(d: Dictionary) -> Array[String]:
	var block := float(d.block)
	var out: Array[String] = [
		"Blows on it cost you ×%.2f breath: %d for a light from an arming sword, %d for a heavy; half that from in front of you and twice from behind" % [block, roundi(BreathRules.guard_damage(BreathRules.REFERENCE_KG, false, block)), roundi(BreathRules.guard_damage(BreathRules.REFERENCE_KG, true, block))],
		"Parry window %.2fs (%.2fs without a shield)" % [ShieldRules.parry_window(d), ShieldRules.PARRY_WINDOW],
	]
	if d.get("holds", false):
		out.append("Holds even a flared heavy, for %d breath (it breaks any other guard)" % roundi(BreathRules.guard_damage(BreathRules.REFERENCE_KG, true, block) * ShieldRules.CRUSH_ON_SHIELD))
	else:
		out.append("Too small to hold a flared heavy: parry it")
	if d.get("flank", false):
		out.append("Covers your left side too: blows from there count as from the front")
	out.append("Needs a hand free: with a two-handed weapon it hangs on your back and does nothing")
	return out


## Condition: a weapon's edge and what share of its harm it does; armour's wear and what share of
## its protection it gives, and what Osric would take to mend it.
static func _condition(item: Item) -> String:
	var pct := "[color=#%s]%d%%[/color]" % [_hex(Palette.meter(item.condition)), roundi(item.condition * 100.0)]
	if item.category() == "weapon":
		return "Edge " + pct
	if not Mending.is_armour(item):
		return "Condition " + pct
	var line := "Condition %s · it stops %d%% of the above" % [pct, roundi(Mending.stops_share(item.condition) * 100.0)]
	if item.category() == "shield":
		line = "Condition %s · each blow it stops wears it, and worn through it splits" % pct
	if item.condition < Mending.SOUND:
		var parts := PackedStringArray()
		var cost := Mending.cost(item)
		for id in cost:
			parts.append("%d %s" % [int(cost[id]), ItemDb.display_name(id)])
		line += "\nOsric mends it at his bench for " + ", ".join(parts)
	return line


## How it is used, for things you use: eaten in the ruins or stored at home, a whetstone, physic.
static func _how_to_use(item: Item) -> String:
	var d := item.def()
	if d.get("raw", false):
		return "Raw: it needs cooking. Into the larder with it."
	var verb := ItemUse.verb(item)
	if verb == "" or not ItemUse.can_use(item):
		return ""
	if d.has("portions"):
		return "Right-click to %s it in the ruins; at home it goes in the larder." % verb.to_lower()
	if d.has("energy") or d.has("water"):
		return "Right-click to %s it in the ruins. It is not larder food." % verb.to_lower()
	return "Right-click to %s." % verb.to_lower()


## A quest item: the quests it is for, and that it stops turning up once they are done.
static func _quest_line(item_id: String) -> String:
	var names := PackedStringArray()
	for q in QuestDb.quests_for_item(item_id):
		names.append(str(QuestDb.find(q).name))
	if names.is_empty():
		return "Asked for by a quest: it cannot be sold"
	return "For the quest %s: it cannot be sold, and once the quest is done it no longer turns up" % ", ".join(names)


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
	if slot == "" or not (d.has("dmg") or d.has("prot") or d.has("block")):
		return ""
	var cur := wearing.item_in(slot)
	if cur == item:
		return ""
	if cur == null:
		return "[color=#%s]You have nothing there now.[/color]" % _hex(Palette.TEXT_DIM)
	var c := cur.def()
	var parts: Array[String] = []
	if d.has("dmg") and c.has("dmg"):
		parts.append(_diff(float(d.dmg) - float(c.dmg), " dmg", true, 0))
		parts.append(_diff(float(d.reach) - float(c.reach), " m", true, 1))
		parts.append(_diff(float(d.blow) - float(c.blow), " s", false, 2))
		parts.append(_diff(BreathRules.swing_cost(float(d.stam), false) - BreathRules.swing_cost(float(c.stam), false), " stamina", false, 1))
		parts.append(_diff(float(d.guard) - float(c.guard), "× block", false, 2))
	elif d.has("block") and c.has("block"):
		parts.append(_diff(float(d.block) - float(c.block), "× breath on guard", false, 2))
		parts.append(_diff(ShieldRules.parry_window(d) - ShieldRules.parry_window(c), "s to parry", true, 2))
		parts.append(_diff(float(d.weight) - float(c.weight), " kg", false, 1))
	elif d.has("prot") and c.has("prot"):
		for k in ["cut", "pierce", "blunt"]:
			parts.append(_diff((BlowRules.stops_worn(d, k) - BlowRules.stops_worn(c, k)) * 100.0, "% " + k, true, 0))
		parts.append(_diff(float(d.weight) - float(c.weight), " kg", false, 1))
	else:
		return ""
	var shown := parts.filter(func(s: String) -> bool: return s != "")
	var name := cur.display_name().to_lower()
	if shown.is_empty():
		return "Much the same as your %s." % name
	return "vs your %s: %s" % [name, " · ".join(PackedStringArray(shown))]


## A difference shown signed, in green if it is better and red if worse.
static func _diff(v: float, unit: String, more_is_better: bool, places: int) -> String:
	var n := snappedf(v, pow(10.0, -places))
	if absf(n) < 0.00001:
		return ""
	var good := (n > 0.0) == more_is_better
	var text := ("+" if n > 0.0 else "−") + (("%." + str(places) + "f") % absf(n)) + unit
	return "[color=#%s]%s[/color]" % [_hex(Palette.GOOD if good else Palette.BAD), text]


## What it is good for at home: the cellar works not yet built that need it, what can be made of
## it, Osric's mending, the traders who barter for it, and who sells it for silver.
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
	for full in Mending.STUFF.values():
		if (full as Dictionary).has(item_id):
			out.append("Osric mends armour with it")
			break
	var barter := PackedStringArray()
	var for_silver := PackedStringArray()
	for tid in TraderDb.ORDER:
		var t := TraderDb.get_trader(tid)
		if item_id in t.get("wants", []):
			barter.append(str(t.name))
		for e in t.get("silver", []):
			if str(e.item) == item_id:
				for_silver.append(str(t.name))
	if not barter.is_empty():
		var kept := " (kept back when valuables are sold)" if ItemDb.category(item_id) == "valuable" else ""
		out.append("%s %s for it%s" % [", ".join(barter), "barters" if barter.size() == 1 else "barter", kept])
	if not for_silver.is_empty():
		out.append("Sold for silver by " + ", ".join(for_silver))
	return out
