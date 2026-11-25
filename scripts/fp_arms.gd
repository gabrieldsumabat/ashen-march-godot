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
var fist_bias := 1.0            # how much of the fist-to-grip miss each pass corrects

var _b := {}


func _ready() -> void:
	var s := get_skeleton()
	for n in ["upperarm_r", "lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l",
			"middle_01_r", "middle_02_r", "middle_03_r", "middle_01_l", "middle_02_l", "middle_03_l"]:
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
	# fingers closed first, so the fist's centre can be measured below
	for bi in _b.fingers:
		s.set_bone_pose_rotation(bi, s.get_bone_pose_rotation(bi) * Quaternion(Vector3.RIGHT, deg_to_rad(curl_deg)))
	var to_skel := s.global_transform.affine_inverse()
	var grip_g: Transform3D = to_skel * right_target.global_transform
	# right hand: wrist placed so the grip runs through the closed fist, turned the way the weapon is turned
	var hand_g: Transform3D = grip_g * grip_offset.affine_inverse()
	_grip(s, "r", hand_g.basis.get_rotation_quaternion(), hand_g.origin, grip_g.origin, Vector3(-0.6, -1.0, -0.3))
	# left hand: on the shaft, or resting low out of view
	if off_hand_at != 0.0 and weapon and is_instance_valid(weapon):
		var at: Vector3 = to_skel * (weapon.global_transform * Vector3(0, off_hand_at, 0))
		var rot := (hand_g.basis * Basis(Vector3.FORWARD, PI)).get_rotation_quaternion()
		_grip(s, "l", rot, at + (hand_g.origin - grip_g.origin), at, Vector3(0.3, -1.0, 0.5))  # elbow down and forward, out of view
	elif left_rest:
		_reach(s, _b.upperarm_l, _b.lowerarm_l, _b.hand_l, to_skel * left_rest.global_position, Vector3(0.6, -1.0, -0.3))


func _grip(s: Skeleton3D, side: String, rot: Quaternion, wrist: Vector3, grip: Vector3, pole: Vector3) -> void:
	## reach the wrist toward 'wrist', then nudge it until the fist's centre sits on 'grip'
	var ua: int = _b["upperarm_" + side]
	var la: int = _b["lowerarm_" + side]
	var ha: int = _b["hand_" + side]
	for i in 3:
		_reach(s, ua, la, ha, wrist, pole)
		_set_global_rot(s, ha, rot)
		var m1: int = _b["middle_01_" + side]
		if m1 < 0:
			return
		var c := (s.get_bone_global_pose(m1).origin + s.get_bone_global_pose(_b["middle_02_" + side]).origin
			+ s.get_bone_global_pose(_b["middle_03_" + side]).origin) / 3.0
		wrist -= (c - grip) * fist_bias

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
