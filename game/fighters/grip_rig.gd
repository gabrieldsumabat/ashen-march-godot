class_name GripRig
extends SkeletonModifier3D
## Runs after the animation each frame: curls the fingers of both hands closed, as round a grip (a
## fist reads better than a flat hand).

const FINGERS := ["index", "middle", "ring", "pinky"]

var curl_deg := 70.0           # how far the fingers close
var thumb_deg := 35.0

var _bones := {}


func _ready() -> void:
	var s := get_skeleton()
	if s == null:
		return
	for side in ["l", "r"]:
		var list: Array = []
		for f in FINGERS:
			for n in [1, 2, 3]:
				var bi := s.find_bone("%s_0%d_%s" % [f, n, side])
				if bi >= 0:
					list.append(bi)
		_bones["fingers_" + side] = list
		var thumbs: Array = []
		for n in [1, 2, 3]:
			var ti := s.find_bone("thumb_0%d_%s" % [n, side])
			if ti >= 0:
				thumbs.append(ti)
		_bones["thumb_" + side] = thumbs


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null:
		return
	for side in ["l", "r"]:
		for bi in _bones.get("fingers_" + side, []):
			s.set_bone_pose_rotation(bi, s.get_bone_pose_rotation(bi) * Quaternion(Vector3.RIGHT, deg_to_rad(curl_deg)))
		for bi in _bones.get("thumb_" + side, []):
			s.set_bone_pose_rotation(bi, s.get_bone_pose_rotation(bi) * Quaternion(Vector3.RIGHT, deg_to_rad(thumb_deg)))
