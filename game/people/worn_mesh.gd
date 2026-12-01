class_name WornMesh
extends RefCounted
## A forged mesh (the body, his hair, or a piece worn on him) hung on a person's skeleton. The forge
## skins its meshes to the game's bone names round the game's joints (forge/lib/rig.py); the bind
## poses are made here from the skeleton itself, so a piece fits any skeleton with those bones at
## those joints.
##
## The forge names materials for how they are drawn: "skin" takes the skin shader, which can hide
## body regions; a name ending "_cut" has its texture's alpha cut out and is seen from both sides;
## one ending "_open" is seen from both sides (cloth with an open hem).

const FOLDER := "res://assets/people/"
const SKIN_SHADER := preload("res://game/people/skin.gdshader")

static var _meshes := {}
static var _skins := {}
static var _parts := {}


## Adds the mesh under the skeleton and returns it. piece: a file in assets/people, without ".glb".
static func on(skel: Skeleton3D, piece: String) -> MeshInstance3D:
	if not _meshes.has(piece):
		_load(piece, skel)
	var mi := MeshInstance3D.new()
	mi.name = piece.to_pascal_case()
	mi.mesh = _meshes[piece]
	mi.skin = _skins[piece]
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


## Adds only the part of a piece that some bones carry (MeshCut), under the skeleton: a
## forearm and its hand, cut from the body or from a sleeve. called: a name for that choice of
## bones, the same every time it is the same choice. carries: whether a bone of a given name is one.
static func part(skel: Skeleton3D, piece: String, called: String, carries: Callable) -> MeshInstance3D:
	if not _meshes.has(piece):
		_load(piece, skel)
	var key := piece + ":" + called
	if not _parts.has(key):
		var whole: Mesh = _meshes[piece]
		var skin: Skin = _skins[piece]
		var wanted := {}
		for i in skin.get_bind_count():
			if carries.call(String(skin.get_bind_name(i))):
				wanted[i] = true
		var cut := ArrayMesh.new()
		for s in whole.get_surface_count():
			var arrays := whole.surface_get_arrays(s)
			var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			if arrays[Mesh.ARRAY_BONES] == null or arrays[Mesh.ARRAY_INDEX] == null:
				continue
			var bones := PackedInt32Array(arrays[Mesh.ARRAY_BONES])
			var kept := MeshCut.kept(arrays[Mesh.ARRAY_INDEX], bones, PackedFloat32Array(arrays[Mesh.ARRAY_WEIGHTS]), count, wanted)
			if kept.is_empty():
				continue
			arrays[Mesh.ARRAY_INDEX] = kept
			# what the surface says of its bone weights and its custom arrays, kept as it was
			var flags: int = int(whole.surface_get_format(s)) & ~((1 << Mesh.ARRAY_FORMAT_CUSTOM_BASE) - 1) & ~int(Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
			cut.surface_set_material(cut.get_surface_count() - 1, whole.surface_get_material(s))
		_parts[key] = cut
	var mi := MeshInstance3D.new()
	mi.name = (piece + "_" + called).to_pascal_case()
	mi.mesh = _parts[key]
	mi.skin = _skins[piece]
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


## Hides these regions of a body (BodyRegions.ORDER names), and shows the rest.
static func hide_regions(body: MeshInstance3D, regions: Array) -> void:
	body.set_instance_shader_parameter("hidden", BodyRegions.mask(regions))


static func _load(piece: String, skel: Skeleton3D) -> void:
	var scene: Node = (load(FOLDER + piece + ".glb") as PackedScene).instantiate()
	var source: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var skin := Skin.new()
	for i in source.skin.get_bind_count():
		var bone := _bind_bone(source, i)
		skin.add_named_bind(bone, skel.get_bone_global_rest(skel.find_bone(bone)).affine_inverse())
	var mesh := source.mesh
	for s in mesh.get_surface_count():
		mesh.surface_set_material(s, _drawn(mesh.surface_get_material(s) as BaseMaterial3D))
	_meshes[piece] = mesh
	_skins[piece] = skin
	scene.free()


static func _drawn(from: BaseMaterial3D) -> Material:
	var kind := String(from.resource_name)
	if kind == "skin":
		var skin := ShaderMaterial.new()
		skin.shader = SKIN_SHADER
		skin.set_shader_parameter("albedo", from.albedo_texture)
		return skin
	from.vertex_color_use_as_albedo = true   # a piece's baked shadow and dirt (forge: cloth.shade)
	if kind.ends_with("_cut"):
		from.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		from.alpha_scissor_threshold = 0.35
		from.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE   # a soft edge to hair, not a saw's
		from.alpha_antialiasing_edge = 0.3
		from.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif kind.ends_with("_open"):
		from.cull_mode = BaseMaterial3D.CULL_DISABLED
	return from


static func _bind_bone(source: MeshInstance3D, i: int) -> String:
	var named := String(source.skin.get_bind_name(i))
	if named != "":
		return named
	var from: Skeleton3D = source.get_node(source.skeleton)
	return from.get_bone_name(source.skin.get_bind_bone(i))
