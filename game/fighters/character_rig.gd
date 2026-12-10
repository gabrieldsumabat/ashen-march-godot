class_name CharacterRig
extends RefCounted
## One person's rig as CharacterModel.build makes it: the scene's root, the skeleton in it, and the
## AnimationPlayer carrying the forged moves.

var root: Node3D
var skeleton: Skeleton3D
var player: AnimationPlayer


func _init(rig_root: Node3D, skel: Skeleton3D, moves: AnimationPlayer) -> void:
	root = rig_root
	skeleton = skel
	player = moves
