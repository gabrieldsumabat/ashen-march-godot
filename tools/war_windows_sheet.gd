extends SceneTree
## Every window of the holy war's stained glass (WarWindows) on one sheet, to look them over.
##   godot --path . -s tools/war_windows_sheet.gd -- --out=shots/war/windows.png

const CELL := Vector2(640, 360)
const ACROSS := 4


func _initialize() -> void:
	var out := "shots/war/windows.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var rows := ceili(float(WarWindows.KINDS.size()) / ACROSS)
	var view := SubViewport.new()   # off the screen, so the sheet can be bigger than it
	view.size = Vector2i(int(CELL.x) * ACROSS, int(CELL.y) * rows)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sheet := ColorRect.new()
	sheet.color = Color("1a1612")
	sheet.size = Vector2(view.size)
	view.add_child(sheet)
	for i in WarWindows.KINDS.size():
		var cell := Control.new()
		cell.position = Vector2((i % ACROSS) * CELL.x, (i / ACROSS) * CELL.y) + Vector2(6, 6)
		cell.size = CELL - Vector2(12, 12)
		cell.add_child(StoryPages.Leaf.new(WarWindows.KINDS[i]))
		sheet.add_child(cell)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(out)
	print("wrote ", out)
	quit()
