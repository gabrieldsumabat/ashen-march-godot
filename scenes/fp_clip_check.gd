extends Node3D
## How a motion-captured clip looks from the eye: the first-person arms play the clip, the sword
## rides the right hand, and the camera follows the head (position only, looking straight ahead).
##   --clip=mx/slash  --at=0.0 (start time, seconds)  --speed=1.0  --hold (freeze at --at)

var _ap: AnimationPlayer
var _skel: Skeleton3D
var _head := -1
var _cam: Camera3D
var _model: Node3D


func _ready() -> void:
	var clip := "mx/slash"
	var at := 0.0
	var speed := 1.0
	var hold := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clip="):
			clip = a.substr(7)
		elif a.begins_with("--at="):
			at = float(a.substr(5))
		elif a.begins_with("--speed="):
			speed = float(a.substr(8))
		elif a == "--hold":
			hold = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	floor_mesh.mesh = pm
	add_child(floor_mesh)
	var built := CharacterModel.build("Male_Ranger")
	_model = built[0]
	_skel = built[1]
	_ap = built[2]
	add_child(_model)
	_model.rotation.y = PI   # faces -Z, the way the camera looks
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.visible = String(m.name).ends_with("_Arms")
		m.extra_cull_margin = 4.0
	var att := BoneAttachment3D.new()
	att.bone_name = "hand_r"
	_skel.add_child(att)
	var sword := Sword.new("sword")
	att.add_child(sword)
	var spins: Dictionary = GripRig.spins()
	sword.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, float(spins.get("mx/idle", 0.0)))
	var rig := GripRig.new()
	rig.weapon = sword
	_skel.add_child(rig)
	_head = _skel.find_bone("head")
	_cam = Camera3D.new()
	_cam.fov = 80.0
	_cam.near = 0.03
	add_child(_cam)
	_cam.make_current()
	_ap.play(clip)
	_ap.seek(at, true)
	_ap.speed_scale = 0.0 if hold else speed


func _process(_dt: float) -> void:
	if _head < 0:
		return
	var hg: Transform3D = _skel.global_transform * _skel.get_bone_global_pose(_head)
	var hr: Transform3D = _skel.get_bone_global_rest(_head)
	# the face's forward at rest is the body's front (toes); carry it through the head's rotation
	var front_rest := _skel.get_bone_global_rest(_skel.find_bone("ball_r")).origin - _skel.get_bone_global_rest(_skel.find_bone("foot_r")).origin
	front_rest.y = 0.0
	var fwd: Vector3 = hg.basis.orthonormalized() * (hr.basis.orthonormalized().inverse() * front_rest.normalized())
	fwd.y = 0.0
	fwd = fwd.normalized()
	_cam.global_position = hg.origin + Vector3(0, 0.08, 0) + fwd * 0.1
	_cam.look_at(_cam.global_position + fwd + Vector3(0, -0.15, 0), Vector3.UP)