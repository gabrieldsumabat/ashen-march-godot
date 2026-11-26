class_name CaptiveProp
extends Node3D
## A villager kept bound on their knees. Cut loose, they make for the nearest way out on their
## own; bring yourself out alive and they join the camp. A pale blue pip marks them; named
## captives a quest wants are gold.

const CLOTH := Color(0.42, 0.36, 0.28)
const SKIN := Color(0.62, 0.47, 0.38)
const ROPE := Color(0.66, 0.56, 0.36)

var key := ""
var captive_name := ""
var freed := false
var _pip: MeshInstance3D
var _route: Array[Vector3] = []
var _run_t := 0.0


func build(c: Dictionary, wanted: bool) -> void:
	key = c.key
	captive_name = c.name
	Mats.box(Vector3(0.34, 0.26, 0.5), CLOTH.darkened(0.2), Vector3(0, 0.13, 0.05), self)    # folded legs
	Mats.box(Vector3(0.36, 0.5, 0.22), CLOTH, Vector3(0, 0.5, 0), self, Vector3(12, 0, 0))     # body, bowed
	Mats.box(Vector3(0.22, 0.22, 0.22), SKIN, Vector3(0, 0.86, 0.08), self, Vector3(20, 0, 0)) # head, down
	Mats.box(Vector3(0.4, 0.07, 0.07), ROPE, Vector3(0, 0.42, -0.14), self)                    # bound hands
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


## route: waypoints round the buildings (MapPaths) on the ground, ending at the way out.
func free_and_run(route: Array[Vector3]) -> void:
	freed = true
	_pip.visible = false
	_route = route


func _process(dt: float) -> void:
	if not freed:
		_pip.rotation.y += dt * 1.5
		return
	_run_t += dt
	if _route.is_empty() or _run_t > 30.0:
		queue_free()
		return
	var to := _route[0]
	var flat := Vector3(to.x - global_position.x, 0, to.z - global_position.z)
	if flat.length() < 0.8:
		_route.pop_front()
		return
	rotation.y = atan2(-flat.x, -flat.z)
	global_position += flat.normalized() * 3.2 * dt
	global_position.y = to.y
	if _route.size() == 1 and flat.length() < 3.0:
		scale = scale.lerp(Vector3(0.01, 0.01, 0.01), dt * 2.0)
