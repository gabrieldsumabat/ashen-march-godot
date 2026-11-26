class_name CharacterModel
extends RefCounted
## Builds a Quaternius character: an outfit, the base character's head on the same skeleton,
## and an AnimationPlayer carrying the Universal Animation Library clips.

const Q := "res://assets/quaternius/"
const OUTFITS := Q + "outfits_fantasy/Exports/glTF (Godot-Unreal)/Outfits/"
const BODIES := Q + "base_characters/Base Characters/Godot - UE/"
const ANIMS := Q + "animation_library_2/Unreal-Godot/UAL2_Standard.glb"

const MX_LIB := "res://assets/anims/mixamo_lib.res"
static var _lib: AnimationLibrary
static var _mx: AnimationLibrary
const AU_LIB := "res://assets/anims/authored_lib.res"
static var _au: AnimationLibrary
static var _heads := {}


const RIG := "res://assets/rig/rig.tscn"           # the bare skeleton (tools/bake_rig.gd)
const RIG_LIB := "res://assets/rig/ual2_lib.res"    # the animation library's clips


## A character rig for the game: the shared skeleton (no meshes; the block style hangs its own
## body on it) with every animation library. Returns [root, skeleton, animation_player].
## 'outfit' only matters when the light rig hasn't been baked yet (then the source packs are used).
static func build(outfit := "Male_Ranger", body := "Superhero_Male_FullBody") -> Array:
	if not ResourceLoader.exists(RIG):
		return build_source(outfit, body)
	var root: Node3D = (load(RIG) as PackedScene).instantiate()
	var skel: Skeleton3D = root.get_node("Armature/Skeleton3D")
	if _lib == null:
		_lib = load(RIG_LIB)
	return [root, skel, _player(root, skel)]


static func _player(root: Node3D, skel: Skeleton3D) -> AnimationPlayer:
	var ap := AnimationPlayer.new()
	root.add_child(ap)
	ap.root_node = ap.get_path_to(skel.get_parent().get_parent())
	ap.add_animation_library("", _lib)
	if _mx == null and ResourceLoader.exists(MX_LIB):
		_mx = load(MX_LIB)
	if _mx:
		ap.add_animation_library("mx", _mx)   # Mixamo clips baked onto this skeleton (tools/bake_mixamo.gd)
	if _au == null and ResourceLoader.exists(AU_LIB):
		_au = load(AU_LIB)
	if _au:
		ap.add_animation_library("au", _au)   # hand-authored moves (tools/author_anims.gd)
	return ap


## The original build from the Quaternius source packs (outfit meshes, the base body's head):
## only tools/bake_rig.gd needs it now. Returns [root, skeleton, animation_player].
static func build_source(outfit: String, body := "Superhero_Male_FullBody") -> Array:
	var root: Node3D = load(OUTFITS + outfit + ".gltf").instantiate()
	var skel: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	var base: Node = load(BODIES + body + ".gltf").instantiate()
	for mi in base.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh and m.skin and m.name.begins_with("SuperHero"):
			m.mesh = head_only(m.mesh, m.skin)
		m.owner = null
		m.get_parent().remove_child(m)
		skel.add_child(m)
		m.transform = Transform3D()
		m.skeleton = NodePath("..")
	base.free()
	if _lib == null:
		var lib_scene: Node = load(ANIMS).instantiate()
		var src: AnimationPlayer = lib_scene.find_children("*", "AnimationPlayer", true, false)[0]
		_lib = src.get_animation_library(src.get_animation_library_list()[0])
		lib_scene.free()
	skel.name = "Skeleton3D"
	var holder := skel.get_parent()
	holder.name = "Armature"
	var ap := AnimationPlayer.new()
	root.add_child(ap)
	ap.root_node = ap.get_path_to(holder.get_parent())
	ap.add_animation_library("", _lib)
	if _mx == null and ResourceLoader.exists(MX_LIB):
		_mx = load(MX_LIB)
	if _mx:
		ap.add_animation_library("mx", _mx)   # Mixamo clips baked onto this skeleton (tools/bake_mixamo.gd)
	if _au == null and ResourceLoader.exists(AU_LIB):
		_au = load(AU_LIB)
	if _au:
		ap.add_animation_library("au", _au)   # hand-authored moves (tools/author_anims.gd)
	return [root, skel, ap]


static func head_only(mesh: Mesh, skin: Skin) -> ArrayMesh:
	if _heads.has(mesh):
		return _heads[mesh]
	var keep := {}
	for i in skin.get_bind_count():
		var bn := String(skin.get_bind_name(i))
		if bn == "Head" or bn == "neck_01":
			keep[i] = true
	var arr := mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var nv := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := bones.size() / nv
	var is_head := PackedByteArray()
	is_head.resize(nv)
	for v in nv:
		var w := 0.0
		for k in per:
			if keep.has(bones[v * per + k]):
				w += weights[v * per + k]
		is_head[v] = 1 if w > 0.5 else 0
	var out_idx := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if is_head[idx[t]] and is_head[idx[t + 1]] and is_head[idx[t + 2]]:
			out_idx.append_array([idx[t], idx[t + 1], idx[t + 2]])
	arr[Mesh.ARRAY_INDEX] = out_idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(0, mesh.surface_get_material(0))
	_heads[mesh] = out
	return out


## A copy of a skinned mesh keeping only triangles mostly bound to bones whose names end with
## 'suffix' (e.g. "_r": the right arm only).
static func side_only(mesh: Mesh, skin: Skin, suffix: String) -> ArrayMesh:
	return bones_only(mesh, skin, func(bn: String) -> bool: return bn.ends_with(suffix))


## A copy of a skinned mesh keeping only triangles mostly bound to bones the predicate accepts.
static func bones_only(mesh: Mesh, skin: Skin, accept: Callable) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var nv := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var per := bones.size() / maxi(nv, 1)
		var keep_bone := {}
		for i in skin.get_bind_count():
			if accept.call(String(skin.get_bind_name(i))):
				keep_bone[i] = true
		var keep_v := PackedByteArray()
		keep_v.resize(nv)
		for v in nv:
			var w := 0.0
			for k in per:
				if keep_bone.has(bones[v * per + k]):
					w += weights[v * per + k]
			keep_v[v] = 1 if w > 0.5 else 0
		var new_idx := PackedInt32Array()
		for t3 in range(0, idx.size(), 3):
			if keep_v[idx[t3]] and keep_v[idx[t3 + 1]] and keep_v[idx[t3 + 2]]:
				new_idx.append_array([idx[t3], idx[t3 + 1], idx[t3 + 2]])
		arr[Mesh.ARRAY_INDEX] = new_idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(si, mesh.surface_get_material(si))
	return out
