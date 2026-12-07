extends SceneTree
## Makes the pictures of the things that have no forged model (armour, packs, food, medicine,
## materials, valuables, keys) from the icons of game-icons.net (CC BY 3.0; see assets/CREDITS.md):
## each item's icon is drawn from its SVG at PX pixels, white on nothing, into
## assets/ui/icons/<item id>.png, for ItemPictures to tint and draw. Prints who drew each.
##   godot --headless --path . -s tools/make_item_icons.gd -- <folder the set's archive was unpacked into>
## The archive: https://game-icons.net/archives/svg/zip/ffffff/transparent/game-icons.net.svg.zip

const PX := 128
const DRAWN_AT := 512.0   # the size the set's icons are drawn at
const OUT := "res://assets/ui/icons"

## item id -> the name of its icon in the set
const ICON := {
	"lamellar_coat": "lamellar", "turban_helm": "turban", "gilded_casket": "locked-chest",
	"coif": "hood", "nasal_helm": "barbute", "kettle_helm": "brodie-helmet", "bascinet": "visored-helm", "great_helm": "closed-barbute",
	"leather_jack": "leather-vest", "gambeson": "sleeveless-jacket", "mail_hauberk": "mail-shirt", "brigandine": "armor-vest",
	"plate_harness": "breastplate", "padded_chausses": "trousers", "mail_chausses": "armored-pants", "plate_greaves": "leg-armor",
	"sack": "swap-bag", "satchel": "shoulder-bag", "rucksack": "backpack", "pack_frame": "light-backpack",
	"rope_belt": "slipknot", "leather_belt": "belt", "pouch_belt": "belt-buckles", "baldric": "belt-armor",
	"keyring": "keyring", "bandage": "bandage-roll", "ligature": "arm-bandage", "salve": "covered-jar", "poultice": "pestle-mortar",
	"splint": "arm-sling", "surgeon_roll": "scalpel", "willow": "tree-branch", "tincture": "square-bottle",
	"bread": "bread", "turnip": "raddish", "apple": "shiny-apple", "cheese": "cheese-wedge", "dried_fish": "fish-cooked",
	"salt_pork": "ham-shank", "venison": "steak", "grain": "wheat", "honey": "honey-jar", "waterskin": "waterskin", "ale": "beer-stein",
	"timber": "planks", "nails": "nails", "iron_ingot": "metal-bar", "cloth": "rolled-cloth", "rope": "rope-coil",
	"herbs": "herbs-bundle", "leather": "animal-hide", "pitch": "cauldron", "charcoal": "coal-pile", "tallow": "candles",
	"flint": "flint-spark", "wheel": "cartwheel", "cart_wheels": "cartwheel", "cart_frame": "planks", "cart_axle": "metal-bar", "cart_fittings": "nails", "whetstone": "stone-block", "hammer": "claw-hammer", "saw": "hand-saw",
	"tongs": "pincers", "needle": "sewing-needle",
	"coin": "two-coins", "tally": "tally-mark-5", "silver_ring": "ring", "rosary": "prayer-beads", "comb": "comb", "amber": "gems",
	"candlestick": "candle-holder", "goblet": "wine-glass", "spice": "powder-bag", "saffron": "vanilla-flower", "silk": "sewing-string",
	"reliquary": "open-treasure-chest", "psalter": "book-cover", "chalice": "holy-grail", "gold_cross": "crucifix",
	"silver_dish": "metal-plate", "tapestry": "tattered-banner", "dispatch": "tied-scroll", "writ": "scroll-unfurled",
	"tithe_ledger": "notebook", "company_colours": "knight-banner", "tom_seal": "wax-seal", "route_map": "treasure-map",
	"reeve_key": "key", "undercroft_key": "skeleton-key", "sacristy_key": "boss-key", "postern_key": "house-keys",
}


func _init() -> void:
	var from := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	var found := {}
	_gather(from, found)
	if found.is_empty():
		push_error("no icons under '%s': give the folder the set's archive was unpacked into" % from)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var by := {}
	var made := 0
	for id: String in ICON:
		var name := str(ICON[id])
		if not ItemDb.has(id):
			print("  no such item: ", id)
			continue
		if not found.has(name):
			print("  no such icon: %s (for %s)" % [name, id])
			continue
		var picture := Image.new()
		if picture.load_svg_from_string(FileAccess.get_file_as_string(str(found[name].path)), PX / DRAWN_AT) != OK:
			print("  could not draw ", name)
			continue
		picture.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT, id]))
		made += 1
		if not by.has(found[name].by):
			by[found[name].by] = []
		(by[found[name].by] as Array).append(name)
	print("made %d icons in %s" % [made, OUT])
	for who: String in by:
		print("  %s: %s" % [who, ", ".join(by[who])])
	quit()


## Every icon under a folder, by name: {"path", "by": the contributor's folder it is in}. The
## first of a name found is kept.
func _gather(folder: String, into: Dictionary) -> void:
	var dir := DirAccess.open(folder)
	if dir == null:
		return
	for sub in dir.get_directories():
		_gather(folder.path_join(sub), into)
	for file in dir.get_files():
		if file.ends_with(".svg") and not into.has(file.get_basename()):
			into[file.get_basename()] = {"path": folder.path_join(file), "by": folder.get_base_dir().get_file() if folder.get_file() == "1x1" else folder.get_file()}
