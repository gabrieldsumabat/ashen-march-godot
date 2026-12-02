class_name RaiderCorpse
extends RefCounted
## A fallen body that lies the same on every machine (co-op). The host's body is the one that
## counts: the host sends where its bones are while it falls and once it lies still (RaidSync), and
## a guest's puppet lies the same way.

## The bones sent, each after the bone it hangs from: bone, child used for length, radius.
const RAG := [
	["pelvis", "spine_01", 0.15], ["spine_01", "spine_03", 0.16], ["spine_03", "neck_01", 0.17],
	["Head", "", 0.12],
	["upperarm_l", "lowerarm_l", 0.06], ["lowerarm_l", "hand_l", 0.05],
	["upperarm_r", "lowerarm_r", 0.06], ["lowerarm_r", "hand_r", 0.05],
	["thigh_l", "calf_l", 0.08], ["calf_l", "foot_l", 0.065],
	["thigh_r", "calf_r", 0.08], ["calf_r", "foot_r", 0.065],
]
const SKELETON_NUMBERS := 12   # the skeleton's place: a basis and an origin
const BONE_NUMBERS := 7        # each bone: a position and a turn
const EASE := 18.0             # how fast a body eases to where the host's lies

var man: Raider
var told := false              # the host's body has been heard of: this one lies as it does
var _skel_to := Transform3D()
var _bones_to := {}            # bone index -> where the host's body has that bone (skeleton space), in RAG order


func _init(raider: Raider) -> void:
	man = raider


## Where his fallen body lies, bone by bone: the skeleton's place in the world (12 numbers), then
## each RAG bone in the skeleton's space as a position and a turn (7 each).
func pose() -> Array:
	var skel := man.skel
	if skel == null:
		return []
	var t := skel.global_transform
	var out: Array = [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z,
		t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]
	for r in RAG:
		var bi := skel.find_bone(r[0])
		var bone := skel.get_bone_global_pose(bi) if bi >= 0 else Transform3D()
		var q := bone.basis.get_rotation_quaternion()
		out.append_array([bone.origin.x, bone.origin.y, bone.origin.z, q.x, q.y, q.z, q.w])
	return out


## The host's fallen body (pose): this one lies the same way, eased there as it falls, or at once
## (snap) for a body that lay there before you came.
func take(numbers: Array, snap := false) -> void:
	var skel := man.skel
	if skel == null or numbers.size() < SKELETON_NUMBERS + RAG.size() * BONE_NUMBERS:
		return
	if not man.dead:
		man.puppet_dies()   # the body can be heard of before the death itself
	told = true
	if man.ap:
		man.ap.active = false
	for c in skel.get_children():
		if c is SkeletonModifier3D:
			(c as SkeletonModifier3D).active = false   # a dead man's hands let go of his weapon
	var n := numbers
	_skel_to = Transform3D(Basis(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), Vector3(n[6], n[7], n[8])), Vector3(n[9], n[10], n[11]))
	for i in RAG.size():
		var bi := skel.find_bone(RAG[i][0])
		if bi < 0:
			continue
		var k := SKELETON_NUMBERS + i * BONE_NUMBERS
		var q := Quaternion(float(n[k + 3]), float(n[k + 4]), float(n[k + 5]), float(n[k + 6]))
		_bones_to[bi] = Transform3D(Basis(q.normalized() if q.length() > 0.001 else Quaternion.IDENTITY), Vector3(n[k], n[k + 1], n[k + 2]))
	if snap:
		_lie_toward(1.0)


## A body that lay there before you came (a guest dropping in): it lies as it fell, quietly.
func lie_as(numbers: Array) -> void:
	man.dead = true
	man.health = 0.0
	man.guard_up = false
	man.collision_layer = 0
	man.collision_mask = Fighter.LAYER_WORLD
	man.set_state(RaiderState.DEAD)
	told = true
	take(numbers, true)


## A frame of a body easing to where the host's lies.
func settle(dt: float) -> void:
	if not _bones_to.is_empty():
		_lie_toward(1.0 - exp(-EASE * dt))


## Moves the body this share of the way to where the host's lies (1: all the way). Bones go in RAG
## order, each after the bone it hangs from.
func _lie_toward(w: float) -> void:
	var skel := man.skel
	skel.global_transform = skel.global_transform.interpolate_with(_skel_to, w)
	for bi in _bones_to:
		skel.set_bone_global_pose(bi, skel.get_bone_global_pose(bi).interpolate_with(_bones_to[bi], w))
