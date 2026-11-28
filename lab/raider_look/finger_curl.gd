extends Node
## Closes a rig's fingers into a grip after its clip has posed it (our clips leave fingers straight:
## the block men have mittens). Each joint turns about the hand's own curl axis, so it follows the
## hand wherever the swing takes it. Runs between the AnimationPlayer and PoseCopy.

const CURL := [70.0, 80.0, 50.0]   # degrees at the first, second and third joint
const FINGERS := ["index", "middle", "ring", "pinky"]
const THUMB := [25.0, 30.0, 10.0]

var skel: Skeleton3D


func _init() -> void:
	process_priority = 500


func _process(_delta: float) -> void:
	if skel == null:
		return
	for side in ["l", "r"]:
		var hand := skel.find_bone("hand_" + side)
		if hand < 0:
			continue
		var turn := skel.get_bone_global_pose(hand).basis.get_rotation_quaternion() * skel.get_bone_global_rest(hand).basis.get_rotation_quaternion().inverse()
		var sign := -1.0 if side == "l" else 1.0
		var axis := turn * Vector3.BACK   # +Z: in our T-pose the fingers bend about the forward axis
		for f in FINGERS:
			_curl(f, side, axis, sign, CURL)
		_curl("thumb", side, turn * Vector3.RIGHT, sign, THUMB)


func _curl(finger: String, side: String, axis: Vector3, sign: float, angles: Array) -> void:
	for j in 3:
		var b := skel.find_bone("%s_0%d_%s" % [finger, j + 1, side])
		if b < 0:
			continue
		var world := skel.get_bone_global_pose(b).basis.get_rotation_quaternion()
		var local_axis := (world.inverse() * axis).normalized()
		var q := skel.get_bone_pose_rotation(b) * Quaternion(local_axis, sign * deg_to_rad(angles[j]))
		skel.set_bone_pose_rotation(b, q.normalized())
