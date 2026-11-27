class_name CaptiveProp
extends Node3D
## A trader kept bound (only traders are held): a block body like the men who took them, hunched
## low with rope on the wrists, rocking a little; now and then they call out if you are near ("Over
## here!"). Cut loose, the rope parts, they thank you, get to their feet and run for the nearest way
## out on their own; bring yourself out alive and they come home to the cellar. A pale blue pip
## marks them; one a quest wants is gold.

const ROPE := Color(0.66, 0.56, 0.36)
const RUN_SPEED := 3.4
const RUN_CLIP_SPEED := 3.6     # the pace mx/run_f was recorded at
const TURN_RATE := 8.0
const LOOK := {"skin": Color(0.62, 0.47, 0.38), "shirt": Color(0.66, 0.6, 0.48), "sleeve": Color(0.6, 0.54, 0.43),
	"pants": Color(0.3, 0.25, 0.19), "boots": Color(0.2, 0.15, 0.11), "hair": Color(0.32, 0.22, 0.14), "belt": Color(0.24, 0.18, 0.11)}
## Getting up off the ground (LayToIdle) passes through a low, hunched crouch with the hands
## together in front: held there, it is a captive on their knees; played on, they stand.
const RISE := "LayToIdle"
const HUNCHED_AT := 0.84
const STAND_TIME := 0.55       # seconds from the crouch to on their feet and running
const VOICE_PITCH := 1.06
const CALL_NEAR := 15.0        # metres: they call out to you when you are this near
const CALL_EVERY := Vector2(8.0, 16.0)

var key := ""
var captive_name := ""
var freed := false
var _pip: MeshInstance3D
var _route: Array[Vector3] = []
var _run_t := 0.0
var _run_limit := 30.0
var _stand_left := 0.0
var _call_t := 0.0
var _body: Node3D
var _ap: AnimationPlayer
var _cuffs: Array[Node] = []
var _rock: Tween


func build(c: Dictionary, wanted: bool) -> void:
	key = c.key
	captive_name = c.name
	var built := CharacterModel.build()
	_body = built[0]
	_body.rotation.y = PI   # the models face +Z; we face -Z
	add_child(_body)
	var skel: Skeleton3D = built[1]
	Blocky.hide_skins(_body)
	Blocky.body(skel, LOOK)
	_ap = built[2]
	if _ap.has_animation(RISE):
		_ap.play(RISE)
		_ap.seek(HUNCHED_AT, true)
		_ap.speed_scale = 0.0
	for hand in ["hand_l", "hand_r"]:
		var cuff := BoneAttachment3D.new()
		cuff.bone_name = hand
		skel.add_child(cuff)
		Mats.box(Vector3(0.11, 0.06, 0.11), ROPE, Vector3(0, -0.02, 0), cuff)
		_cuffs.append(cuff)
	_rock = create_tween().set_loops()
	_rock.tween_property(_body, "rotation:x", 0.05, 1.6).set_trans(Tween.TRANS_SINE)
	_rock.tween_property(_body, "rotation:x", -0.02, 1.6).set_trans(Tween.TRANS_SINE)
	_call_t = randf_range(CALL_EVERY.x, CALL_EVERY.y) * 0.5
	_pip = Mats.pip(self, 1.35, Palette.GOLD if wanted else Palette.COLD)
	var label := Label3D.new()
	label.text = captive_name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 1.65, 0)
	label.font_size = 40
	label.pixel_size = 0.005
	label.outline_size = 8
	label.modulate = Palette.GOLD if wanted else Palette.COLD
	add_child(label)


## route: waypoints round walls and trees on the ground, ending at the way out.
func free_and_run(route: Array[Vector3]) -> void:
	freed = true
	_pip.visible = false
	_route = route
	var length := 0.0
	var at := global_position
	for p in route:
		length += at.distance_to(p)
		at = p
	_run_limit = length / RUN_SPEED + STAND_TIME + 15.0
	_rock.kill()
	_body.rotation.x = 0.0
	for cuff in _cuffs:
		cuff.queue_free()
	_cuffs.clear()
	var mouth := global_position + Vector3.UP * 1.1
	Sounds.at(get_parent(), "rope_cut", mouth, -2.0, 20.0)
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Sounds.at(get_parent(), "v_warrior_thanks", global_position + Vector3.UP * 1.5, -2.0, 30.0, VOICE_PITCH))
	_ap.speed_scale = 1.6
	_stand_left = STAND_TIME


func _process(dt: float) -> void:
	if not freed:
		_pip.rotation.y += dt * 1.5
		_call_out(dt)
		return
	_run_t += dt
	if _stand_left > 0.0:
		_stand_left -= dt
		if _stand_left <= 0.0:
			_run()
		return
	if _route.is_empty() or _run_t > _run_limit:
		queue_free()
		return
	var to := _route[0]
	var flat := Vector3(to.x - global_position.x, 0, to.z - global_position.z)
	if flat.length() < 0.8:
		_route.pop_front()
		return
	rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.z), minf(1.0, TURN_RATE * dt))
	global_position += flat.normalized() * minf(RUN_SPEED * dt, flat.length())
	global_position.y = to.y


func _run() -> void:
	if _ap.has_animation("mx/run_f"):
		_ap.get_animation("mx/run_f").loop_mode = Animation.LOOP_LINEAR
		_ap.play("mx/run_f", 0.2)
		_ap.speed_scale = RUN_SPEED / RUN_CLIP_SPEED


## Bound and kneeling, they call out to you now and then when you are near.
func _call_out(dt: float) -> void:
	_call_t -= dt
	if _call_t > 0.0:
		return
	_call_t = randf_range(CALL_EVERY.x, CALL_EVERY.y)
	var you := Sounds.listener
	if you and is_instance_valid(you) and you.global_position.distance_to(global_position) < CALL_NEAR:
		Sounds.at(get_parent(), "v_warrior_call", global_position + Vector3.UP * 1.0, -6.0, 30.0, VOICE_PITCH)
