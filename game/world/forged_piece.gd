class_name ForgedPiece
## A piece of the world made in the forge (forge/house.py, tree.py, props.py): a house, a tree,
## a cart, as it stands in the game.

const DOOR := preload("res://game/world/door.gd")
const LOOSE := "loose"

static var _looks := {}      # a forged material -> the one copy of it drawn with its weathering, or cut out as leaves
static var _scenes := {}     # a file -> its scene, kept so that standing a hundred fences up reads the file once
static var _shapes := {}     # a mesh -> the one shape that stops things at it, shared by every copy stood up
static var _scattered := {}  # piece -> [[its mesh ready to draw, where it sits in the piece, whether it is leaves]]


## The piece of this name, with its weathering showing. The forge paints weathering into a
## mesh as vertex colour, which an imported material ignores until it is told otherwise.
## A piece must be imported with meshes/generate_lods off (in its .gltf.import): the simpler
## meshes Godot makes for far-off things leave ghost shapes on a gable seen from twenty paces.
## A tree carries its leaves and needles as cards of a picture with holes (forge/tree.py): those
## are cut out along the holes and seen from both sides.
## So is any other picture with holes, in a material named "..._cut" (a rotted rag).
## Its hung parts are made doors (Door), which open when used. solid: it also stops whoever
## walks into it, wall for wall and stone for stone; leaves stop no one, nor does what lies loose
## on a floor (a part named LOOSE: a burnt roof's fallen timbers), which a man walks through
## where a shin-high bar would hold him fast.
static func make(piece: String, solid := false) -> Node3D:
	var made: Node3D = scene("res://assets/world/%s.gltf" % piece).instantiate()
	var doors: Array[Node] = []
	for part: Node in made.find_children("*", "Node3D", true, false):
		if DoorSwing.opens_by_name(part.name) != 0.0 and not part is MeshInstance3D:
			doors.append(part)
	for part: Node in made.find_children("*", "MeshInstance3D", true, false):
		var mesh := (part as MeshInstance3D).mesh
		var leafy := false
		for surface in mesh.get_surface_count():
			var drawn := _drawn(mesh, surface)
			if drawn != mesh.surface_get_material(surface):
				(part as MeshInstance3D).set_surface_override_material(surface, drawn)
			leafy = leafy or _is_leaves(mesh.surface_get_material(surface))
		if solid and not leafy and not doors.has(part.get_parent()) and not str(part.get_parent().name).begins_with(LOOSE):
			_block(part as MeshInstance3D)
	for hung in doors:
		hung.set_script(DOOR)
		(hung as Door).hang()
	return made


## The material a surface of a forged mesh is drawn with: its own, with its weathering showing
## if the forge painted any, and cut out along its holes if it is leaves. One copy is made of
## each and shared by every piece that uses it.
static func _drawn(mesh: Mesh, surface: int) -> Material:
	var from := mesh.surface_get_material(surface)
	var weathered: bool = (mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR) != 0
	var holed := _is_cut(from)
	if not (weathered or holed or _is_leaves(from)) or not from is BaseMaterial3D:
		return from
	var key := [from, weathered]
	if not _looks.has(key):
		var look := from.duplicate() as BaseMaterial3D
		look.vertex_color_use_as_albedo = weathered
		if _is_leaves(from):
			look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			look.alpha_scissor_threshold = 0.4
			look.cull_mode = BaseMaterial3D.CULL_DISABLED
			look.backlight_enabled = true
			look.backlight = Color(0.25, 0.3, 0.12)
		elif holed:
			look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			look.alpha_scissor_threshold = 0.4
			look.cull_mode = BaseMaterial3D.CULL_DISABLED
		_looks[key] = look
	return _looks[key]


## A picture with holes that is not leaves (a rotted rag): the forge names it "..._cut", as it
## does what people wear (WornMesh).
static func _is_cut(material: Material) -> bool:
	return material != null and str(material.resource_name).get_slice(".", 0).ends_with("_cut")


static func _is_leaves(material: Material) -> bool:
	var name := str(material.resource_name) if material else ""
	return name.begins_with("leaf") or name == "needle"


## Many of one piece at once, where none of them is walked into or used (the forest beyond a
## map's edge): drawn together by the square of ground they stand on, each square shown only
## as far off as range_end (0: always). places: where each stands, turned and sized. shadows:
## whether they cast any (far from where anyone walks they need not).
static func scatter(parent: Node3D, piece: String, places: Array[Transform3D], chunk: float, range_end: float, shadows := true) -> void:
	if not _scattered.has(piece):
		var parts := []
		var made: Node3D = (load("res://assets/world/%s.gltf" % piece) as PackedScene).instantiate()
		for part: Node in made.find_children("*", "MeshInstance3D", true, false):
			var mesh := ((part as MeshInstance3D).mesh as ArrayMesh).duplicate() as ArrayMesh
			var leafy := false
			for surface in mesh.get_surface_count():
				leafy = leafy or _is_leaves(mesh.surface_get_material(surface))
				mesh.surface_set_material(surface, _drawn(mesh, surface))
			parts.append([mesh, _within(made, part as Node3D), leafy])
		made.free()
		_scattered[piece] = parts
	var by_square := {}
	for place in places:
		var square := Vector2i(floori(place.origin.x / chunk), floori(place.origin.z / chunk))
		if not by_square.has(square):
			by_square[square] = []
		by_square[square].append(place)
	for square: Vector2i in by_square:
		var here: Array = by_square[square]
		var middle := Vector3((square.x + 0.5) * chunk, 0, (square.y + 0.5) * chunk)
		for part: Array in _scattered[piece]:
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = part[0]
			many.instance_count = here.size()
			for i in here.size():
				var place: Transform3D = here[i]
				many.set_instance_transform(i, Transform3D(place.basis, place.origin - middle) * (part[1] as Transform3D))
			var drawn := MultiMeshInstance3D.new()
			drawn.multimesh = many
			drawn.position = middle
			drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if range_end > 0.0:
				drawn.visibility_range_end = range_end + chunk * 0.71
			parent.add_child(drawn)


## Where a part sits within the piece it belongs to.
static func _within(piece: Node3D, part: Node3D) -> Transform3D:
	var at := Transform3D.IDENTITY
	var node: Node = part
	while node != piece and node is Node3D:
		at = (node as Node3D).transform * at
		node = node.get_parent()
	return at


## The doors hung in a made piece.
static func doors(made: Node3D) -> Array[Door]:
	var out: Array[Door] = []
	for part: Node in made.find_children("*", "Node3D", true, false):
		if part is Door:
			out.append(part)
	return out


## A scene file, read once and kept.
static func scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path]


## Makes a model that is no forged piece (a photographed rock or barrel) stop whoever walks into
## it, as the plain rounded form that holds it: such a model has tens of thousands of faces, and
## a man pressed against every one of them cost a whole frame by himself.
static func make_solid(model: Node3D) -> void:
	for part: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := (part as MeshInstance3D).mesh
		var key := [mesh, "hull"]
		if not _shapes.has(key):
			_shapes[key] = mesh.create_convex_shape(true, true)
		_stop_at(part as MeshInstance3D, _shapes[key])


## Gives a mesh a body of its own shape that stops things from either side of every face: a
## floor is trodden from above and a thin wall met from within.
static func _block(part: MeshInstance3D) -> void:
	if not _shapes.has(part.mesh):
		var faces := part.mesh.create_trimesh_shape()
		faces.backface_collision = true
		_shapes[part.mesh] = faces
	_stop_at(part, _shapes[part.mesh])


static func _stop_at(part: MeshInstance3D, form: Shape3D) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = form
	body.add_child(shape)
	part.add_child(body)
