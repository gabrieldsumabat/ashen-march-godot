class_name FPArms
extends SkeletonModifier3D
## First-person arms: a character's arms, held by the camera, posed every frame by two-bone IK so
## the right hand grips the weapon and the left hand either joins it on the shaft (two-handed
## weapons) or rests low and out of the way. Fingers close round the grip.

var right_target: Node3D        # where the right hand's grip is (the weapon hand node)
var weapon: Node3D              # the held weapon (for the off hand's place on the shaft)
var off_hand_at := 0.0          # metres along the weapon for the left hand; 0 = one-handed
var left_rest: Node3D           # where the left hand rests with a one-handed weapon
var grip_offset := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.08, 0.02))  # weapon in the hand
var curl_deg := 75.0

var _b := {}


func _ready() -> void:
	var s := get_skeleton()
	for n in ["upperarm_r", "lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l"]:
		_b[n] = s.find_bone(n)
	var fingers: Array = []
	for side in ["l", "r"]:
		for f in ["index", "middle", "ring", "pinky", "thumb"]:
			for k in [1, 2, 3]:
				var bi := s.find_bone("%s_0%d_%s" % [f, k, side])
				if bi >= 0:
					fingers.append(bi)
	_b["fingers"] = fingers


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null or right_target == null:
		return
	var to_skel := s.global_transform.affine_inverse()
	# right hand: the wrist sits where the grip is, turned the way the weapon is turned
	var hand_g: Transform3D = to_skel * right_target.global_transform * grip_offset.affine_inverse()
	_reach(s, _b.upperarm_r, _b.lowerarm_r, _b.hand_r, hand_g.origin, Vector3(-0.6, -1.0, -0.3))
	_set_global_rot(s, _b.hand_r, hand_g.basis.get_rotation_quaternion())
	# left hand: on the shaft, or resting low
	var left_pos := Vector3.ZERO
	var have_left := false
	if off_hand_at != 0.0 and weapon and is_instance_valid(weapon):
		left_pos = to_skel * (weapon.global_transform * Vector3(0, off_hand_at, 0))
		have_left = true
	elif left_rest:
		left_pos = to_skel * left_rest.global_position
		have_left = true
	if have_left:
		_reach(s, _b.upperarm_l, _b.lowerarm_l, _b.hand_l, left_pos, Vector3(0.6, -1.0, -0.3))
		if off_hand_at != 0.0:
			_set_global_rot(s, _b.hand_l, (hand_g.basis * Basis(Vector3.FORWARD, PI)).get_rotation_quaternion())
	# fingers closed round the grip
	for bi in _b.fingers:
		s.set_bone_pose_rotation(bi, s.get_bone_pose_rotation(bi) * Quaternion(Vector3.RIGHT, deg_to_rad(curl_deg)))


func _reach(s: Skeleton3D, ua: int, la: int, ha: int, target: Vector3, pole_hint: Vector3) -> void:
	## two-bone IK: put the wrist (start of 'ha') at target, elbow bending toward pole_hint
	if ua < 0 or la < 0 or ha < 0:
		return
	var A := s.get_bone_global_pose(ua).origin
	var B := s.get_bone_global_pose(la).origin
	var C := s.get_bone_global_pose(ha).origin
	var a := A.distance_to(B)
	var b := B.distance_to(C)
	var to_t := target - A
	var d := clampf(to_t.length(), 0.05, a + b - 0.002)
	var dir := to_t.normalized()
	var pole := pole_hint - dir * pole_hint.dot(dir)
	if pole.length() < 0.001:
		pole = Vector3(0, -1, 0)
	pole = pole.normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var new_b := A + dir * a * cos_a + pole * a * sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	_aim(s, ua, B - A, new_b - A)
	var B2 := s.get_bone_global_pose(la).origin
	var C2 := s.get_bone_global_pose(ha).origin
	_aim(s, la, C2 - B2, (A + dir * d) - B2)


func _aim(s: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	if from.length() < 0.0001 or to.length() < 0.0001:
		return
	var q := Quaternion(from.normalized(), to.normalized())
	var g := s.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	_set_global_rot(s, bone, q * g)


func _set_global_rot(s: Skeleton3D, bone: int, g: Quaternion) -> void:
	var parent := s.get_bone_parent(bone)
	var pg := s.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	s.set_bone_pose_rotation(bone, (pg.inverse() * g).normalized())
