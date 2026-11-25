extends SceneTree
## Bake Mixamo clips onto the Quaternius skeleton, once, offline.
##   Godot_console.exe --headless --path <project> --script res://tools/bake_mixamo.gd
##
## Retargeting by global rotation deltas from matching T-poses: for each mapped bone,
##   delta = source_global_now * source_global_tpose^-1
##   target_global_now = delta * target_global_tpose
## then converted back to local rotations down the hierarchy. Hips height is scaled by leg
## length; forward drift in walk loops is removed (the game moves the body itself).
## Output: res://assets/anims/mixamo_lib.res, an AnimationLibrary with tracks on
## "Armature/Skeleton3D:<bone>", the same paths as the Quaternius animation library.

const MX := "res://assets/mixamo/"
const OUT := "res://assets/anims/mixamo_lib.res"
const FPS := 30.0

const MAP := {
	"Hips": "pelvis", "Spine": "spine_01", "Spine1": "spine_02", "Spine2": "spine_03",
	"Neck": "neck_01", "Head": "Head",
	"LeftShoulder": "clavicle_l", "LeftArm": "upperarm_l", "LeftForeArm": "lowerarm_l", "LeftHand": "hand_l",
	"RightShoulder": "clavicle_r", "RightArm": "upperarm_r", "RightForeArm": "lowerarm_r", "RightHand": "hand_r",
	"LeftUpLeg": "thigh_l", "LeftLeg": "calf_l", "LeftFoot": "foot_l", "LeftToeBase": "ball_l",
	"RightUpLeg": "thigh_r", "RightLeg": "calf_r", "RightFoot": "foot_r", "RightToeBase": "ball_r",
}

# name in game -> [file, loop, strip drift]
const CLIPS := {
	"idle": ["sword_shield/sword and shield idle", true, true],
	"walk_f": ["sword_shield/sword and shield walk", true, true],
	"walk_b": ["axe/standing walk back", true, true],
	"strafe_l": ["axe/standing walk left", true, true],
	"strafe_r": ["axe/standing walk right", true, true],
	"run_f": ["sword_shield/sword and shield run", true, true],
	"hit_a": ["sword_shield/sword and shield impact", false, true],
	"hit_b": ["sword_shield/sword and shield impact (2)", false, true],
	"hit_c": ["sword_shield/sword and shield impact (3)", false, true],
	"hit_gut": ["axe/standing react large gut", false, false],
	"block_idle": ["sword_shield/sword and shield block idle", true, true],
	"block_hit": ["sword_shield/sword and shield block", false, true],
	"slash": ["sword_shield/sword and shield slash", false, false],
	"slash_2": ["sword_shield/sword and shield slash (2)", false, false],
	"attack": ["sword_shield/sword and shield attack", false, false],
	"axe_down": ["axe/standing melee attack downward", false, false],
	"axe_horiz": ["axe/standing melee attack horizontal", false, false],
	"axe_backhand": ["axe/standing melee attack backhand", false, false],
	"axe_360": ["axe/standing melee attack 360 high", false, false],
	"kick": ["axe/standing melee attack kick ver. 1", false, false],
	"axe_idle": ["axe/standing idle", true, true],
	"axe_block_idle": ["axe/standing block idle", true, true],
}

var tgt_skel: Skeleton3D
var tgt_ref_global := {}   # bone index -> Basis (T-pose, skeleton space)
var tgt_ref_local := {}    # bone index -> Basis
var tgt_hips_h := 1.0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	# ---- target reference: a Quaternius character posed in the library's T-pose
	var built := CharacterModel.build("Male_Ranger")
	var troot: Node3D = built[0]
	tgt_skel = built[1]
	var tap: AnimationPlayer = built[2]
	root.add_child(troot)
	tap.play("A_TPose")
	tap.seek(0.0, true)
	await process_frame
	tap.seek(0.0, true)
	tap.pause()
	for i in tgt_skel.get_bone_count():
		tgt_ref_global[i] = tgt_skel.get_bone_global_pose(i).basis.orthonormalized()
		tgt_ref_local[i] = tgt_skel.get_bone_pose(i).basis.orthonormalized()
	tgt_hips_h = tgt_skel.get_bone_global_pose(tgt_skel.find_bone("pelvis")).origin.y
	print("target hips height ", tgt_hips_h)

	var lib := AnimationLibrary.new()
	for name in CLIPS:
		var spec: Array = CLIPS[name]
		var anim := await _bake(MX + spec[0] + ".fbx", spec[1], spec[2])
		if anim:
			lib.add_animation(name, anim)
			print("baked ", name, " ", anim.length, "s")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var err := ResourceSaver.save(lib, OUT)
	print("saved ", OUT, " err=", err)
	quit()


func _bake(path: String, loop: bool, strip_drift: bool) -> Animation:
	var ps: PackedScene = load(path)
	if ps == null:
		print("missing ", path)
		return null
	var src: Node3D = ps.instantiate()
	root.add_child(src)
	var sskel: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]
	var sap: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
	var aname := "mixamo_com"
	if not sap.has_animation(aname):
		aname = sap.get_animation_list()[0]
	var length: float = sap.get_animation(aname).length
	# source T-pose = the skeleton's rest
	var src_ref := {}
	var pairs := []   # [src_idx, tgt_idx]
	for mx in MAP:
		var si := sskel.find_bone("mixamorig_" + mx)
		var ti := tgt_skel.find_bone(MAP[mx])
		if si >= 0 and ti >= 0:
			src_ref[si] = sskel.get_bone_global_rest(si).basis.orthonormalized()
			pairs.append([si, ti])
	var src_hips := sskel.find_bone("mixamorig_Hips")
	var src_hips_h := sskel.get_bone_global_rest(src_hips).origin.y
	var scale := tgt_hips_h / maxf(src_hips_h, 0.01)

	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	for pr in pairs:
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, "Armature/Skeleton3D:" + tgt_skel.get_bone_name(pr[1]))
		tracks[pr[1]] = tr
	var pelvis := tgt_skel.find_bone("pelvis")
	var pos_track := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pos_track, "Armature/Skeleton3D:pelvis")

	var frames := int(ceil(length * FPS)) + 1
	var hips_positions: Array[Vector3] = []
	sap.play(aname)
	for f in frames:
		var t := minf(f / FPS, length)
		sap.seek(t, true)
		# target globals this frame, built down the hierarchy
		var delta_for := {}
		for pr in pairs:
			var sg := sskel.get_bone_global_pose(pr[0]).basis.orthonormalized()
			delta_for[pr[1]] = sg * (src_ref[pr[0]] as Basis).inverse()
		var tg := {}
		for i in tgt_skel.get_bone_count():
			var parent := tgt_skel.get_bone_parent(i)
			var pg: Basis = tg[parent] if parent >= 0 else Basis()
			if delta_for.has(i):
				tg[i] = ((delta_for[i] as Basis) * (tgt_ref_global[i] as Basis)).orthonormalized()
				var local: Basis = (pg.inverse() * (tg[i] as Basis)).orthonormalized()
				anim.rotation_track_insert_key(tracks[i], t, local.get_rotation_quaternion())
			else:
				tg[i] = (pg * (tgt_ref_local[i] as Basis)).orthonormalized()
		hips_positions.append(sskel.get_bone_global_pose(src_hips).origin * scale)
	# hips: keep height and sway, remove travel
	var first: Vector3 = hips_positions[0]
	var last: Vector3 = hips_positions[hips_positions.size() - 1]
	var parent_rest := tgt_skel.get_bone_global_rest(tgt_skel.get_bone_parent(pelvis)) if tgt_skel.get_bone_parent(pelvis) >= 0 else Transform3D()
	for f in hips_positions.size():
		var p: Vector3 = hips_positions[f]
		if strip_drift:
			var k := float(f) / maxf(hips_positions.size() - 1, 1)
			var drift := (last - first) * k
			p.x -= drift.x + first.x
			p.z -= drift.z + first.z
		anim.position_track_insert_key(pos_track, minf(f / FPS, length), parent_rest.affine_inverse() * p)
	src.queue_free()
	await process_frame
	return anim
