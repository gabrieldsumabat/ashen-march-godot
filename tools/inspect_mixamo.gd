extends SceneTree
## Report on an imported Mixamo FBX: node layout, bone names, animation names and lengths.

func _init() -> void:
	for f in ["res://assets/mixamo/sword_shield/X Bot.fbx", "res://assets/mixamo/sword_shield/sword and shield walk.fbx"]:
		print("==== ", f)
		var ps: PackedScene = load(f)
		if ps == null:
			print("  failed")
			continue
		var root := ps.instantiate()
		for n in root.find_children("*", "", true, false):
			if n is Skeleton3D:
				var s := n as Skeleton3D
				print("  Skeleton at ", root.get_path_to(s), " bones ", s.get_bone_count())
				var names := []
				for i in min(s.get_bone_count(), 30):
					names.append(s.get_bone_name(i))
				print("   ", ", ".join(names))
				var hips := s.find_bone(names[0])
				print("   rest[0] ", s.get_bone_rest(hips))
				var la := -1
				for i in s.get_bone_count():
					if s.get_bone_name(i).ends_with("LeftArm"):
						la = i
				if la >= 0:
					print("   LeftArm global rest basis ", s.get_bone_global_rest(la).basis.get_euler() * 57.3, " pos ", s.get_bone_global_rest(la).origin)
			elif n is AnimationPlayer:
				var ap := n as AnimationPlayer
				for a in ap.get_animation_list():
					var an := ap.get_animation(a)
					print("  anim '", a, "' len ", an.length, " tracks ", an.get_track_count(), " first ", an.track_get_path(0) if an.get_track_count() > 0 else "")
		root.free()
	quit()
