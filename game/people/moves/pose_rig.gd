class_name PoseRig
extends RefCounted
## Solves a whole-body pose from a few controls, for moves made from scratch (MoveBook).
##
## The weapon comes first: a pose says where the grip is and where the blade points, the right hand
## is put on the grip the one way a fist holds it, and the arm is solved back from there (two-bone
## IK, most of the hand's roll taken by the forearm as a real forearm takes it). So the wrist is
## never asked to do what a wrist cannot. Feet are planted the same way and the legs solved up to
## the hips.
##
## Everything is in the character's own space: x his left, y up, z forward, metres and degrees.
## Turns are Vector3(pitch, yaw, roll): pitch tips forward, yaw turns to his left, roll lifts his
## left side. Controls (all optional; DEFAULTS is a man standing at ease, sword low):
##   hips        Vector3  the pelvis moved from where it rests
##   hips_turn   Vector3  the pelvis turned
##   chest_turn  Vector3  the chest turned against the hips, spread up the spine
##   head_turn   Vector3  the head turned against the chest, half of it in the neck
##   foot_l/_r   Vector3  where the ankle stands over the ground (y: lifted off it)
##   toe_l/_r    float    the foot turned out (positive) or in
##   heel_l/_r   float    the heel lifted, degrees
##   grip        Vector3  the middle of the right fist on the weapon
##   point       Vector3  where the blade points
##   edge        Vector3  where its true edge faces (the knuckles' side); zero: wherever the arm
##                        holds it easiest, the knuckles away from the elbow
##   edge_free   float    degrees the blade may roll off that edge to ease the wrist (eased_edge)
##   elbow_r/_l  Vector3  which way the elbow leans
##   hand_l      Vector3  the left wrist
##   roll_l      float    the left forearm rolled thumb-up from palm-down; the hand lies along it
##   fingers_l   Vector3  where the left hand's fingers point, if not along the forearm
##   palm_l      Vector3  where its palm then faces
##   off_hand    float    metres up the weapon from the grip where the left fist also holds it
##                        (negative: below the right hand, by the pommel); 0: the left hand is free

const RIG_FILE := "res://forge/data/rig.json"

## How a weapon sits in the right hand bone (Sword: grip at its origin, blade along its +Y, true
## edge along its +X): the blade leaves the fist by the thumb, the edge faces as the knuckles do,
## and the grip lies slantwise across the palm as a hand holds it, tipping the blade 30 degrees
## toward the fingers.
const SEAT_AT := Vector3(-0.03, 0.085, 0.0)
const SEAT := Basis(Vector3(0, 0.866, -0.5), Vector3(0, 0.5, 0.866), Vector3(1, 0, 0))

const FOREARM_ROLL := 0.8      # the share of the hand's roll the forearm takes
## Degrees the blade may roll off the edge the arm gives it (knuckles away from the elbow) to ease
## the wrist. Small: a blade rolled far strikes with its flat.
const EDGE_GIVE := 8.0
## Degrees a wrist bends each way before the hand gives (_arm): toward the palm, the back of the
## hand, the thumb, the little finger.
const WRIST_MOST := {"palm": 55.0, "back": 50.0, "thumb": 18.0, "little": 35.0}
const WRIST_ROLL_MOST := 35.0  # degrees left to the wrist's own twist
const OFF_HAND_NEAREST := 0.16  # metres: as near the right hand as the left slides down a haft

const DEFAULTS := {
	"hips": Vector3.ZERO, "hips_turn": Vector3.ZERO, "chest_turn": Vector3.ZERO, "head_turn": Vector3.ZERO,
	"foot_l": Vector3(0.12, 0, 0), "foot_r": Vector3(-0.12, 0, 0), "toe_l": 8.0, "toe_r": 8.0, "heel_l": 0.0, "heel_r": 0.0,
	"grip": Vector3(-0.3, 0.85, 0.15), "point": Vector3(0, -0.3, 1), "edge": Vector3.ZERO, "edge_free": 8.0,
	"elbow_r": Vector3(-0.5, -0.6, -0.6), "elbow_l": Vector3(0.5, -0.6, -0.6),
	"hand_l": Vector3(0.3, 0.85, 0.1), "roll_l": 70.0, "fingers_l": Vector3.ZERO, "palm_l": Vector3.ZERO, "off_hand": 0.0,
}

var names: PackedStringArray = []
var parent: PackedInt32Array = []
var rest: Array[Transform3D] = []      # each bone's rest in the skeleton's space
var _index := {}
var _seat_l := Basis.IDENTITY          # how the weapon sits in the left fist: the right hand's seat, mirrored
var _seat_at_l := Vector3.ZERO


func _init() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RIG_FILE))
	for b: Dictionary in raw.bones:
		_index[str(b.name)] = names.size()
		names.append(str(b.name))
		parent.append(int(b.parent))
		rest.append(Transform3D(Basis(_v(b.x), _v(b.y), _v(b.z)), _v(b.at)))
	var mine := rest[bone("hand_l")].basis.inverse()
	var his := rest[bone("hand_r")].basis
	var edge := mine * _mirrored(his * SEAT.x)
	var blade := mine * _mirrored(his * SEAT.y)
	_seat_l = Basis(edge, blade, edge.cross(blade))
	_seat_at_l = mine * _mirrored(his * SEAT_AT)


static func _mirrored(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z)


static func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func bone(bone_name: String) -> int:
	return int(_index[bone_name])


## Every bone's place in the skeleton's space for these controls.
func solve(controls: Dictionary) -> Array[Transform3D]:
	var c := DEFAULTS.merged(controls, true)
	if (c.edge as Vector3) == Vector3.ZERO:
		c["edge"] = eased_edge(c)
	var turn: Array[Basis] = []      # how far each bone is turned from its rest, in the skeleton's space
	var at: Array[Vector3] = []
	turn.resize(names.size())
	at.resize(names.size())
	var hips := _trunk(c, turn, at)
	_right_arm(c, turn, at)
	_left_arm(c, turn, at)
	_leg("l", c, turn, at, hips)
	_leg("r", c, turn, at, hips)
	var out: Array[Transform3D] = []
	for i in names.size():
		if not _solved(names[i]):
			_carry(i, turn, at)
		out.append(Transform3D(turn[i] * rest[i].basis, at[i]))
	return out


## Hips, spine, head and the roots of the limbs. Returns the hips' turn.
func _trunk(c: Dictionary, turn: Array[Basis], at: Array[Vector3]) -> Basis:
	for i in names.size():
		turn[i] = Basis.IDENTITY
		at[i] = rest[i].origin
	var hips := turned(c.hips_turn)
	var pelvis := bone("pelvis")
	turn[pelvis] = hips
	at[pelvis] = rest[pelvis].origin + (c.hips as Vector3)
	var chest := turned(c.chest_turn)
	var third := Basis(Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion(), 1.0 / 3.0))
	var spine := hips
	for bone_name: String in ["spine_01", "spine_02", "spine_03"]:
		spine = spine * third
		_carry(bone(bone_name), turn, at)
		turn[bone(bone_name)] = spine
	var head := turned(c.head_turn)
	var half := Basis(Quaternion.IDENTITY.slerp(head.get_rotation_quaternion(), 0.5))
	_carry(bone("neck_01"), turn, at)
	turn[bone("neck_01")] = spine * half
	_carry(bone("Head"), turn, at)
	turn[bone("Head")] = spine * head
	for side: String in ["l", "r"]:
		_carry(bone("clavicle_" + side), turn, at)
		_carry(bone("upperarm_" + side), turn, at)
		_carry(bone("thigh_" + side), turn, at)
	return hips


## The edge nearest the one asked for (within "edge_free" degrees of roll about the blade) that
## is easiest on the wrist. A move settles this once for each key (MoveBook), so the blade never
## flickers between two answers from one frame to the next.
func eased_edge(controls: Dictionary) -> Vector3:
	var c := DEFAULTS.merged(controls, true)
	var turn: Array[Basis] = []
	var at: Array[Vector3] = []
	turn.resize(names.size())
	at.resize(names.size())
	_trunk(c, turn, at)
	var hand := bone("hand_r")
	var free := float(c.edge_free)
	if (c.edge as Vector3) == Vector3.ZERO:   # none asked for: the knuckles face away from the elbow
		_two_bone(bone("upperarm_r"), bone("lowerarm_r"), hand, c.grip, c.elbow_r, Vector3.BACK, turn, at)
		c["edge"] = (c.grip as Vector3) - at[bone("lowerarm_r")]
		free = EDGE_GIVE
	var weapon := weapon_frame(c)
	var best := weapon.basis.x
	var least := INF
	for step in range(-18, 19):
		var spun := Basis(weapon.basis.y, deg_to_rad(free * step / 18.0)) * weapon.basis
		var hand_turn := spun * SEAT.inverse() * rest[hand].basis.inverse()
		var cost := _wrist_cost("r", weapon.origin, SEAT_AT, hand_turn, c.elbow_r, turn, at) + 0.15 * absf(step / 18.0)
		if cost < least:
			least = cost
			best = spun.x
	return best

## Each bone's pose against its parent, as a Skeleton3D takes it (rotation; origin for the pelvis).
func local(global: Array[Transform3D]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in names.size():
		out.append(global[i] if parent[i] < 0 else global[parent[i]].affine_inverse() * global[i])
	return out


## How hard a pose is on a wrist, in degrees: "bend" any way, "roll" its own twist, "to_thumb"
## (negative: to the little finger) and "to_palm" (negative: to the back of the hand).
func wrist_strain(global: Array[Transform3D], side: String) -> Dictionary:
	var fore := bone("lowerarm_" + side)
	var hand := bone("hand_" + side)
	var q := ((global[hand].basis * rest[hand].basis.inverse()).inverse() * (global[fore].basis * rest[fore].basis.inverse())).get_rotation_quaternion().inverse()
	var axis := (rest[hand].origin - rest[fore].origin).normalized()
	var roll := _twist(q, axis)
	var bend := (q * roll.inverse()).normalized()
	var v := bend.get_axis().normalized() * rad_to_deg(bend.get_angle()) if bend.get_angle() > 1e-5 else Vector3.ZERO
	var to_thumb := roll * rest[hand].basis.x
	var to_palm := roll * rest[hand].basis.z * (1.0 if side == "r" else -1.0)
	return {"bend": rad_to_deg(bend.get_angle()), "roll": absf(rad_to_deg(_signed_angle(roll, axis))),
		"to_thumb": v.dot(to_thumb), "to_palm": v.dot(to_palm)}


static func turned(degrees: Vector3) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(degrees.y)) * Basis(Vector3.RIGHT, deg_to_rad(degrees.x)) * Basis(Vector3.BACK, deg_to_rad(degrees.z))


## The weapon's place in the skeleton's space for these controls: grip at its origin, blade +Y.
static func weapon_frame(controls: Dictionary) -> Transform3D:
	var c := DEFAULTS.merged(controls, true)
	var point := (c.point as Vector3).normalized()
	var edge := c.edge as Vector3
	edge = (edge - point * edge.dot(point)).normalized()
	return Transform3D(Basis(edge, point, edge.cross(point)), c.grip)


func _solved(bone_name: String) -> bool:
	var stem := bone_name.trim_suffix("_l").trim_suffix("_r")
	return stem in ["root", "pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle", "upperarm", "lowerarm", "hand", "thigh", "calf", "foot"]


## A bone that only follows its parent: turned as it is, standing off it as at rest.
func _carry(i: int, turn: Array[Basis], at: Array[Vector3]) -> void:
	var p := parent[i]
	if p < 0:
		return
	turn[i] = turn[p]
	at[i] = at[p] + turn[p] * (rest[i].origin - rest[p].origin)


func _right_arm(c: Dictionary, turn: Array[Basis], at: Array[Vector3]) -> void:
	var hand := bone("hand_r")
	var weapon := weapon_frame(c)
	_arm("r", weapon.origin, SEAT_AT, weapon.basis * SEAT.inverse() * rest[hand].basis.inverse(), c.elbow_r, turn, at)


## How near its limits a wrist would be with the hand turned so: 0 at ease, 1 at a limit, more past
## it. with_roll: its own twist counted too.
func _wrist_cost(side: String, held: Vector3, held_at: Vector3, hand_turn: Basis, lean: Vector3, turn: Array[Basis], at: Array[Vector3], with_roll := false) -> float:
	var fore := bone("lowerarm_" + side)
	var hand := bone("hand_" + side)
	var axis := (rest[hand].origin - rest[fore].origin).normalized()
	var wrist := held - hand_turn * rest[hand].basis * held_at
	var bent := _two_bone(bone("upperarm_" + side), fore, hand, wrist, lean, Vector3.BACK, turn, at)
	var between := (bent.inverse() * hand_turn).get_rotation_quaternion()
	var roll := _twist(between, axis)
	var bend := (between * roll.inverse()).normalized()
	var v := bend.get_axis().normalized() * rad_to_deg(bend.get_angle()) if bend.get_angle() > 1e-5 else Vector3.ZERO
	var dev := v.dot(roll * rest[hand].basis.x)
	var flex := v.dot(roll * rest[hand].basis.z) * (1.0 if side == "r" else -1.0)
	var dev_share := dev / (WRIST_MOST.thumb if dev > 0.0 else WRIST_MOST.little)
	var flex_share := flex / (WRIST_MOST.palm if flex > 0.0 else WRIST_MOST.back)
	var roll_share := rad_to_deg(absf(_signed_angle(roll, axis))) * (1.0 - FOREARM_ROLL) / WRIST_ROLL_MOST if with_roll else 0.0
	return dev_share * dev_share + flex_share * flex_share + roll_share * roll_share


func _left_arm(c: Dictionary, turn: Array[Basis], at: Array[Vector3]) -> void:
	var hand := bone("hand_l")
	if float(c.off_hand) != 0.0:
		_left_on_weapon(float(c.off_hand), c.elbow_l, turn, at)
		return
	if (c.fingers_l as Vector3) != Vector3.ZERO:
		var rest_frame := _frame(rest[hand].basis.y, Vector3.DOWN)
		var want := _frame((c.fingers_l as Vector3).normalized(), c.palm_l)
		_arm("l", c.hand_l, Vector3.ZERO, want * rest_frame.inverse(), c.elbow_l, turn, at)
		return
	var fore := bone("lowerarm_l")
	var bent := _two_bone(bone("upperarm_l"), fore, hand, c.hand_l, c.elbow_l, Vector3.BACK, turn, at)
	var axis := (rest[hand].origin - rest[fore].origin).normalized()
	turn[fore] = bent * Basis(axis, -deg_to_rad(float(c.roll_l)) * FOREARM_ROLL)
	turn[hand] = bent * Basis(axis, -deg_to_rad(float(c.roll_l)))


## The left fist closed on the weapon the right hand holds, up metres along it from the grip. It
## holds as the right does, thumb toward the blade and knuckles toward the edge, but may sit a
## little round the haft from there, wherever its wrist is easiest. Up a haft it lets the haft run
## through it: where the arm cannot reach, the hand is nearer the right.
func _left_on_weapon(up: float, lean: Vector3, turn: Array[Basis], at: Array[Vector3]) -> void:
	var weapon := weapon_held(turn, at)
	var hand := bone("hand_l")
	var shoulder := at[bone("upperarm_l")]
	var arm := rest[bone("lowerarm_l")].origin.distance_to(rest[bone("upperarm_l")].origin) + rest[hand].origin.distance_to(rest[bone("lowerarm_l")].origin)
	while up > OFF_HAND_NEAREST and shoulder.distance_to(weapon.origin + weapon.basis.y * up) > arm * 0.94:
		up -= 0.02   # up a haft, the hand slides back toward the other as far as its arm needs
	var held := weapon.origin + weapon.basis.y * up
	var best := Basis.IDENTITY
	var least := INF
	for step in range(-18, 19):
		var spun := Basis(weapon.basis.y, deg_to_rad(5.0 * step)) * weapon.basis
		var hand_turn := spun * _seat_l.inverse() * rest[hand].basis.inverse()
		var cost := _wrist_cost("l", held, _seat_at_l, hand_turn, lean, turn, at, true) + 0.2 * absf(step / 18.0)
		if cost < least:
			least = cost
			best = hand_turn
	_arm("l", held, _seat_at_l, best, lean, turn, at)


## Where the weapon really is once the right arm is solved (the wrist may have given): grip at its
## origin, blade +Y, true edge +X.
func weapon_held(turn: Array[Basis], at: Array[Vector3]) -> Transform3D:
	var hand := bone("hand_r")
	var basis := turn[hand] * rest[hand].basis
	return Transform3D(basis * SEAT, at[hand] + basis * SEAT_AT)


## How far, in metres, the left fist is from the weapon in a solved pose (from the line its blade
## and haft lie along): an arm cannot reach further than it is long.
func off_hand_miss(global: Array[Transform3D]) -> float:
	var right := global[bone("hand_r")]
	var from_grip := global[bone("hand_l")] * _seat_at_l - right * SEAT_AT
	var along := (right.basis * SEAT.y).normalized()
	return (from_grip - along * from_grip.dot(along)).length()


## Shoulder to hand. held: the point the hand holds in place (the grip), which sits at held_at in
## the hand bone. The elbow is placed by two-bone IK leaning the way asked, the forearm rolled to
## take most of the hand's roll, and the hand turned as asked, but never bent off the forearm
## further than a wrist bends: past that the hand gives, and what it holds turns with it.
func _arm(side: String, held: Vector3, held_at: Vector3, hand_turn: Basis, lean: Vector3, turn: Array[Basis], at: Array[Vector3]) -> void:
	var upper := bone("upperarm_" + side)
	var fore := bone("lowerarm_" + side)
	var hand := bone("hand_" + side)
	var axis := (rest[hand].origin - rest[fore].origin).normalized()
	var bent := Basis.IDENTITY
	var roll := Quaternion.IDENTITY
	for attempt in 6:
		var wrist := held - hand_turn * rest[hand].basis * held_at
		bent = _two_bone(upper, fore, hand, wrist, lean, Vector3.BACK, turn, at)
		var between := (bent.inverse() * hand_turn).get_rotation_quaternion()
		roll = _twist(between, axis)
		var bend := (between * roll.inverse()).normalized()
		var eased := _within_wrist(bend, roll, hand, side)
		if eased.is_equal_approx(bend):
			break
		hand_turn = bent * Basis(eased * roll)
	var rolled := _signed_angle(roll, axis)   # the forearm takes its share, and more where the wrist's own twist would run out
	turn[fore] = bent * Basis(axis, signf(rolled) * maxf(absf(rolled) * FOREARM_ROLL, absf(rolled) - deg_to_rad(WRIST_ROLL_MOST - 3.0)))
	turn[hand] = hand_turn


## A wrist's bend held to what a wrist does: so far toward the palm, the back of the hand, the thumb
## and the little finger (WRIST_MOST). bend, roll: the hand against the forearm, in rest space.
func _within_wrist(bend: Quaternion, roll: Quaternion, hand: int, side: String) -> Quaternion:
	var to_thumb := roll * rest[hand].basis.x      # the axis the hand turns about toward the thumb
	var to_palm := roll * rest[hand].basis.z * (1.0 if side == "r" else -1.0)
	var v := bend.get_axis().normalized() * rad_to_deg(bend.get_angle()) if bend.get_angle() > 1e-5 else Vector3.ZERO
	# held a degree inside each limit: bent two ways at once, a wrist measures a little further than it was set
	var dev := clampf(v.dot(to_thumb), -WRIST_MOST.little + 1.0, WRIST_MOST.thumb - 1.0)
	var flex := clampf(v.dot(to_palm), -WRIST_MOST.back + 1.0, WRIST_MOST.palm - 1.0)
	var held := to_thumb * dev + to_palm * flex
	if held.is_equal_approx(v) or held.length() < 1e-4:
		return bend if held.is_equal_approx(v) else Quaternion.IDENTITY
	return Quaternion(held.normalized(), deg_to_rad(held.length()))


func _leg(side: String, c: Dictionary, turn: Array[Basis], at: Array[Vector3], hips: Basis) -> void:
	var thigh := bone("thigh_" + side)
	var calf := bone("calf_" + side)
	var foot := bone("foot_" + side)
	var out := 1.0 if side == "l" else -1.0
	var stand: Vector3 = c["foot_" + side]
	var yaw := Basis(Vector3.UP, deg_to_rad(float(c["toe_" + side]) * out))
	var foot_turn := yaw * Basis(Vector3.RIGHT, deg_to_rad(float(c["heel_" + side])))
	var ankle := Vector3(stand.x, rest[foot].origin.y + stand.y, stand.z + rest[foot].origin.z)
	var knee_lean := (yaw * Vector3.BACK + hips * Vector3.BACK).normalized()
	_two_bone(thigh, calf, foot, ankle, knee_lean, Vector3.FORWARD, turn, at)
	turn[foot] = foot_turn


## Two-bone IK. Sets the root's and the middle's turn and the middle's and end's place, and returns
## the middle bone's turn. bends_to: the way the end swings off the straight limb as it bends, at rest.
func _two_bone(root: int, mid: int, end: int, target: Vector3, lean: Vector3, bends_to: Vector3, turn: Array[Basis], at: Array[Vector3]) -> Basis:
	var a := rest[mid].origin.distance_to(rest[root].origin)
	var b := rest[end].origin.distance_to(rest[mid].origin)
	var to_target := target - at[root]
	var d := clampf(to_target.length(), absf(a - b) + 0.01, a + b - 0.002)
	var dir := to_target.normalized()
	var side_way := lean - dir * lean.dot(dir)
	side_way = side_way.normalized() if side_way.length() > 0.001 else dir.cross(Vector3.RIGHT).normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var joint := at[root] + dir * a * cos_a + side_way * a * sqrt(1.0 - cos_a * cos_a)
	var end_at := at[root] + dir * d
	var rest_aim := (rest[mid].origin - rest[root].origin).normalized()
	var rest_normal := rest_aim.cross(bends_to).normalized()
	var normal := dir.cross(-side_way).normalized()
	turn[root] = _frame_n(joint - at[root], normal) * _frame_n(rest_aim, rest_normal).inverse()
	var rest_aim_2 := (rest[end].origin - rest[mid].origin).normalized()
	turn[mid] = _frame_n(end_at - joint, normal) * _frame_n(rest_aim_2, rest_aim_2.cross(bends_to).normalized()).inverse()
	at[mid] = joint
	at[end] = end_at
	return turn[mid]


## A frame whose x is along 'along' and whose y leans to 'toward'.
static func _frame(along: Vector3, toward: Vector3) -> Basis:
	var x := along.normalized()
	var y := (toward - x * toward.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## A frame whose x is along 'along' and whose z is the given normal, squared up to it.
static func _frame_n(along: Vector3, normal: Vector3) -> Basis:
	var x := along.normalized()
	var z := (normal - x * normal.dot(x)).normalized()
	return Basis(x, z.cross(x), z)


## The part of a turn that is a twist about an axis.
static func _twist(q: Quaternion, axis: Vector3) -> Quaternion:
	var along := Vector3(q.x, q.y, q.z).dot(axis)
	var t := Quaternion(axis.x * along, axis.y * along, axis.z * along, q.w)
	return Quaternion.IDENTITY if t.length_squared() < 1e-10 else t.normalized()


static func _signed_angle(twist: Quaternion, axis: Vector3) -> float:
	var angle := 2.0 * atan2(Vector3(twist.x, twist.y, twist.z).dot(axis), twist.w)
	return wrapf(angle, -PI, PI)
