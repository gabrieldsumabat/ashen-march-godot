extends SceneTree
## What a raid on Dunmere holds, by the kind of place it lies in and by what it is: containers,
## cells, silver's worth and items of each category (ItemDb), summed over a few seeds. The measure
## to hold the bands' agendas (FactionDb.WANTS) and what their men carry against.
##   godot --headless --path . -s res://tools/loot_by_place.gd -- [--seeds=5]


func _initialize() -> void:
	var seeds := Args.whole("--seeds", 5)
	var by_place := {}
	var by_category := {}
	for s in range(1, seeds + 1):
		var raid := RaidSetup.create({"map_id": "dunmere", "seed": s * 7, "day": 1, "start_id": "cellar"})
		for c: RaidContainer in raid.containers.values():
			var row: Dictionary = by_place.get_or_add(c.place, {"containers": 0, "cells": 0, "worth": 0.0, "categories": {}})
			row.containers += 1
			for it in c.grid.items():
				var cells := it.width() * it.height()
				row.cells += cells
				row.worth += it.value()
				var cat: Dictionary = row.categories.get_or_add(it.category(), {"cells": 0, "worth": 0.0})
				cat.cells += cells
				cat.worth += it.value()
				var all: Dictionary = by_category.get_or_add(it.category(), {"cells": 0, "worth": 0.0, "items": 0})
				all.cells += cells
				all.worth += it.value()
				all.items += 1
	var places := by_place.keys()
	places.sort_custom(func(a: String, b: String) -> bool: return float(by_place[a].worth) > float(by_place[b].worth))
	for p: String in places:
		var row: Dictionary = by_place[p]
		var cats := []
		for k: String in row.categories:
			cats.append("%s %d cells %.0f" % [k, int(row.categories[k].cells) / seeds, float(row.categories[k].worth) / seeds])
		print("%-11s %3d containers %4d cells %6.0f silver | %s" % [p if p != "" else "(none)", int(row.containers) / seeds, int(row.cells) / seeds, float(row.worth) / seeds, ", ".join(cats)])
	for k: String in by_category:
		print("ALL %-9s %4d items %4d cells %6.0f silver" % [k, int(by_category[k].items) / seeds, int(by_category[k].cells) / seeds, float(by_category[k].worth) / seeds])
	quit()
