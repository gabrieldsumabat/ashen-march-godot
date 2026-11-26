extends SceneTree
## Bakes the light character rig the game runs on: the shared skeleton alone (no meshes, no
## textures) and the Universal Animation Library's clips, both as small project files. The large
## Quaternius source packs are then needed only to run this tool again; the game never loads them.
##
## Run: Godot_console --headless --path <proj> --script res://tools/bake_rig.gd
## Writes assets/rig/rig.tscn and assets/rig/ual2_lib.res

const OUT_DIR := "res://assets/rig/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	# the skeleton, from the source character, stripped to bones
	var built := CharacterModel.build_source("Male_Ranger")
	var src_root: Node3D = built[0]
	var src_skel: Skeleton3D = built[1]
	var rig := Node3D.new()
	rig.name = "Rig"
	var armature := Node3D.new()
	armature.name = "Armature"
	armature.transform = (src_skel.get_parent() as Node3D).transform
	rig.add_child(armature)
	armature.owner = rig
	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	skel.transform = src_skel.transform
	armature.add_child(skel)
	skel.owner = rig
	for i in src_skel.get_bone_count():
		skel.add_bone(src_skel.get_bone_name(i))
	for i in src_skel.get_bone_count():
		skel.set_bone_parent(i, src_skel.get_bone_parent(i))
		skel.set_bone_rest(i, src_skel.get_bone_rest(i))
		skel.set_bone_pose(i, src_skel.get_bone_rest(i))
	var ps := PackedScene.new()
	ps.pack(rig)
	var err := ResourceSaver.save(ps, OUT_DIR + "rig.tscn")
	print("rig: ", skel.get_bone_count(), " bones, save ", error_string(err))
	# the animation library's clips, on their own
	var lib: AnimationLibrary = (built[2] as AnimationPlayer).get_animation_library("")
	var copy := AnimationLibrary.new()
	for a in lib.get_animation_list():
		copy.add_animation(a, lib.get_animation(a))
	err = ResourceSaver.save(copy, OUT_DIR + "ual2_lib.res", ResourceSaver.FLAG_COMPRESS)
	print("ual2: ", copy.get_animation_list().size(), " clips, save ", error_string(err))
	src_root.free()
	rig.free()
	quit()
