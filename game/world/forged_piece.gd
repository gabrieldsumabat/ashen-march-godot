class_name ForgedPiece
## A piece of the world made in the forge (forge/house.py, tree.py, props.py): a house, a tree,
## a cart, as it stands in the game.

const DOOR := preload("res://game/world/door.gd")


## The piece of this name, with its weathering showing. The forge paints weathering into a
## mesh as vertex colour, which an imported material ignores until it is told otherwise.
## A piece must be imported with meshes/generate_lods off (in its .gltf.import): the simpler
## meshes Godot makes for far-off things leave ghost shapes on a gable seen from twenty paces.
## A tree carries its leaves and needles as cards of a picture with holes (forge/tree.py): those
## are cut out along the holes and seen from both sides.
## Its hung parts are made doors (Door), which open when used. solid: it also stops whoever
## walks into it, wall for wall and stone for stone; leaves stop no one.
static func make(piece: String, solid := false) -> Node3D:
	var made: Node3D = (load("res://assets/world/%s.gltf" % piece) as PackedScene).instantiate()
	var doors: Array[Node] = []
	for part: Node in made.find_children("*", "Node3D", true, false):
		if DoorSwing.opens_by_name(part.name) != 0.0 and not part is MeshInstance3D:
			doors.append(part)
	for part: Node in made.find_children("*", "MeshInstance3D", true, false):
		var mesh := (part as MeshInstance3D).mesh
		var leafy := false
		for surface in mesh.get_surface_count():
			if mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR:
				var look := mesh.surface_get_material(surface).duplicate() as BaseMaterial3D
				look.vertex_color_use_as_albedo = true
				(part as MeshInstance3D).set_surface_override_material(surface, look)
			var name := str(mesh.surface_get_material(surface).resource_name)
			if name.begins_with("leaf") or name == "needle":
				leafy = true
				var cut := mesh.surface_get_material(surface).duplicate() as BaseMaterial3D
				cut.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				cut.alpha_scissor_threshold = 0.4
				cut.cull_mode = BaseMaterial3D.CULL_DISABLED
				cut.backlight_enabled = true
				cut.backlight = Color(0.25, 0.3, 0.12)
				(part as MeshInstance3D).set_surface_override_material(surface, cut)
		if solid and not leafy and not doors.has(part.get_parent()):
			_block(part as MeshInstance3D)
	for hung in doors:
		hung.set_script(DOOR)
		(hung as Door).hang()
	return made


## The doors hung in a made piece.
static func doors(made: Node3D) -> Array[Door]:
	var out: Array[Door] = []
	for part: Node in made.find_children("*", "Node3D", true, false):
		if part is Door:
			out.append(part)
	return out


## Makes a model that is no forged piece (a photographed barrel) stop whoever walks into it.
static func make_solid(model: Node3D) -> void:
	for part: Node in model.find_children("*", "MeshInstance3D", true, false):
		_block(part as MeshInstance3D)


## Gives a mesh a body of its own shape that stops things from either side of every face: a
## floor is trodden from above and a thin wall met from within.
static func _block(part: MeshInstance3D) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var faces := part.mesh.create_trimesh_shape()
	faces.backface_collision = true
	shape.shape = faces
	body.add_child(shape)
	part.add_child(body)
