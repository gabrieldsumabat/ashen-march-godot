extends Node
## Drives one skeleton from another whose bones share its names (our rig -> a rig made for
## Unreal's mannequin): each bone takes the source bone's turn away from its rest, measured in the
## world, on top of a rest straightened to the source's silhouette (so an A-pose rig follows a
## T-pose rig without its arms hanging low). Bones the source lacks (twist bones) keep their rest.

const CHAIN := {
	"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01",
	"neck_01": "head",
	"clavicle_l": "upperarm_l", "upperarm_l": "lowerarm_l", "lowerarm_l": "hand_l", "hand_l": "middle_01_l",
	"clavicle_r": "upperarm_r", "upperarm_r": "lowerarm_r", "lowerarm_r": "hand_r", "hand_r": "middle_01_r",
	"thigh_l": "calf_l", "calf_l": "foot_l", "foot_l": "ball_l",
	"thigh_r": "calf_r", "calf_r": "foot_r", "foot_r": "ball_r",
}

var source: Skeleton3D
var target: Skeleton3D
var _map := {}
var _off := {}
var _order: Array[int] = []
var _name := {}         # target bone -> its name as ours spells it
var _pelvis_src := -1
var _pelvis_dst := -1
var _pelvis_src_rest := Vector3.ZERO
var _pelvis_dst_rest := Vector3.ZERO
var _height := 1.0


func _init() -> void:
	process_priority = 1000


func setup(from: Skeleton3D, to: Skeleton3D) -> void:
	source = from
	target = to
	var by_name := {}
	for i in source.get_bone_count():
		by_name[source.get_bone_name(i).to_lower()] = i
	for i in target.get_bone_count():
		var n := target.get_bone_name(i).to_lower()
		for k in [n, _unnumbered(n)]:
			if by_name.has(k) and not _map.has(i):
				_map[i] = by_name[k]
				_name[i] = k
		if not _name.has(i):
			_name[i] = _unnumbered(n)
	for r in target.get_parentless_bones():
		_walk(r)
	var ts := source.global_transform
	var td := target.global_transform
	var fixed := {}
	for b in _order:
		var p := target.get_bone_parent(b)
		var w: Transform3D = (fixed[p] if p >= 0 else td) * target.get_bone_rest(b)
		var c := _chain_child(b)
		if _map.has(b) and c >= 0 and _map.has(c):
			var t := w.basis * target.get_bone_rest(c).origin
			var s := (ts * source.get_bone_global_rest(_map[c])).origin - (ts * source.get_bone_global_rest(_map[b])).origin
			if t.length() > 0.000001 and s.length() > 0.000001:
				w = Transform3D(Basis(Quaternion(t.normalized(), s.normalized())) * w.basis, w.origin)
		fixed[b] = w
	for b in _map:
		_off[b] = _rot(ts * source.get_bone_global_rest(_map[b])).inverse() * _rot(fixed[b])
	_pelvis_src = source.find_bone("pelvis")
	_pelvis_dst = find(target, "pelvis")
	if _pelvis_src >= 0 and _pelvis_dst >= 0:
		_pelvis_src_rest = (ts * source.get_bone_global_rest(_pelvis_src)).origin
		_pelvis_dst_rest = (fixed[_pelvis_dst] as Transform3D).origin
		_height = (_pelvis_dst_rest.y - _sole(target)) / maxf(0.01, _pelvis_src_rest.y - _sole(source))


## A source bone's turn in the world: a held weapon keeps the angle it has in our rig's hand.
func world_turn_of_source(bone: String) -> Basis:
	var i := source.find_bone(bone)
	return (source.global_transform * source.get_bone_global_pose(i)).basis.orthonormalized()


func _process(_delta: float) -> void:
	if source == null or target == null:
		return
	var ts := source.global_transform
	var td := target.global_transform
	var turns := {}
	var root_turn := _rot(td)
	for b in _order:
		var p := target.get_bone_parent(b)
		var parent_turn: Quaternion = turns[p] if p >= 0 else root_turn
		var q: Quaternion
		if _map.has(b):
			q = _rot(ts * source.get_bone_global_pose(_map[b])) * (_off[b] as Quaternion)
			target.set_bone_pose_rotation(b, (parent_turn.inverse() * q).normalized())
		else:
			var rest := target.get_bone_rest(b).basis.get_rotation_quaternion()
			target.set_bone_pose_rotation(b, rest)
			q = parent_turn * rest
		turns[b] = q
	if _pelvis_dst >= 0:
		var moved := (ts * source.get_bone_global_pose(_pelvis_src)).origin - _pelvis_src_rest
		var at := _pelvis_dst_rest + moved * _height
		var p := target.get_bone_parent(_pelvis_dst)
		var parent_w := td * (target.get_bone_global_pose(p) if p >= 0 else Transform3D.IDENTITY)
		target.set_bone_pose_position(_pelvis_dst, parent_w.affine_inverse() * at)


func _walk(b: int) -> void:
	_order.append(b)
	for c in target.get_bone_children(b):
		_walk(c)


## The child that gives a bone its direction: the next bone down its limb (a finger's next joint).
func _chain_child(b: int) -> int:
	var n: String = _name[b]
	var want: String = CHAIN.get(n, "")
	if want == "" and n.contains("_01_"):
		want = n.replace("_01_", "_02_")
	elif want == "" and n.contains("_02_"):
		want = n.replace("_02_", "_03_")
	for c in target.get_bone_children(b):
		if _name[c] == want:
			return c
	return -1


## A bone found by our name for it, whether the rig spells it the same or with a number added
## (Sketchfab's converter turns "spine_01" into "spine_01_014").
static func find(skel: Skeleton3D, bone: String) -> int:
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i).to_lower()
		if n == bone:
			return i
	for i in skel.get_bone_count():
		if _unnumbered(skel.get_bone_name(i).to_lower()) == bone:
			return i
	return -1


## The lowest of a rig's foot joints at rest, in the world: where its soles are.
static func _sole(skel: Skeleton3D) -> float:
	var lowest := INF
	for b in ["ball_l", "ball_r", "foot_l", "foot_r"]:
		var i := find(skel, b)
		if i >= 0:
			lowest = minf(lowest, (skel.global_transform * skel.get_bone_global_rest(i)).origin.y)
	return lowest if lowest < INF else skel.global_transform.origin.y


static func _unnumbered(n: String) -> String:
	var re := RegEx.create_from_string("_\\d+$")
	return re.sub(n, "")


static func _rot(t: Transform3D) -> Quaternion:
	return t.basis.orthonormalized().get_rotation_quaternion()
