class_name CaptiveProp
extends Node3D
## A villager kept bound on their knees. Cut loose, they get up and run (an animated block body,
## like the men who took them) for the nearest way out on their own; bring yourself out alive and they join the camp. A pale blue pip marks them; named
## captives a quest wants are gold.

const CLOTH := Color(0.42, 0.36, 0.28)
const SKIN := Color(0.62, 0.47, 0.38)
const ROPE := Color(0.66, 0.56, 0.36)
const RUN_SPEED := 3.4
const RUN_CLIP_SPEED := 3.6     # the pace mx/run_f was recorded at
const TURN_RATE := 8.0
const LOOK := {"skin": Color(0.62, 0.47, 0.38), "shirt": Color(0.42, 0.36, 0.28), "sleeve": Color(0.38, 0.32, 0.25),
	"pants": Color(0.3, 0.25, 0.19), "boots": Color(0.2, 0.15, 0.11), "hair": Color(0.32, 0.22, 0.14), "belt": Color(0.24, 0.18, 0.11)}

var key := ""
var captive_name := ""
var freed := false
var _pip: MeshInstance3D
var _route: Array[Vector3] = []
var _run_t := 0.0
var _run_limit := 30.0
var _kneeling: Array[Node] = []
var _runner: Node3D


func build(c: Dictionary, wanted: bool) -> void:
	key = c.key
	captive_name = c.name
	_kneeling = [
		Mats.box(Vector3(0.34, 0.26, 0.5), CLOTH.darkened(0.2), Vector3(0, 0.13, 0.05), self),    # folded legs
		Mats.box(Vector3(0.36, 0.5, 0.22), CLOTH, Vector3(0, 0.5, 0), self, Vector3(12, 0, 0)),     # body, bowed
		Mats.box(Vector3(0.22, 0.22, 0.22), SKIN, Vector3(0, 0.86, 0.08), self, Vector3(20, 0, 0)), # head, down
		Mats.box(Vector3(0.4, 0.07, 0.07), ROPE, Vector3(0, 0.42, -0.14), self),                    # bound hands
	]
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
	_run_limit = length / RUN_SPEED + 15.0
	for k in _kneeling:
		k.queue_free()
	var built := CharacterModel.build()
	_runner = built[0]
	_runner.rotation.y = PI   # the models face +Z; we face -Z
	add_child(_runner)
	Blocky.body(built[1], LOOK)
	var ap: AnimationPlayer = built[2]
	if ap.has_animation("mx/run_f"):
		ap.get_animation("mx/run_f").loop_mode = Animation.LOOP_LINEAR
		ap.play("mx/run_f")
		ap.speed_scale = RUN_SPEED / RUN_CLIP_SPEED


func _process(dt: float) -> void:
	if not freed:
		_pip.rotation.y += dt * 1.5
		return
	_run_t += dt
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
