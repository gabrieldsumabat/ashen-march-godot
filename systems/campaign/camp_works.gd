class_name CampWorks
extends RefCounted
## What you build in the cellar, and what can be made there (from the browser version's shelter).
## Each work has levels; a level needs materials and sometimes tools (kept, not spent). You hand
## the materials over as you find them, a few at a time (given), and the level is built once all
## of them are in and the tools are at hand. Each work is also a trader's level of trade
## (TradeBook.level). Recipes need a work at some level.

const MODULES := {
	"kitchen": {"name": "Maud's Pot", "levels": [
		{"need": {"iron_ingot": 1, "timber": 2, "flint": 1}, "text": "The larder: food goes a quarter further."},
		{"need": {"iron_ingot": 2, "charcoal": 3, "rope": 1}, "tool": ["hammer"], "text": "The larder gets a smoke-rack: food goes half as far again as at first."}]},
	"door": {"name": "Barred Door", "levels": [
		{"need": {"timber": 6, "nails": 4}, "text": "Night raids on the cellar are half as likely."},
		{"need": {"timber": 10, "rope": 2, "iron_ingot": 2}, "tool": ["hammer", "saw"], "text": "No one finds the cellar door."}]},
	"shelves": {"name": "Shelves", "levels": [
		{"need": {"timber": 4, "nails": 4}, "text": "The stash holds four more rows."},
		{"need": {"timber": 8, "nails": 6}, "tool": ["saw"], "text": "Four more rows again."}]},
	"garden": {"name": "Herb Bed", "levels": [
		{"need": {"herbs": 3, "timber": 2}, "text": "A bandage every second morning. Salves and poultices can be made."},
		{"need": {"herbs": 6, "rope": 1, "cloth": 2}, "text": "Also a pot of salve every third morning."}]},
	"bench": {"name": "Osric's Bench", "levels": [
		{"need": {"timber": 2, "nails": 3, "iron_ingot": 1}, "text": "Osric mends armour, for materials. Bandages, splints and ligatures can be made."},
		{"need": {"timber": 4, "iron_ingot": 3, "rope": 1}, "tool": ["hammer"], "text": "Belts and spears can be made."}]},
}
const ORDER := ["kitchen", "door", "shelves", "garden", "bench"]

const RECIPES := [
	{"id": "bandage", "out": "bandage", "n": 1, "need": {"cloth": 2}, "module": "bench", "level": 1},
	{"id": "splint", "out": "splint", "n": 1, "need": {"timber": 1, "cloth": 1}, "module": "bench", "level": 1},
	{"id": "ligature", "out": "ligature", "n": 1, "need": {"leather": 1}, "module": "bench", "level": 1, "tool": ["needle"]},
	{"id": "belt", "out": "leather_belt", "n": 1, "need": {"leather": 2}, "module": "bench", "level": 2, "tool": ["needle"]},
	{"id": "spear", "out": "spear", "n": 1, "need": {"timber": 2, "iron_ingot": 1}, "module": "bench", "level": 2},
	{"id": "salve", "out": "salve", "n": 1, "need": {"herbs": 1, "tallow": 1}, "module": "garden", "level": 1},
	{"id": "poultice", "out": "poultice", "n": 1, "need": {"herbs": 3, "cloth": 1}, "module": "garden", "level": 1},
]

const FOOD_MULT := [1.0, 1.25, 1.5]
const NIGHT_RAID_MULT := [1.0, 0.5, 0.0]
const ROWS_PER_SHELF := 4

var levels := {}
var given := {}    # work id -> {item id: n} handed over toward its next level


func level(module_id: String) -> int:
	return int(levels.get(module_id, 0))


func next_level(module_id: String) -> Dictionary:
	var list: Array = MODULES[module_id].levels
	return list[level(module_id)] if level(module_id) < list.size() else {}


## How many of an item have been handed over toward a work's next level.
func handed(module_id: String, item_id: String) -> int:
	return int(given.get(module_id, {}).get(item_id, 0))


## What the next level still needs handed over: {item id: n}.
func still_needs(module_id: String) -> Dictionary:
	var out := {}
	var lv := next_level(module_id)
	for id in lv.get("need", {}):
		var left := int(lv.need[id]) - handed(module_id, id)
		if left > 0:
			out[id] = left
	return out


## How many of what the next level still needs the stash could hand over now.
func could_give(module_id: String, camp: Campaign) -> int:
	var n := 0
	var left := still_needs(module_id)
	for id in left:
		n += mini(int(left[id]), camp.stash.count(id))
	return n


## Hands over from the stash what it has of what the next level still needs, and builds the level
## if that completes it. Returns {"given": how many things, "built": whether it was built}.
func give(module_id: String, camp: Campaign) -> Dictionary:
	var moved := 0
	var left := still_needs(module_id)
	if not given.has(module_id):
		given[module_id] = {}
	for id in left:
		var n := mini(int(left[id]), camp.stash.count(id))
		if n > 0 and camp.stash.take(id, n):
			given[module_id][id] = handed(module_id, id) + n
			moved += n
	return {"given": moved, "built": build(module_id, camp)}


## "" when the next level can be built (all handed over, tools at hand), else what is missing.
func why_not_build(module_id: String, camp: Campaign) -> String:
	var lv := next_level(module_id)
	if lv.is_empty():
		return "Fully built"
	var left := still_needs(module_id)
	for id in left:
		return "Still needs %d %s" % [int(left[id]), ItemDb.display_name(id)]
	for t in lv.get("tool", []):
		if camp.stash.count(t) < 1:
			return "Needs a %s at hand" % ItemDb.display_name(t)
	return ""


## What still stands between the stash and a work's next level: {item id: n} the stash is short,
## and each tool not at hand as 1. Empty when it can be built now (or is fully built).
func missing(module_id: String, camp: Campaign) -> Dictionary:
	var out := {}
	var lv := next_level(module_id)
	if lv.is_empty():
		return out
	var left := still_needs(module_id)
	for id in left:
		var short := int(left[id]) - camp.stash.count(id)
		if short > 0:
			out[id] = short
	for t in lv.get("tool", []):
		if camp.stash.count(t) < 1:
			out[t] = 1
	return out


## What to do to have a work at a level, as the camp says it: "Build Osric's Bench", or "Build
## Osric's Bench to level 2".
static func build_to(module_id: String, at_level: int) -> String:
	var name: String = MODULES[module_id].name
	return "Build %s" % name if at_level <= 1 else "Build %s to level %d" % [name, at_level]


func build(module_id: String, camp: Campaign) -> bool:
	if why_not_build(module_id, camp) != "":
		return false
	given.erase(module_id)
	levels[module_id] = level(module_id) + 1
	if module_id == "shelves":
		camp.stash.height += ROWS_PER_SHELF
	camp.note("%s %s." % [MODULES[module_id].name, "improved" if level(module_id) > 1 else "built"])
	for line in camp.progress.add_xp(Progress.BUILT_XP):
		camp.note(line)
	return true


func why_not_craft(recipe: Dictionary, camp: Campaign) -> String:
	if level(recipe.module) < int(recipe.level):
		return build_to(recipe.module, int(recipe.level))
	return _missing(recipe.need, recipe.get("tool", []), camp.stash)


func craft(recipe: Dictionary, camp: Campaign) -> bool:
	if why_not_craft(recipe, camp) != "":
		return false
	_spend(recipe.need, camp.stash)
	camp.receive(Item.make(recipe.out, int(recipe.n)))
	return true


func food_mult() -> float:
	return FOOD_MULT[level("kitchen")]


func night_raid_mult() -> float:
	return NIGHT_RAID_MULT[level("door")]


func extra_stash_rows() -> int:
	return ROWS_PER_SHELF * level("shelves")


## What the herb bed gives in the morning of a given day.
func morning_yield(day: int) -> Array[Item]:
	var out: Array[Item] = []
	if level("garden") >= 1 and day % 2 == 0:
		out.append(Item.make("bandage"))
	if level("garden") >= 2 and day % 3 == 0:
		out.append(Item.make("salve"))
	return out


func _missing(need: Dictionary, tools: Array, stash: ItemGrid) -> String:
	for id in need:
		if stash.count(id) < int(need[id]):
			return "Needs %d %s" % [int(need[id]), ItemDb.display_name(id)]
	for t in tools:
		if stash.count(t) < 1:
			return "Needs a %s" % ItemDb.display_name(t)
	return ""


func _spend(need: Dictionary, stash: ItemGrid) -> void:
	for id in need:
		stash.take(id, int(need[id]))


func to_dict() -> Dictionary:
	return {"levels": levels.duplicate(), "given": given.duplicate(true)}


## Reads both this shape and the older one (work id -> level).
func load_from(d: Dictionary) -> void:
	var lv: Dictionary = d.get("levels") if d.get("levels") is Dictionary else d
	var raw_given := SaveRead.dict_at(d, "given")
	levels = {}
	given = {}
	for id in MODULES:
		levels[id] = clampi(SaveRead.whole_at(lv, id), 0, (MODULES[id].levels as Array).size())
		var g := SaveRead.dict_at(raw_given, id)
		for item_id in g:
			if ItemDb.has(str(item_id)):
				if not given.has(id):
					given[id] = {}
				given[id][str(item_id)] = maxi(0, SaveRead.whole(g[item_id]))
