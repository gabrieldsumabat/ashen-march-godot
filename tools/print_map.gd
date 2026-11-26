extends SceneTree
## Prints a map's generated places (ids, positions) for checking by eye.
##   godot --headless --path . -s res://tools/print_map.gd -- dunmere

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var id := args[0] if args.size() > 0 else "dunmere"
	var m := MapDb.get_map(id)
	for list_name in ["buildings", "zones", "starts", "exits", "captives"]:
		for e in m.get(list_name, []):
			print("%s %s %s" % [list_name, e.id, str(e.pos)])
	var ids := PackedStringArray()
	for c in m.containers:
		ids.append("%s%s" % [c.id, " [%s]" % c.lock if c.has("lock") else ""])
	print("containers (%d): %s" % [ids.size(), ", ".join(ids)])
	print("boss %s" % str(m.boss))
	print("anchors %s" % str(m.anchors))
	quit()
