class_name KitTab
extends HBoxContainer
## Yourself on the left (your body, what you wear, belt, pack, the secure pouch), the stash beside
## it, as in the browser version: always in view whichever tab is open on the right. Drag items
## between them, or onto a trader to sell; right-click for actions; double-click sends across.

const KIT_CELL := 44
const STASH_CELL := 46
const KIT_WIDTH := 372.0

var screen: CampScreen
var camp: Campaign
## Where the kit and stash columns were scrolled to: the camp redraws after every change, and
## they come back where they were.
static var scrolled := {"kit": 0, "stash": 0}


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp
	add_theme_constant_override("separation", UiSpace.APART)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_kit_column())
	add_child(_stash_column())


func _kit_column() -> Control:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.x = KIT_WIDTH
	var col := UiKit.vbox(UiSpace.ROOMY)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	col.add_child(UiKit.heading("What you take up", TextSize.HEADING))
	col.add_child(YouPanel.new(Body.from_fractions(camp.wounds), _slot, _mending()))
	var belt := camp.loadout.item_in("belt")
	var pack := camp.loadout.item_in("pack")
	if belt:
		col.add_child(_grid_block("Belt: quick to reach", belt.contents, Palette.TEXT_DIM))
	if pack:
		col.add_child(_grid_block("Pack", pack.contents, Palette.TEXT_DIM))
	for c in camp.loadout.cases():
		col.add_child(_grid_block(case_title(c), c.contents, Palette.COLD))
	var carried := camp.carried_count()
	var unload := UiKit.button("Unload what the cellar can use (%d)" % carried, Palette.GOOD if carried > 0 else Palette.BORDER, TextSize.SMALL)
	unload.disabled = carried == 0
	unload.tooltip_text = "Food, materials, tools, valuables and spare arms go from your belt, pack and pouch into the stash. Medicine, keys and the key ring, drink and the whetstone stay on you."
	unload.pressed.connect(func() -> void:
		screen.toast("%d things into the stash." % camp.unload_carried(), Palette.GOOD)
		Sounds.flat(screen, "cloth", -8.0)
		_changed())
	col.add_child(unload)
	col.add_child(_grid_block("Secure pouch: kept if you fall", camp.loadout.pouch, Palette.GOLD))
	if camp.loadout.wears_heavy():
		col.add_child(UiKit.label("Heavy armour: the Mill Race is closed to you.", TextSize.SMALL, Palette.WARN))
	keep_scroll(scroll, scrolled, "kit")
	return scroll


## Puts a scroll back where it was before a redraw, before it is drawn (UiKit.restore_scroll), then
## keeps track of it in memo[key].
static func keep_scroll(scroll: ScrollContainer, memo: Dictionary, key: String) -> void:
	UiKit.restore_scroll(scroll, int(memo.get(key, 0)), func() -> void:
		scroll.get_v_scroll_bar().value_changed.connect(func(v: float) -> void:
			if scroll.is_inside_tree():
				memo[key] = int(v)))


## Your wounds from the last raid, healing: a third each night you eat; Brother Anselm mends
## them all for silver.
## One of your slots, for the outline of yourself (YouPanel): it takes what fits it from the
## stash, offers what a trader would give, and sends what is in it back to the stash.
func _slot(slot: String, px: Vector2) -> Control:
	var view := SlotView.new().setup(camp.loadout, slot, px)
	view.offer_for = screen.offer_text
	view.changed.connect(_changed)
	view.item_context.connect(func(it: Item, v: SlotView) -> void: screen.item_menu(it, v))
	view.item_activated.connect(_slot_to_stash)
	return view


## What stands under your health: how you are mending, and having your wounds tended.
func _mending() -> Control:
	var v := UiKit.vbox(UiSpace.TIGHT)
	if camp.is_hurt():
		v.add_child(UiKit.label("Hurt: a third mends each night you eat", TextSize.SMALL, Palette.WARN))
		v.add_child(_tend_button())
	else:
		v.add_child(UiKit.label("Whole", TextSize.SMALL, Palette.GOOD))
	return v


## Have your wounds tended: Maud until Brother Anselm is home (Campaign.tender), greyed with why not
## while you are short of silver.
func _tend_button() -> Control:
	var cost := camp.tending_cost()
	var who := str(TraderDb.get_trader(camp.tender()).name)
	var b := UiKit.act("Have %s tend your wounds (%d silver)" % [who, cost], "" if camp.coin >= cost else "You have %d silver." % camp.coin)
	b.pressed.connect(func() -> void:
		if camp.tend_all():
			screen.toast("%s tends your wounds. It hurts, and then it does not." % who, Palette.GOOD)
			Game.save()
		_changed())
	return b


func _stash_column() -> Control:
	var col := UiKit.vbox(UiSpace.GAP)
	var head := UiKit.hbox(UiSpace.GAP)
	head.add_child(UiKit.title("Stash", TextSize.HEADING))
	head.add_child(UiKit.spacer())
	var adds := camp.stash_portions()
	var food := UiKit.button("All food to the larder (+%d)" % roundi(adds) if adds > 0.0 else "No food for the larder", Palette.GOOD if adds > 0.0 else Palette.BORDER, TextSize.SMALL)
	food.disabled = adds <= 0.0
	food.tooltip_text = "Food in the stash goes in the larder; the larder has no limit. Drink (ale, water) is not larder food: take it up and drink it in the ruins."
	food.pressed.connect(func() -> void:
		var p := camp.store_all_food()
		screen.toast("+%d portions. The larder holds %d." % [int(p), int(camp.larder)], Palette.GOOD if p > 0 else Palette.TEXT_DIM)
		_changed())
	var stores := UiKit.hbox(UiSpace.GAP)
	stores.add_child(food)
	var worth := camp.valuables_worth()
	var sell := UiKit.button("Sell valuables (%d silver)" % int(worth.silver) if int(worth.count) > 0 else "Sell valuables", Palette.GOLD if int(worth.count) > 0 else Palette.BORDER, TextSize.SMALL)
	sell.disabled = int(worth.count) == 0
	sell.tooltip_text = "Every valuable, each to whoever here pays most. Never food, tools, building stuff or arms, nor anything a quest asks for or a trader here barters for."
	sell.pressed.connect(func() -> void:
		var res := camp.sell_valuables()
		Sounds.flat(screen, "coin", -6.0)
		screen.toast("Sold %d valuables for %d silver." % [int(res.sold), int(res.silver)], Palette.GOLD)
		_changed())
	head.add_child(sell)
	var tidy := UiKit.button("Tidy", Palette.TEXT_DIM, TextSize.SMALL)
	tidy.pressed.connect(func() -> void:
		camp.stash.tidy()
		_changed())
	head.add_child(tidy)
	col.add_child(head)
	col.add_child(stores)
	if not camp.overflow.is_empty():
		var over := UiKit.hbox(UiSpace.GAP)
		over.add_child(UiKit.label("%d items waiting for room" % camp.overflow.size(), TextSize.COMPACT, Palette.WARN))
		var place := UiKit.button("Place them", Palette.WARN, TextSize.SMALL)
		place.pressed.connect(func() -> void:
			camp.clear_overflow()
			_changed())
		over.add_child(place)
		col.add_child(over)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(Campaign.STASH_W * STASH_CELL + 14, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var gv := _grid_view(camp.stash, STASH_CELL)
	scroll.add_child(gv)
	keep_scroll(scroll, scrolled, "stash")
	col.add_child(scroll)
	col.add_child(UiKit.label("Right-click: actions · Double-click: send across · Star: a quest wants it · Green dot: found in raid", TextSize.FINE, Palette.TEXT_FAINT))
	return col


## A carried case's title: "Key Ring: keys only".
static func case_title(c: Item) -> String:
	var only := c.contents.only
	return c.display_name() + (": %ss only" % str(ItemArt.KIND.get(only, only)).to_lower() if only != "" else "")


func _grid_block(title: String, g: ItemGrid, col: Color) -> Control:
	var v := UiKit.vbox(UiSpace.TIGHT)
	v.add_child(UiKit.label(title, TextSize.SMALL, col))
	var gv := _grid_view(g, KIT_CELL)
	gv.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(gv)
	return v


func _grid_view(g: ItemGrid, cell: int) -> GridView:
	var gv := GridView.new().setup(g, cell)
	gv.wanted = screen.wanted_ids()
	gv.offer_for = screen.offer_text
	gv.changed.connect(_changed)
	gv.item_context.connect(func(it: Item, v: GridView) -> void: screen.item_menu(it, v))
	gv.item_activated.connect(_send_across)
	return gv


## As in the browser version: from the stash onto you if its slot is free, otherwise into your
## belt or pack; from your kit into the stash.
func _send_across(it: Item, v: GridView) -> void:
	if v.grid == camp.stash:
		if v.grid.remove(it) and not camp.loadout.pick_up(it):
			camp.stash.add(it)
			screen.toast("No room in your belt or pack.", Palette.BAD)
	elif v.grid.remove(it):
		camp.receive(it)
	_changed()


func _slot_to_stash(it: Item, v: SlotView) -> void:
	if it.contents and not it.contents.is_empty():
		screen.toast("Empty it first.", Palette.WARN)
		return
	camp.loadout.unequip(v.slot)
	camp.receive(it)
	_changed()


func _changed() -> void:
	Game.save()
	screen.refresh()
