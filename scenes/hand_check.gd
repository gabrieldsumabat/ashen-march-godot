extends Node3D
## Close-up check of the first-person grip. Rebuilds the player's arm rig exactly (camera-held
## arms, FPArms, the weapon in the ready pose) and looks at the hand from another angle.
##   --view=eye|front|side|top|below|fp   --weapon=sword|axe|spear|greatsword   --dist=0.35
##   --cut=mx_slash: play that baked swing (assets/anims/fp_swings.json) on the hand, looping at
##   true speed (--pace=1.0 slows it), so a frame strip shows the whole stroke

const ELBOW_R := Player.ELBOW_R

var _hand: Node3D
var _path: Array = []
var _dur := 0.0
var _t := 0.0


func _ready() -> void:
	var view := "front"
	var weapon_id := "sword"
	var dist := 0.35
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			view = a.substr(7)
		elif a.begins_with("--weapon="):
			weapon_id = a.substr(9)
		elif a.begins_with("--dist="):
			dist = float(a.substr(7))
		elif a.begins_with("--cut="):
			var mc: Dictionary = Player.fp_swings().get(a.substr(6), {})
			if not mc.is_empty():
				_path = mc.keys
				_dur = _path.size() * float(mc.dt)
		elif a.begins_with("--pace="):
			_dur *= float(a.substr(7))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	# the player's eye
	var eye := Node3D.new()
	eye.position = Vector3(0, 1.6, 0)
	add_child(eye)
	var wdef: Dictionary = Weapons.ALL[weapon_id]
	var hand := Node3D.new()
	eye.add_child(hand)
	_hand = hand
	var p: Dictionary = wdef.ready
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--key="):   # a swing key pose: --key=diag_l:0
			var kk := a.substr(6).split(":")
			p = (Player.CUTS[kk[0]] as Array)[int(kk[1])]
	var d: Vector3 = (p.dir as Vector3).normalized()
	var from_elbow: Vector3 = -ELBOW_R
	var x := (from_elbow - d * from_elbow.dot(d)).normalized()
	hand.transform = Transform3D(Basis(x, d, x.cross(d).normalized()).orthonormalized(), p.pos)
	var sword := Weapons.make_model(wdef.model)
	hand.add_child(sword)
	var built := CharacterModel.build("Male_Ranger")
	var root: Node3D = built[0]
	var skel: Skeleton3D = built[1]
	(built[2] as AnimationPlayer).play("mx/idle")
	eye.add_child(root)
	root.rotation.y = PI
	root.position = Player.ARMS_AT
	root.scale = Vector3.ONE * 1.15
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.visible = String(m.name).ends_with("_Arms")
		m.extra_cull_margin = 4.0
	var rig := FPArms.new()
	rig.right_target = hand
	rig.weapon = sword
	rig.view = eye
	rig.off_hand_at = {"spear": 0.45, "greatsword": -0.14}.get(weapon_id, 0.0)
	skel.add_child(rig)
	# the inspecting camera, around the grip
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.01
	add_child(cam)
	var target: Vector3 = eye.to_global(p.pos)
	var offs := {
		"eye": eye.global_position - target,
		"front": Vector3(0, 0, -1),
		"side": Vector3(1, 0, 0),
		"top": Vector3(0, 1, 0.01),
		"below": Vector3(0.2, -1, -0.3),
	}
	if view == "fp":
		# exactly what the player sees
		cam.fov = 80.0
		cam.near = 0.03
		cam.global_transform = eye.global_transform
	else:
		var o: Vector3 = offs.get(view, Vector3(0, 0, -1))
		cam.global_position = target + o.normalized() * dist
		cam.look_at(target, Vector3.UP if absf(o.normalized().y) < 0.95 else Vector3.FORWARD)
	cam.make_current()


func _process(dt: float) -> void:
	if _path.is_empty():
		return
	_t = fmod(_t + dt, _dur + 0.3)   # a short rest between loops
	var f := clampf(_t / _dur, 0.0, 1.0) * (_path.size() - 1)
	var i := mini(int(f), _path.size() - 2)
	var a: Array = _path[i]
	var b: Array = _path[i + 1]
	var w := f - i
	var pos := Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), w)
	var d := Vector3(a[3], a[4], a[5]).normalized().slerp(Vector3(b[3], b[4], b[5]).normalized(), w)
	var x := -ELBOW_R - d * (-ELBOW_R).dot(d)
	if x.length() < 0.05:
		x = Vector3.UP.cross(d)
	x = x.normalized()
	_hand.transform = Transform3D(Basis(x, d, x.cross(d).normalized()).orthonormalized(), pos)
