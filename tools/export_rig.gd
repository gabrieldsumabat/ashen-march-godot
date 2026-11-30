extends SceneTree
## Writes the game skeleton's rest pose for the forge (Blender), so bodies and worn pieces are made
## round the same joints the animations turn. Positions are in the skeleton's own space, in Godot
## axes (x left, y up, z forward).
##
## Run: Godot_console --headless --path <proj> --script res://tools/export_rig.gd
## Writes forge/data/rig.json

const OUT := "res://forge/data/rig.json"


func _initialize() -> void:
	var built := CharacterModel.build()
	var root: Node3D = built[0]
	var skel: Skeleton3D = built[1]
	var bones: Array = []
	for i in skel.get_bone_count():
		var rest := skel.get_bone_global_rest(i)
		var p := rest.origin
		var b := rest.basis
		bones.append({"name": skel.get_bone_name(i), "parent": skel.get_bone_parent(i),
			"at": [p.x, p.y, p.z],
			"x": [b.x.x, b.x.y, b.x.z], "y": [b.y.x, b.y.y, b.y.z], "z": [b.z.x, b.z.y, b.z.z]})
	var armature := skel.get_parent() as Node3D
	var to_root := armature.transform * skel.transform
	var of_bone := {}
	for i in skel.get_bone_count():
		var region := BodyRegions.of_bone(skel.get_bone_name(i))
		if region != "":
			of_bone[skel.get_bone_name(i)] = region
	var out := {"bones": bones, "skeleton_scale": to_root.basis.get_scale().x,
		"regions": {"order": BodyRegions.ORDER, "of_bone": of_bone},
		"clips": (built[2] as AnimationPlayer).get_animation_list()}
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	print("rig: ", bones.size(), " bones, armature ", armature.transform, " skeleton ", skel.transform)
	for i in skel.get_bone_count():
		var p := skel.get_bone_global_rest(i).origin
		print("  %-16s parent %-14s at (%.3f, %.3f, %.3f)" % [skel.get_bone_name(i), skel.get_bone_name(skel.get_bone_parent(i)) if skel.get_bone_parent(i) >= 0 else "-", p.x, p.y, p.z])
	root.free()
	quit()
