class_name FPArms
extends SkeletonModifier3D
## First-person arms, posed hand-first the way first-person melee games frame them: the fist is
## closed round the grip with the handle running diagonally across the palm, the wrist stays
## neutral (the forearm carries straight on from the back of the hand), and the elbow is wherever
## that forearm leads, normally below the bottom edge of the screen. The upper arm is placed last,
## aimed at the elbow from the shoulder.
##
## Hand frame: the knuckles point along the weapon's edge (player.gd rolls the weapon so its edge
## faces away from the forearm), the index finger sits on the blade side of the grip.

const REACH := 0.98     # of the arm's length: the furthest a grip is held, the elbow never quite locked

var right_target: Node3D        # the weapon hand node: origin = grip, +Y = blade, +X = edge
var weapon: Node3D              # the held weapon (for the off hand's place on the shaft)
var off_hand_at := 0.0          # metres along the weapon for the left hand; 0 = one-handed
var left_rest: Node3D           # where the left hand rests with a one-handed weapon
var left_grip: Node3D           # a shield's grip (FPShield): the left hand closes round it instead
var view: Node3D                # the camera, for the elbow hint below
var elbow_hint_l := Vector3(-0.45, -0.5, -0.15)   # camera space: where a left forearm comes from
# camera space: the shield arm's shoulder, held still (the idle stance sways the torso a hand's
# breadth either way, which pulled the fist off the grip and the elbow into the view), low and
# to the left and within reach of the grip lowered, raised and punched out
var shield_shoulder := Vector3(-0.3, -0.25, -0.3)
# camera space: the left shoulder with both hands on the weapon, held still for the same reason,
# low and to the left, so the left arm rises into view from the corner rather than from mid-air
var two_hand_shoulder := Vector3(-0.2, -0.38, 0.0)
# camera space: the weapon arm's shoulder with one hand on the weapon, held still (Player.ARM_SHOULDER):
# the fist's knuckles point on from it, so the wrist is straight only if the arm hangs from there
var right_shoulder := Vector3(0.16, -0.2, 0.05)
var curl_deg := 80.0     # each finger joint, so the fingertips press into the palm
var thumb_deg := 35.0    # the thumb closes over the index finger
var grip_tilt := deg_to_rad(30.0)   # the handle crosses the palm diagonally, blade tipped toward the knuckles
var wrist_cock := deg_to_rad(10.0)  # wrist bent thumb-up: the forearm rises from below while the blade stays upright

var _b := {}
var _frame := {}   # per side: hand-local finger/knuckle frame, elbow offset, lower-arm relation


func _ready() -> void:
	var s := get_skeleton()
	for side in ["l", "r"]:
		for n in ["upperarm", "lowerarm", "hand", "index_01", "pinky_01", "middle_01", "middle_02", "middle_03"]:
			_b[n + "_" + side] = s.find_bone(n + "_" + side)
	var fingers: Array = []
	for side in ["l", "r"]:
		for f in ["index", "middle", "ring", "pinky", "thumb"]:
			for k in [1, 2, 3]:
				var bi := s.find_bone("%s_0%d_%s" % [f, k, side])
				if bi >= 0:
					fingers.append(bi)
	_b["fingers"] = fingers
	# the body's front in skeleton space (from the foot to the ball of the foot): elbows flex that way
	var front := Vector3(0, 0, 1)
	var foot := s.find_bone("foot_r")
	var ball := s.find_bone("ball_r")
	if foot >= 0 and ball >= 0:
		var fv := s.get_bone_global_rest(ball).origin - s.get_bone_global_rest(foot).origin
		fv.y = 0.0
		if fv.length() > 0.001:
			front = fv.normalized()
	for side in ["l", "r"]:
		var h: Transform3D = s.get_bone_global_rest(_b["hand_" + side])
		var la: Transform3D = s.get_bone_global_rest(_b["lowerarm_" + side])
		var ua: Transform3D = s.get_bone_global_rest(_b["upperarm_" + side])
		var u_rest := (la.origin - ua.origin).normalized()
		var hi := h.affine_inverse()
		var f: Vector3 = hi.basis * (s.get_bone_global_rest(_b["middle_01_" + side]).origin - h.origin)
		var k: Vector3 = hi.basis * (s.get_bone_global_rest(_b["pinky_01_" + side]).origin
			- s.get_bone_global_rest(_b["index_01_" + side]).origin)
		_frame[side] = {
			"local": _ortho(f, k),
			"elbow": hi * la.origin,                      # elbow in hand space (rest = straight wrist)
			"la_rel": h.basis.orthonormalized().inverse() * la.basis.orthonormalized(),
			"upper_len": ua.origin.distance_to(la.origin),
			"fore_len": la.origin.distance_to(h.origin),
			# the elbow's hinge, in the upper arm's rest frame: the forearm flexes toward the front
			"ua_frame": _ortho(u_rest, u_rest.cross(front)).transposed() * ua.basis.orthonormalized(),
			"ua_la": ua.basis.orthonormalized().inverse() * la.basis.orthonormalized(),
		}


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null or right_target == null:
		return
	for bi in _b.fingers:
		var deg := thumb_deg if String(s.get_bone_name(bi)).begins_with("thumb") else curl_deg
		s.set_bone_pose_rotation(bi, s.get_bone_pose_rotation(bi) * Quaternion(Vector3.RIGHT, deg_to_rad(deg)))
	var to_skel := s.global_transform.affine_inverse()
	var grip: Transform3D = to_skel * right_target.global_transform
	var blade := grip.basis.y.normalized()
	var edge := grip.basis.x.normalized()
	# one-handed, the arm hangs from the still shoulder; with both hands on a long weapon, from the
	# body's own (the stance turns it side-on)
	var sh_r: Vector3 = to_skel * (view.global_transform * right_shoulder) if view and off_hand_at == 0.0 else s.get_bone_global_pose(_b.upperarm_r).origin
	_hold(s, "r", grip.origin, blade, edge, sh_r)
	if off_hand_at != 0.0 and weapon and is_instance_valid(weapon):
		var at: Vector3 = to_skel * (weapon.global_transform * Vector3(0, off_hand_at, 0))
		var from: Vector3 = (to_skel * (view.global_transform * elbow_hint_l)) if view else at + Vector3(0, -1, 0)
		var along := at - from
		var knuck := along - blade * blade.dot(along)
		if knuck.length() < 0.01:
			knuck = edge
		var sh2: Vector3 = to_skel * (view.global_transform * two_hand_shoulder) if view else s.get_bone_global_pose(_b.upperarm_l).origin
		_hold(s, "l", at, blade, knuck.normalized(), sh2)
	elif left_grip and is_instance_valid(left_grip):
		var g: Transform3D = to_skel * left_grip.global_transform
		var sh: Vector3 = to_skel * (view.global_transform * shield_shoulder) if view else s.get_bone_global_pose(_b.upperarm_l).origin
		_hold(s, "l", g.origin, g.basis.y.normalized(), g.basis.x.normalized(), sh)
	elif left_rest:
		var lp: Vector3 = to_skel * left_rest.global_position
		var ua: int = _b.upperarm_l
		var sh := s.get_bone_global_pose(ua).origin
		_aim(s, ua, s.get_bone_global_pose(_b.lowerarm_l).origin - sh, lp - sh)


## Close one hand round the grip at 'grip' (handle along 'blade'), knuckles leading along 'knuckles';
## the arm hangs from 'shoulder' when one is given, else from the body's shoulder.
func _hold(s: Skeleton3D, side: String, grip: Vector3, blade: Vector3, knuckles: Vector3, shoulder := Vector3.INF) -> void:
	var fr: Dictionary = _frame[side]
	var ct := cos(grip_tilt)
	var st := sin(grip_tilt)
	var fingers := (blade * st + knuckles * ct).normalized()          # direction of the back of the hand
	var index_to_pinky := -(blade * ct - knuckles * st).normalized()  # across the knuckles, away from the blade
	var rot: Basis = _ortho(fingers, index_to_pinky) * (fr.local as Basis).transposed()
	var bend_axis := fingers.cross(blade)
	var arm_rot := rot
	if bend_axis.length() > 0.01:
		arm_rot = Basis(bend_axis.normalized(), wrist_cock) * rot
	var wrist := grip
	for i in 2:
		_place(s, side, rot, arm_rot, wrist, shoulder)
		var c := (s.get_bone_global_pose(_b["middle_01_" + side]).origin
			+ s.get_bone_global_pose(_b["middle_02_" + side]).origin
			+ s.get_bone_global_pose(_b["middle_03_" + side]).origin) / 3.0
		wrist += grip - c


func _place(s: Skeleton3D, side: String, rot: Basis, arm_rot: Basis, wrist: Vector3, shoulder: Vector3) -> void:
	var fr: Dictionary = _frame[side]
	var ua: int = _b["upperarm_" + side]
	var la: int = _b["lowerarm_" + side]
	var ha: int = _b["hand_" + side]
	# where the hand-first pose would like the elbow: the two-bone IK bends toward it
	var elbow_hint: Vector3 = wrist + arm_rot * (fr.elbow as Vector3)
	var a := float(fr.upper_len)
	var b := float(fr.fore_len)
	var sh := shoulder if shoulder.is_finite() else s.get_bone_global_pose(ua).origin
	var to_w := wrist - sh
	var beyond := to_w.length() - (a + b) * REACH
	if beyond > 0.0:
		# a grip past the arm's length: the shoulder goes forward (it is out of view), so the fist
		# never lets go
		sh += to_w.normalized() * beyond
		to_w = wrist - sh
	var d := clampf(to_w.length(), absf(a - b) + 0.01, a + b - 0.002)
	var dir := to_w.normalized()
	var pole := elbow_hint - sh
	pole -= dir * pole.dot(dir)
	if pole.length() < 0.001:
		pole = Vector3(0, -1, 0) - dir * dir.y
	pole = pole.normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var elbow := sh + dir * a * cos_a + pole * a * sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var reach := sh + dir * d                     # the wrist, held off the shoulder if the grip comes too near it
	var u := (elbow - sh).normalized()
	var f := (reach - elbow).normalized()
	# elbow hinge: the upper arm rolls so the forearm flexes toward the arm's front, as a real
	# elbow does (the axis is perpendicular to both segments)
	var hinge := u.cross(f)
	if hinge.length() < 0.01:
		hinge = u.cross(pole)
	hinge = hinge.normalized()
	var ua_b: Basis = _ortho(u, hinge) * (fr.ua_frame as Basis)
	_set_global(s, ua, Transform3D(ua_b, sh))
	# forearm: straight-on from the upper arm, flexed about the hinge; its twist is shared halfway
	# with the hand, so neither the elbow nor the wrist wrings
	var flex := u.angle_to(f)
	var la_hinge: Basis = Basis(hinge, flex) * ua_b * (fr.ua_la as Basis)
	var la_hand: Basis = arm_rot * (fr.la_rel as Basis)
	var q_hand := la_hand.get_rotation_quaternion()
	var q_h := la_hinge.get_rotation_quaternion()
	# swing the hand-driven forearm onto the forearm's real direction, then blend the twist
	var cur_dir: Vector3 = (la_hand * (la_hinge.inverse() * f)).normalized()
	q_hand = Quaternion(cur_dir, f) * q_hand
	_set_global(s, la, Transform3D(Basis(q_h.slerp(q_hand, 0.5)), elbow))
	_set_global(s, ha, Transform3D(rot, reach))


static func _ortho(a: Vector3, b: Vector3) -> Basis:
	var e1 := a.normalized()
	var e2 := (b - e1 * e1.dot(b)).normalized()
	return Basis(e1, e2, e1.cross(e2))


func _aim(s: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	if from.length() < 0.0001 or to.length() < 0.0001:
		return
	var q := Quaternion(from.normalized(), to.normalized())
	var g := s.get_bone_global_pose(bone)
	g.basis = Basis(q) * g.basis.orthonormalized()
	_set_global(s, bone, g)


func _set_global(s: Skeleton3D, bone: int, g: Transform3D) -> void:
	var parent := s.get_bone_parent(bone)
	var pg := s.get_bone_global_pose(parent) if parent >= 0 else Transform3D()
	var local := pg.affine_inverse() * Transform3D(g.basis.orthonormalized(), g.origin)
	s.set_bone_pose_position(bone, local.origin)
	s.set_bone_pose_rotation(bone, local.basis.get_rotation_quaternion())
