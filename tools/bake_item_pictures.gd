extends SceneTree
## Makes the pictures of the things that have a forged model (every weapon and shield) from the
## model itself, so that what is in a slot of the stash is the thing you will hold: each is stood
## up, turned a little to the light, and photographed square-on with nothing behind it, into
## assets/ui/items/<item id>.png at PX pixels to a cell of the grid. ItemPictures draws these
## where one exists, and its old flat drawings for everything else.
##   godot --path . -s tools/bake_item_pictures.gd          (needs a window: it renders)
## Run it again when a model or an item's size in the grid changes, then --import.

const PX := 128            # pixels to a cell
const OUT := "res://assets/ui/items"
const TURNED := 0.5        # radians a weapon is turned about its length, to show its face and its edge
const MARGIN := 0.03       # of the picture, left clear all round


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var sword_script: GDScript = load("res://game/gear/sword.gd")
	var shield_script: GDScript = load("res://game/gear/shield_model.gd")
	var weapons: Dictionary = (load("res://game/gear/weapons.gd") as GDScript).get_script_constant_map().ALL
	var made := 0
	for id: String in ItemDb.ITEMS:
		var def: Dictionary = ItemDb.ITEMS[id]
		var thing: Node3D = null
		match str(def.get("cat", "")):
			"weapon":
				var model := str(def.get("model", (weapons.get(str(def.get("rig", "")), {}) as Dictionary).get("model", "")))
				if model != "":
					thing = sword_script.new(model)
					thing.rotation.y = TURNED
			"shield":
				thing = shield_script.call("for_item", Item.make(id))
				thing.rotation.y = 0.35
		if thing == null:
			continue
		var cells := Vector2i(int(def.get("w", 1)), int(def.get("h", 1)))
		var picture := await _photograph(thing, cells)
		picture.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT, id]))
		made += 1
		print("  %s  %dx%d" % [id, picture.get_width(), picture.get_height()])
	print("made %d pictures in %s" % [made, OUT])
	quit()


## A thing photographed square-on, filling a picture the shape of its place in the grid.
func _photograph(thing: Node3D, cells: Vector2i) -> Image:
	var view := SubViewport.new()
	view.size = cells * PX
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(thing)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.72, 0.68)
	env.ambient_light_energy = 1.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	view.add_child(world)
	for light: Array in [[Vector3(-35, 30, 0), 3.2, Color(1.0, 0.96, 0.88)], [Vector3(-10, -35, 0), 1.6, Color(0.85, 0.9, 1.0)]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_energy = light[1]
		sun.light_color = light[2]
		view.add_child(sun)
	await process_frame
	var box := _bounds(thing)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var shape := float(cells.x) / float(cells.y)
	var tall := maxf(box.size.y, box.size.x / shape) / (1.0 - MARGIN * 2.0)
	cam.size = tall
	cam.position = box.get_center() + Vector3(0, 0, 4.0)
	cam.near = 0.05
	cam.far = 10.0
	view.add_child(cam)
	cam.current = true
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	view.queue_free()
	return picture


## The box round every mesh of a thing, in the space the thing is in.
func _bounds(thing: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		if not part.visible:
			continue
		var here := (thing.transform * _to_thing(part, thing)) * part.get_aabb()
		box = here if first else box.merge(here)
		first = false
	return box


func _to_thing(part: Node3D, thing: Node3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	var at: Node = part
	while at != thing and at != null:
		out = (at as Node3D).transform * out
		at = at.get_parent()
	return out
