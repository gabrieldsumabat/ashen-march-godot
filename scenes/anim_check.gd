extends "res://scenes/lookdev.gd"
## Animation review: characters side by side, each frozen at a point in a clip.
##   -- --scene=res://scenes/anim_check.tscn --clips=mx/walk_f,mx/slash,A_TPose --at=0.3 [--front]

var clips: PackedStringArray = ["mx/idle", "mx/walk_f", "mx/slash"]
var at := 0.3
var front := false
var rots: PackedStringArray = []
var weapons: PackedStringArray = []
var zoom := 1.0
var rigs: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clips="):
			clips = a.substr(8).split(",")
		elif a.begins_with("--at="):
			at = float(a.substr(5))
		elif a == "--front":
			front = true
		elif a.begins_with("--weapons="):
			weapons = a.substr(10).split(",")
		elif a.begins_with("--zoom="):
			zoom = float(a.substr(7))
		elif a.begins_with("--rots="):
			rots = a.substr(7).split(";")
	time_of_day = "day"
	rng.seed = 7
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	detail.frequency = 0.08
	_environment()
	_terrain()
	var lib: AnimationLibrary = load("res://assets/anims/mixamo_lib.res")
	for i in clips.size():
		var built := CharacterModel.build("Male_Ranger")
		var root: Node3D = built[0]
		var skel: Skeleton3D = built[1]
		var ap: AnimationPlayer = built[2]
		add_child(root)
		var x := (i - (clips.size() - 1) * 0.5) * 1.6
		root.position = ground(CLEARING.x + x, CLEARING.z)
		root.rotation_degrees.y = 0.0 if front else 90.0
		var grip := BoneAttachment3D.new()
		grip.bone_name = "hand_r"
		skel.add_child(grip)
		var s := Sword.new(weapons[i] if weapons.size() > i else "sword")
		s.position = Vector3(0.0, 0.08, 0.02)
		s.rotation_degrees = Vector3(0, 0, -90)
		if rots.size() > i:
			var r := rots[i].split(" ")
			s.rotation_degrees = Vector3(float(r[0]), float(r[1]), float(r[2]))
			if r.size() > 3:   # then spin about the weapon's own shaft
				s.basis = s.basis * Basis(Vector3.UP, deg_to_rad(float(r[3])))
		grip.add_child(s)
		var rig := GripRig.new()
		rig.weapon = s
		rig.off_hand_at = {"halberd": 0.55, "greatsword": -0.14}.get(s.kind, 0.0)
		skel.add_child(rig)
		rigs.append([s, root])
		if ap.has_animation(clips[i]):
			ap.play(clips[i])
			var len := ap.get_animation(clips[i]).length
			ap.seek(at * len, true)
			ap.pause()
		else:
			print("no clip ", clips[i])
	var cam := Camera3D.new()
	cam.fov = 50.0 / zoom
	add_child(cam)
	cam.position = ground(CLEARING.x, CLEARING.z + 6.0) + Vector3(0, 1.3, 0)
	cam.look_at(ground(CLEARING.x, CLEARING.z) + Vector3(0, 1.0 if zoom <= 1.0 else 1.1, 0))
	cam.make_current()
	await get_tree().physics_frame
	await get_tree().physics_frame
	for pr in rigs:
		GripRig.face_edge(pr[0], (pr[1] as Node3D).global_transform.basis.z)
