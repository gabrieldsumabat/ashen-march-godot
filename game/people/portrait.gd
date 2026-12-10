class_name Portrait
extends SubViewport
## A trader's face, alive: their own forged body from the chest up, dressed as they dress, in a
## candle-lit cellar, drawn into this viewport so any number of TextureRects can show it
## (PortraitStudio keeps one per trader). FaceLife works the face: it blinks, takes a mood
## (Faces.MOODS), and while talking the mouth works in syllables and the head nods on the
## stressed ones.
##   var p := Portrait.new("maud"); p.talking = true; p.mood = "sly"

const SIZE := Vector2i(320, 320)
const LOOK_UP := -0.06        # radians the head is lifted to look at whoever it is talking to
const CANDLE := 1.5
const WALL := "res://assets/world/tex/stone.png"

class Nod:
	extends SkeletonModifier3D
	## Turns the head on top of the idle: the nods of speech and a slow tilt.
	var head := -1
	var pitch := 0.0
	var roll := 0.0

	func _process_modification_with_delta(_delta: float) -> void:
		var skel := get_skeleton()
		if skel == null or head < 0:
			return
		var q := skel.get_bone_pose_rotation(head)
		skel.set_bone_pose_rotation(head, q * Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.BACK, roll))

var trader_id := ""
var life: FaceLife
var talking: bool:
	get:
		return life.talking
	set(on):
		life.talking = on
var mood: String:
	get:
		return life.mood
	set(to):
		life.mood = to

var _figure: Node3D
var _skel: Skeleton3D
var _anim: AnimationPlayer
var _idle := ""
var _nod: Nod
var _cam: Camera3D
var _candle: OmniLight3D
var _wall: MeshInstance3D
var _time := 0.0
var _faces: Array = []        # [mesh, {shape: its index on that mesh}] for every mesh with a face


## Builds the trader's figure and room. An id without a look gets anyone's.
func _init(id := "") -> void:
	trader_id = id
	own_world_3d = true
	size = SIZE
	msaa_3d = Viewport.MSAA_4X
	var entry := Faces.look_of(id)
	life = FaceLife.new(hash(id), str(entry.rest))
	_idle = "fm/" + str(entry.idle)
	_build_figure(entry)
	_build_room()
	_frame(_head_at(false))
	_pose_face()


## Starts the idle somewhere in its loop (so the five don't breathe together) and frames the head
## as the idle holds it.
func _ready() -> void:
	if not _anim.has_animation(_idle):
		return
	_anim.play(_idle)
	_anim.seek(fmod(float(hash(trader_id) % 1000) / 1000.0 * 7.0, _anim.current_animation_length), true)
	_frame(_head_at(true))


func _process(delta: float) -> void:
	step(delta)


## Moves the face on by 'delta' seconds, and the candle's flicker.
func step(delta: float) -> void:
	_time += delta
	life.step(delta)
	_nod.pitch = LOOK_UP + life.pitch
	_nod.roll = life.roll
	_candle.light_energy = CANDLE * (1.0 + 0.05 * sin(_time * 11.0 + sin(_time * 3.7) * 2.0) + 0.025 * sin(_time * 23.0))
	_pose_face()


## How far the mouth is open now, 0 shut to 1 wide.
func mouth_open() -> float:
	return life.mouth_open()


## How far a shape of the face (Faces.SHAPES) is drawn now on the trader's own head, 0 to 1.
func drawn(shape: String) -> float:
	for face: Array in _faces:
		if (face[1] as Dictionary).has(shape):
			return (face[0] as MeshInstance3D).get_blend_shape_value(face[1][shape])
	return 0.0


## Their own body on the shared rig, dressed and turned as they stand, with the Nod that turns the
## head.
func _build_figure(entry: Dictionary) -> void:
	var built := CharacterModel.build()
	_figure = built.root
	_skel = built.skeleton
	_anim = built.player
	add_child(_figure)
	_figure.rotation.y = deg_to_rad(float(entry.turn))
	var dresser := Dresser.new(_skel, str(entry.body))
	dresser.hair = str(entry.hair)
	dresser.beard = str(entry.beard)
	dresser.wear(WornLook.seen_in(entry.wear))
	for mesh in dresser.meshes():
		var shapes := {}
		for shape: String in Faces.SHAPES:
			var index := mesh.find_blend_shape_by_name(shape)
			if index >= 0:
				shapes[shape] = index
		if not shapes.is_empty():
			_faces.append([mesh, shapes])
	_nod = Nod.new()
	_nod.head = _skel.find_bone("Head")
	_skel.add_child(_nod)


## The camera, a candle low at the left, a cold grate's light from behind at the right, and the
## cellar's stone wall behind; _frame places them round the head.
func _build_room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.03, 0.025)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.31, 0.28)
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_cam.environment = env
	add_child(_cam)
	_candle = OmniLight3D.new()
	_candle.light_color = Color(1.0, 0.76, 0.5)
	_candle.light_energy = CANDLE
	_candle.omni_range = 4.0
	_candle.omni_attenuation = 1.4
	_candle.shadow_enabled = true
	add_child(_candle)
	var grate := DirectionalLight3D.new()
	grate.light_color = Color(0.6, 0.7, 0.9)
	grate.light_energy = 0.5
	grate.transform = Transform3D(Basis.looking_at(Vector3(-0.5, -0.35, 0.8)), Vector3.ZERO)
	add_child(grate)
	_wall = MeshInstance3D.new()
	var face := QuadMesh.new()
	face.size = Vector2(5.0, 5.0)
	_wall.mesh = face
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = load(WALL)
	stone.albedo_color = Color(0.5, 0.45, 0.4)
	stone.uv1_scale = Vector3(4, 4, 1)
	stone.roughness = 1.0
	stone.disable_receive_shadows = true
	_wall.material_override = stone
	add_child(_wall)


## Places the camera on the head and shoulders, with the head in the upper middle of the picture.
func _frame(head: Vector3) -> void:
	var eye := Vector3(head.x * 0.5, head.y + 0.02, 1.02)
	_cam.transform = Transform3D(Basis.looking_at(Vector3(head.x, head.y - 0.07, head.z) - eye, Vector3.UP), eye)
	_candle.position = Vector3(-0.5, head.y - 0.1, 0.95)
	_wall.position = Vector3(0, head.y, -1.0)


## The middle of the head in this viewport's world: as the idle holds it, or at rest.
func _head_at(posed: bool) -> Vector3:
	var i := _skel.find_bone("Head")
	if i < 0:
		return Vector3(0, 1.7, 0)
	if posed:
		_skel.force_update_all_bone_transforms()
	var bone := _skel.get_bone_global_pose(i) if posed else _skel.get_bone_global_rest(i)
	return _figure.transform * (bone.origin + Vector3(0, 0.11, 0))


## Sets every shape of the face from its life.
func _pose_face() -> void:
	var now := life.shapes()
	for face: Array in _faces:
		var shapes: Dictionary = face[1]
		for shape: String in shapes:
			(face[0] as MeshInstance3D).set_blend_shape_value(shapes[shape], float(now[shape]))
