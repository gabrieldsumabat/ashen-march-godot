class_name CharacterModel
extends RefCounted
## Builds the rig every person stands on: the shared skeleton (bones only; Dresser hangs the forged
## body and what is worn on it) and an AnimationPlayer carrying the forged moves as "fm/<name>".

const RIG := "res://assets/rig/rig.tscn"
const MOVES := "res://assets/anims/forged_lib.res"   # MoveBook's moves, baked by tools/forge_moves.gd

static var _moves: AnimationLibrary


## A rig of its own for one person. Returns [root, skeleton, animation_player].
static func build() -> Array:
	var root: Node3D = (load(RIG) as PackedScene).instantiate()
	var skel: Skeleton3D = root.get_node("Armature/Skeleton3D")
	return [root, skel, _player(root, skel)]


## The body's front in skeleton space (heel to toe, at rest).
static func front(skel: Skeleton3D) -> Vector3:
	var foot := skel.find_bone("foot_r")
	var ball := skel.find_bone("ball_r")
	if foot >= 0 and ball >= 0:
		var f := skel.get_bone_global_rest(ball).origin - skel.get_bone_global_rest(foot).origin
		f.y = 0.0
		if f.length() > 0.001:
			return f.normalized()
	return Vector3(0, 0, 1)


static func _player(root: Node3D, skel: Skeleton3D) -> AnimationPlayer:
	var ap := AnimationPlayer.new()
	root.add_child(ap)
	ap.root_node = ap.get_path_to(skel.get_parent().get_parent())
	if _moves == null:
		_moves = load(MOVES)
	ap.add_animation_library("fm", _moves)
	return ap
