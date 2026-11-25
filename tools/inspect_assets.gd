extends SceneTree
## Headless report on imported character assets: skeletons, meshes, animation names.
## Godot_console.exe --headless --path <project> --script res://tools/inspect_assets.gd

const FILES := [
	"res://assets/quaternius/animation_library_2/Unreal-Godot/UAL2_Standard.glb",
	"res://assets/quaternius/base_characters/Base Characters/Godot - UE/Superhero_Male_FullBody.gltf",
	"res://assets/quaternius/outfits_fantasy/Exports/glTF (Godot-Unreal)/Outfits/Male_Peasant.gltf",
	"res://assets/quaternius/outfits_fantasy/Exports/glTF (Godot-Unreal)/Outfits/Male_Ranger.gltf",
]


func _init() -> void:
	for f in FILES:
		print("==== ", f)
		var ps: PackedScene = load(f)
		if ps == null:
			print("  (failed to load)")
			continue
		var root := ps.instantiate()
		_walk(root, 1)
		root.free()
	quit()


func _walk(n: Node, depth: int) -> void:
	var pad := "  ".repeat(depth)
	if n is Skeleton3D:
		var names := []
		for i in n.get_bone_count():
			names.append(n.get_bone_name(i))
		print(pad, "Skeleton3D '", n.name, "' ", n.get_bone_count(), " bones: ", ", ".join(names.slice(0, 70)))
	elif n is MeshInstance3D:
		var aabb: AABB = n.get_aabb()
		print(pad, "Mesh '", n.name, "' size ", aabb.size, " surfaces ", n.mesh.get_surface_count() if n.mesh else 0)
	elif n is AnimationPlayer:
		var names: PackedStringArray = n.get_animation_list()
		print(pad, "AnimationPlayer ", names.size(), " anims: ", ", ".join(names))
	for c in n.get_children():
		_walk(c, depth + 1)
