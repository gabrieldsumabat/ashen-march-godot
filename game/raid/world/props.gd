class_name Props
extends RefCounted
## The things that stand about a map: chests and sacks, the well and the gallows, carts,
## stalls, tents, graves, hay, fires. Each is a piece made in the forge, or for crates, barrels
## and tables a photographed model (PropPieces says which).

const LAIN := "fm/ease_fall_back"   # how a dead man by the road lies: as one felled from in front
const DEAD_PALLOR := Color(0.74, 0.78, 0.76)   # what a day dead does to the colour of his skin

static var _model_mats := {}


static func iron() -> StandardMaterial3D:
	return WorldTex.surface("iron")


## A photographed model set down at xf, darkened from clean and new to years in the wet.
static func model(parent: Node3D, name: String, scale: float, tone: Color, xf: Transform3D) -> void:
	var key := "%s_%s" % [name, tone.to_html()]
	var meshes := WorldTex.model_meshes(name)
	for mesh_name in meshes:
		var mesh: Mesh = meshes[mesh_name]
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.transform = xf * Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3.ZERO)
		mi.material_override = _model_material(key, mesh, tone)
		parent.add_child(mi)


static func _model_material(key: String, mesh: Mesh, tone: Color) -> Material:
	if not _model_mats.has(key):
		var src := mesh.surface_get_material(0) as StandardMaterial3D
		var m: StandardMaterial3D = src.duplicate() if src else StandardMaterial3D.new()
		m.albedo_color = tone
		m.roughness = 0.9
		_model_mats[key] = m
	return _model_mats[key]


## Stands a prop of the given kind up at xf. fires collects [position, size] for its flame.
static func add(parent: Node3D, kind: String, xf: Transform3D, rng: RandomNumberGenerator, fires: Array) -> void:
	var roll := rng.randi()
	if PropPieces.is_model(kind):
		var entry: Array = PropPieces.MODELS[kind]
		model(parent, str(entry[0]), float(entry[1]), Color(0.54, 0.49, 0.44), xf)
	var piece := PropPieces.piece(kind, roll)
	if piece != "":
		var made := ForgedPiece.make(piece)
		made.transform = xf
		parent.add_child(made)
	if PropPieces.FALLEN.has(kind):
		_fallen_man(parent, xf * Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.9, 0, 0.3)))
	if PropPieces.has_flame(kind):
		var flame: Array = PropPieces.FLAMES[kind]
		fires.append([xf * Vector3(0, float(flame[0]), 0), float(flame[1])])


## A dead man lying where he fell, in the plain clothes of the road: the forged body, held at
## the last moment of a fall.
static func _fallen_man(parent: Node3D, xf: Transform3D) -> void:
	var built := CharacterModel.build()
	var root: Node3D = built.root
	var skel: Skeleton3D = built.skeleton
	for part in skel.get_children():
		if part is MeshInstance3D:
			part.visible = false
	var dresser := Dresser.new(skel)
	var his := ManLook.of(hash(xf.origin))
	his.tone = (his.tone as Color) * DEAD_PALLOR
	dresser.be(his)
	var stain := ForgedPiece.make(Fx.POOL_PIECE)
	stain.transform = xf * Transform3D(Basis(Vector3.UP, 1.1), Vector3(0.1, 0, 0.2))
	parent.add_child(stain)
	dresser.wear(WornLook.of({}, ""))
	root.transform = xf
	parent.add_child(root)
	var moves: AnimationPlayer = built.player
	if moves.has_animation(LAIN):
		moves.play(LAIN)
		moves.seek(moves.current_animation_length, true)
		moves.speed_scale = 0.0
