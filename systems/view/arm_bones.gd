class_name ArmBones
extends RefCounted
## One arm's bones as they rest, in the skeleton's own space, and what the hand bone's frame means:
## which way the fingers run, where the back of the hand faces, which side the thumb is on. The
## view of a held weapon (HandSeat, FingerWrap, ViewArm) is worked out from these alone, so it holds
## for either hand and for any skeleton that names its bones this way.

const RIG_FILE := "res://forge/data/rig.json"
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky"]

var side := "r"
var rest := {}                  # a bone's name without its side ("hand", "index_01") -> Transform3D
var along := Vector3.UP         # in the hand's frame: from the wrist to the knuckles
var back := Vector3.RIGHT       # in the hand's frame: out of the back of the hand
var to_thumb := Vector3.BACK    # in the hand's frame: across the palm to the thumb's side
var forearm := 0.24             # metres, elbow to wrist
var upper := 0.25               # metres, shoulder to elbow


## Every bone of an arm the view needs, without its side.
static func stems() -> Array[String]:
	var out: Array[String] = ["clavicle", "upperarm", "lowerarm", "hand"]
	for finger: String in FINGERS + (["thumb"] as Array[String]):
		for joint in 3:
			out.append("%s_0%d" % [finger, joint + 1])
		out.append(finger + "_04_leaf")
	return out


static func of_skeleton(skel: Skeleton3D, which: String) -> ArmBones:
	var arm := ArmBones.new()
	arm.side = which
	for stem in stems():
		var bone := skel.find_bone(stem + "_" + which)
		if bone >= 0:
			arm.rest[stem] = skel.get_bone_global_rest(bone)
	arm._measure()
	return arm


## The game's own rig as the forge exports it: for working a hold out with no scene.
static func of_file(which: String, path := RIG_FILE) -> ArmBones:
	var arm := ArmBones.new()
	arm.side = which
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var wanted := {}
	for stem in stems():
		wanted[stem + "_" + which] = stem
	for bone: Dictionary in raw.bones:
		if wanted.has(str(bone.name)):
			arm.rest[wanted[str(bone.name)]] = Transform3D(Basis(_v(bone.x), _v(bone.y), _v(bone.z)), _v(bone.at))
	arm._measure()
	return arm


## A bone's rest in the hand's own frame.
func in_hand(stem: String) -> Transform3D:
	return (rest.hand as Transform3D).affine_inverse() * (rest[stem] as Transform3D)


## A bone's rest against the bone it hangs from.
func against_parent(stem: String) -> Transform3D:
	return (rest[parent_of(stem)] as Transform3D).affine_inverse() * (rest[stem] as Transform3D)


static func parent_of(stem: String) -> String:
	match stem:
		"upperarm":
			return "clavicle"
		"lowerarm":
			return "upperarm"
		"hand":
			return "lowerarm"
	var joint := stem.get_slice("_", 1)
	if joint == "01":
		return "hand"
	return "%s_0%d" % [stem.get_slice("_", 0), int(joint) - 1]


func _measure() -> void:
	var knuckle := in_hand("middle_01").origin
	along = _axis_nearest(knuckle)
	to_thumb = _axis_nearest(in_hand("index_01").origin - in_hand("pinky_01").origin)
	back = along.cross(to_thumb)
	if back.dot(in_hand("thumb_02").origin) > 0.0:   # the thumb hangs to the palm's side of the hand
		back = -back
	forearm = (rest.hand as Transform3D).origin.distance_to((rest.lowerarm as Transform3D).origin)
	upper = (rest.lowerarm as Transform3D).origin.distance_to((rest.upperarm as Transform3D).origin)


## The frame's own axis (one of six) that a direction lies nearest.
static func _axis_nearest(way: Vector3) -> Vector3:
	var best := Vector3.RIGHT
	for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		if absf(way.dot(axis)) > absf(way.dot(best)):
			best = axis
	return best * signf(way.dot(best))


static func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
