class_name TorchArm
extends SkeletonModifier3D
## A man carrying a torch: after his move has posed him, his left arm is brought up to hold the
## torch before and beside his shoulder (a two-bone arm, the elbow hanging), and the torch stands
## in his fist, upright and leant a little ahead of him, whatever his hand is doing. The torch
## and its flame are this node's own children.

const HELD := Vector3(0.12, -0.16, 0.34)   # the fist from the shoulder: metres to his left, up, and ahead of him
const LEAN := 0.3                          # radians the torch leans ahead of upright
const IN_FIST := 0.07                      # metres from the hand bone to the middle of the fist

var torch: Torch
var flame: Flame
var dead := false

var _upper := -1
var _lower := -1
var _hand := -1
var _front := Vector3.BACK
var _left := Vector3.RIGHT


func _ready() -> void:
	var s := get_skeleton()
	_upper = s.find_bone("upperarm_l")
	_lower = s.find_bone("lowerarm_l")
	_hand = s.find_bone("hand_l")
	_front = CharacterModel.front(s)
	_left = Vector3.UP.cross(_front).normalized()
	torch = Torch.new()
	add_child(torch)
	flame = Torch.flame()
	torch.add_child(flame)
	flame.position = Torch.head()
	_show(TorchBearers.lit(FightGround.night))


## The torch goes out and is let fall from sight: its bearer is dead.
func put_out() -> void:
	dead = true
	_show(false)


## By day and at dusk he carries no torch: it is lit when night has fallen far enough to need it
## (TorchBearers.lit), and his arm comes up to hold it.
func _process(_dt: float) -> void:
	if not dead and TorchBearers.lit(FightGround.night) != torch.visible:
		_show(not torch.visible)


func _show(lit: bool) -> void:
	active = lit
	torch.visible = lit
	flame.dim = 1.0 if lit else 0.0


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null or _upper < 0 or _lower < 0 or _hand < 0:
		return
	var shoulder := s.get_bone_global_pose(_upper).origin
	var elbow := s.get_bone_global_pose(_lower).origin
	var wrist := s.get_bone_global_pose(_hand).origin
	var upper := shoulder.distance_to(elbow)
	var fore := elbow.distance_to(wrist)
	var to := _left * HELD.x + Vector3.UP * HELD.y + _front * HELD.z
	var span := clampf(to.length(), 0.05, upper + fore - 0.001)
	var way := to.normalized()
	var hangs := (Vector3.DOWN + _left * 0.5)
	hangs = (hangs - way * hangs.dot(way)).normalized()
	var fold := clampf((upper * upper + span * span - fore * fore) / (2.0 * upper * span), -1.0, 1.0)
	var bent := shoulder + way * upper * fold + hangs * upper * sqrt(1.0 - fold * fold)
	_aim(s, _upper, elbow - shoulder, bent - shoulder)
	var elbow_now := s.get_bone_global_pose(_lower).origin
	_aim(s, _lower, s.get_bone_global_pose(_hand).origin - elbow_now, (shoulder + way * span) - elbow_now)
	var fist := s.get_bone_global_pose(_hand)
	var up := (Vector3.UP * cos(LEAN) + _front * sin(LEAN)).normalized()
	var across := _left
	torch.transform = Transform3D(Basis(across, up, across.cross(up)), fist.origin + fist.basis.y.normalized() * IN_FIST)


## Turns a bone (in the skeleton's space) so that 'from' points along 'to'.
func _aim(s: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	if from.length() < 0.0001 or to.length() < 0.0001:
		return
	var q := Quaternion(from.normalized(), to.normalized())
	var g := s.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	var parent := s.get_bone_parent(bone)
	var pg := s.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	s.set_bone_pose_rotation(bone, (pg.inverse() * (q * g)).normalized())
