class_name CaptiveProp
extends Node3D
## A trader kept bound (only traders are held): themselves as their portrait shows them (Faces),
## on their knees with rope round their wrists, rocking a little; now and then they call out if you are near ("Over
## here!"). Cut loose, the rope parts, they thank you, get to their feet and run for the nearest way
## out on their own; bring yourself out alive and they come home to the cellar. A pale blue pip
## marks them; one a quest wants is gold.

const RUN_SPEED := 3.4
const RUN := "fm/ease_run"      # running unarmed (MoveBook)
const TURN_RATE := 8.0
const KNEEL := "fm/ease_kneel"  # sat back on their heels, wrists crossed before them
const RISE := "fm/ease_rise"    # and up from there
const RISE_PACE := 1.6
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
var _dresser: Dresser
var _wear := {}
var _rock: Tween


func build(c: Dictionary, wanted: bool) -> void:
	key = c.key
	captive_name = c.name
	var built := CharacterModel.build()
	_body = built[0]
	_body.rotation.y = PI   # the models face +Z; we face -Z
	add_child(_body)
	var look := Faces.look_of(key)
	_dresser = Dresser.new(built[1], str(look.body))
	_dresser.hair = str(look.hair)
	_dresser.beard = str(look.beard)
	_wear = (look.wear as Dictionary).duplicate()
	_wear["bonds"] = "rope_bonds"
	_dresser.wear(WornLook.seen_in(_wear))
	_ap = built[2]
	if _ap.has_animation(KNEEL):
		_ap.play(KNEEL)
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
	_run_limit = length / RUN_SPEED + _stand_time() + 15.0
	_rock.kill()
	_body.rotation.x = 0.0
	_wear.erase("bonds")
	_dresser.wear(WornLook.seen_in(_wear))
	var mouth := global_position + Vector3.UP * 1.1
	Sounds.at(get_parent(), "rope_cut", mouth, -2.0, 20.0)
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Sounds.at(get_parent(), "v_warrior_thanks", global_position + Vector3.UP * 1.5, -2.0, 30.0, VOICE_PITCH))
	if _ap.has_animation(RISE):
		_ap.play(RISE, 0.1, RISE_PACE)
	_stand_left = _stand_time()


## Seconds from their knees to on their feet and running.
func _stand_time() -> float:
	return MoveBook.length(RISE.trim_prefix("fm/")) / RISE_PACE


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
	if _ap.has_animation(RUN):
		_ap.play(RUN, 0.2)
		_ap.speed_scale = RUN_SPEED / MoveBook.pace(RUN.trim_prefix("fm/"))


## Bound and kneeling, they call out to you now and then when you are near.
func _call_out(dt: float) -> void:
	_call_t -= dt
	if _call_t > 0.0:
		return
	_call_t = randf_range(CALL_EVERY.x, CALL_EVERY.y)
	var you := Sounds.listener
	if you and is_instance_valid(you) and you.global_position.distance_to(global_position) < CALL_NEAR:
		Sounds.at(get_parent(), "v_warrior_call", global_position + Vector3.UP * 1.0, -6.0, 30.0, VOICE_PITCH)
