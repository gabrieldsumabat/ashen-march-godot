class_name GripRig
extends SkeletonModifier3D
## Runs after the animation each frame: curls the fingers round a grip, and for two-handed
## weapons reaches the left hand to the shaft with a two-bone arm IK (elbow kept on its side).

var weapon: Node3D             # the weapon node held by the right hand
var off_hand_at := 0.0         # metres along the weapon's shaft for the left hand; 0 = one-handed
var curl_deg := 70.0           # how far the fingers close
var thumb_deg := 35.0

const FINGERS := ["index", "middle", "ring", "pinky"]


const SPIN_FILE := "res://assets/anims/grip_spin.json"
static var _spins := {}


## Fixed spin of a held weapon about its shaft, per stance clip, written by tools/author_anims.gd.
static func spins() -> Dictionary:
	if _spins.is_empty() and FileAccess.file_exists(SPIN_FILE):
		_spins = JSON.parse_string(FileAccess.get_file_as_string(SPIN_FILE))
	return _spins


## Spin a held weapon about its own shaft so its edge (axe head, blade edge) faces 'forward'.
static func face_edge(w: Node3D, forward: Vector3) -> void:
	var shaft := w.global_transform.basis.y.normalized()
	var edge := w.global_transform.basis.x.normalized()
	var want := forward - shaft * forward.dot(shaft)
	if want.length() < 0.05:
		return
	w.basis = w.basis * Basis(Vector3.UP, edge.signed_angle_to(want.normalized(), shaft))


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
	for b in ["upperarm_l", "lowerarm_l", "hand_l"]:
		_bones[b] = s.find_bone(b)


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null:
		return
	# 1. fingers closed round the grip (both hands: a fist reads better than a flat hand)
	for side in ["l", "r"]:
		for bi in _bones.get("fingers_" + side, []):
			s.set_bone_pose_rotation(bi, s.get_bone_pose_rotation(bi) * Quaternion(Vector3.RIGHT, deg_to_rad(curl_deg)))
		for bi in _bones.get("thumb_" + side, []):
			s.set_bone_pose_rotation(bi, s.get_bone_pose_rotation(bi) * Quaternion(Vector3.RIGHT, deg_to_rad(thumb_deg)))
	# 2. the off hand on the shaft
	if off_hand_at == 0.0 or weapon == null or not is_instance_valid(weapon):
		return
	var ua: int = _bones["upperarm_l"]
	var la: int = _bones["lowerarm_l"]
	var ha: int = _bones["hand_l"]
	if ua < 0 or la < 0 or ha < 0:
		return
	var to_skel := s.global_transform.affine_inverse()
	var target: Vector3 = to_skel * (weapon.global_transform * Vector3(0, off_hand_at, 0))
	var A := s.get_bone_global_pose(ua).origin
	var B := s.get_bone_global_pose(la).origin
	var C := s.get_bone_global_pose(ha).origin
	var a := A.distance_to(B)
	var b := B.distance_to(C)
	var to_t := target - A
	var d := clampf(to_t.length(), 0.05, a + b - 0.001)
	var dir := to_t.normalized()
	# keep the elbow bending the way it already bends
	var pole := (B - A) - dir * (B - A).dot(dir)
	if pole.length() < 0.001:
		pole = Vector3(0, -1, 0)
	pole = pole.normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var new_b := A + dir * a * cos_a + pole * a * sqrt(1.0 - cos_a * cos_a)
	_aim(s, ua, B - A, new_b - A)
	var B2 := s.get_bone_global_pose(la).origin
	var C2 := s.get_bone_global_pose(ha).origin
	_aim(s, la, C2 - B2, (A + dir * d) - B2)


## Turn a bone (in skeleton space) so that 'from' points along 'to'.
func _aim(s: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	if from.length() < 0.0001 or to.length() < 0.0001:
		return
	var q := Quaternion(from.normalized(), to.normalized())
	var g := s.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	var parent := s.get_bone_parent(bone)
	var pg := s.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	s.set_bone_pose_rotation(bone, (pg.inverse() * (q * g)).normalized())
