extends SceneTree
## Makes the pictures of the things that have a model (every weapon and shield, every piece of
## armour for the head, the body and the legs, and the things you use and a quest wants, whose
## little models are tools/item_props.gd) from the model itself, so that what is in
## a slot of the stash is the thing you will hold or be seen in: each is stood up (armour as it
## hangs on a man standing straight, the man himself left out), turned a little to the light,
## and photographed square-on with nothing behind it, into
## assets/ui/items/<item id>.png at PX pixels to a cell of the grid. ItemPictures draws these
## where one exists, and an icon for everything else.
##   godot --path . -s tools/bake_item_pictures.gd          (needs a window: it renders)
##   ... -- --only=mail_coif,straw_hat                    (only these items' pictures)
## Run it again when a model or an item's size in the grid changes, then --import.

const PX := 128            # pixels to a cell
const OUT := "res://assets/ui/items"
const TURNED := 0.5        # radians a weapon is turned about its length, to show its face and its edge
const MARGIN := 0.03       # of the picture, left clear all round
const ARMS_DOWN := 1.15    # radians a man's arms are let down from straight out, to show a coat
const ARMS_DOWN_NARROW := 0.52   # how much narrower a coat is with them down


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var sword_script: GDScript = load("res://game/gear/sword.gd")
	var shield_script: GDScript = load("res://game/gear/shield_model.gd")
	var weapons: Dictionary = (load("res://game/gear/weapons.gd") as GDScript).get_script_constant_map().ALL
	var props: GDScript = load("res://tools/item_props.gd")
	var made := 0
	var only := Args.list("--only")
	for id: String in ItemDb.ITEMS:
		if not only.is_empty() and not only.has(id):
			continue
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
		var cells := Vector2i(int(def.get("w", 1)), int(def.get("h", 1)))
		var picture: Image = null
		if thing == null:
			thing = props.call("make", id)   # a thing you use, or a quest's: its own little model
		if thing:
			picture = await _photograph(thing, cells)
		elif WornDb.WORN.has(id):
			picture = await _photograph_worn(str(WornDb.WORN[id][""]), cells)
		if picture == null:
			continue
		picture.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT, id]))
		made += 1
		print("  %s  %dx%d" % [id, picture.get_width(), picture.get_height()])
	print("made %d pictures in %s" % [made, OUT])
	quit()


## A piece of armour photographed as it hangs on a man standing straight with his arms let down
## from the stance it was forged in (arms straight out), the man himself left out.
func _photograph_worn(piece: String, cells: Vector2i) -> Image:
	var built: Array = (load("res://game/fighters/character_model.gd") as GDScript).call("build")
	var man: Node3D = built[0]
	var skel := built[1] as Skeleton3D
	(built[2] as AnimationPlayer).free()   # no clip: he stands as the pieces were made to hang
	man.rotation.y = 0.4
	var coat := str(WornDb.PIECES[piece].slot) == "body"
	return await _photograph(man, cells, func() -> void:
		WornMesh.on(skel, piece)
		for side: String in ["l", "r"]:
			_let_down(skel, "upperarm_" + side), ARMS_DOWN_NARROW if coat else 1.0)


## Lets an arm down from straight out to hanging a little off the body, about the way he faces.
func _let_down(skel: Skeleton3D, bone_name: String) -> void:
	var bone := skel.find_bone(bone_name)
	if bone < 0:
		return
	var rest := skel.get_bone_global_rest(bone)
	var down := Basis(Vector3(0, 0, 1), -ARMS_DOWN if rest.origin.x > 0.0 else ARMS_DOWN) * rest.basis
	var parent := skel.get_bone_global_rest(skel.get_bone_parent(bone)).basis
	skel.set_bone_pose_rotation(bone, (parent.inverse() * down).get_rotation_quaternion())


## A thing photographed square-on, filling a picture the shape of its place in the grid. Once it
## is in the scene 'then' is called, if given (to hang something on it); it is framed by the
## bounds of all it is made of, as it rests, taken as only 'narrow' of their width (a coat with its
## arms let down is narrower than it rests).
func _photograph(thing: Node3D, cells: Vector2i, then := Callable(), narrow := 1.0) -> Image:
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
	if then.is_valid():
		then.call()
	await process_frame
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var box := _bounds(thing)
	var shape := float(cells.x) / float(cells.y)
	cam.size = maxf(box.size.y, box.size.x * narrow / shape) / (1.0 - MARGIN * 2.0)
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
