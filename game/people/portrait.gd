class_name Portrait
extends SubViewport
## A trader's face, alive: their block figure from the chest up in a candle-lit cellar, drawn into
## this viewport so any number of TextureRects can show it (PortraitStudio keeps one per trader).
## The face is built here, not by Blocky, so it can move: two eyes that blink and wander, two brows,
## and a mouth of a middle block, two corners and a row of teeth, all shaped by the mood (Faces.MOODS).
## While talking, the mouth works in syllables and words and the head nods on the stressed ones.
##   var p := Portrait.new("maud"); p.talking = true; p.mood = "sly"

const SIZE := Vector2i(320, 320)
const IDLE := "Idle_Lantern"
const EYE_Y := 0.13
const BROW_Y := 0.168
const MOUTH_Y := 0.055
const FACE_Z := 0.122
const LIP := 0.014            # a closed mouth's height
const GAPE := 0.03            # how much taller the mouth gets wide open
const CORNER := 0.016
const CORNER_CURL := 1400.0   # degrees a mouth corner turns per metre it is lifted
const BLINK := 0.14
const LOOK_UP := -0.12        # radians: the idles look a little down; this lifts the eyes to the viewer
const CANDLE := 1.5

class Nod:
	extends SkeletonModifier3D
	## Turns the head on top of the idle clip: the nods of speech and a slow tilt.
	var head := -1
	var pitch := 0.0
	var roll := 0.0

	func _process_modification_with_delta(_delta: float) -> void:
		var skel := get_skeleton()
		if skel == null or head < 0:
			return
		var q := skel.get_bone_pose_rotation(head)
		skel.set_bone_pose_rotation(head, q * Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.BACK, roll))

static var _mats := {}

var trader_id := ""
var talking := false
var mood := "plain"

# the figure and its room
var _figure: Node3D
var _skel: Skeleton3D
var _anim: AnimationPlayer
var _idle := IDLE
var _look_up := LOOK_UP
var _nod: Nod
var _cam: Camera3D
var _candle: OmniLight3D
var _wall: MeshInstance3D
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _phase := 0.0

# the face's parts, and each part's transform as built
var _eyes: Array[MeshInstance3D] = []
var _brows: Array[MeshInstance3D] = []
var _corners: Array[MeshInstance3D] = []
var _lips: MeshInstance3D
var _teeth: MeshInstance3D
var _base := {}

# the face as it moves: the mood's shape eased in, speech, blinks, gaze, the nod's spring
var _shape := {}
var _open := 0.0
var _open_to := 0.0
var _syllable_left := 0.0
var _syllables_left := 0
var _blink_in := 0.0
var _blink_t := -1.0
var _gaze := Vector2.ZERO
var _gaze_to := Vector2.ZERO
var _gaze_in := 0.0
var _pitch := 0.0
var _pitch_v := 0.0


## Builds the trader's figure, face and room. An id without a look gets a plain peasant.
func _init(id := "") -> void:
	trader_id = id
	own_world_3d = true
	size = SIZE
	msaa_3d = Viewport.MSAA_4X
	_rng.seed = hash(id)
	_phase = _rng.randf() * TAU
	var entry := Faces.of(id)
	mood = String(entry.get("rest", "plain"))
	_idle = String(entry.get("idle", IDLE))
	_look_up = float(entry.get("look_up", LOOK_UP))
	_shape = Faces.mood(mood).duplicate()
	var look: Dictionary = (entry.get("look", Blocky.LOOKS.levy) as Dictionary).duplicate()
	look["no_eyes"] = true
	_build_figure(entry, look)
	_build_face(entry.get("face", {}), look)
	_build_room()
	_frame(_head_at(false))
	_blink_in = _rng.randf_range(0.8, 3.5)
	_pose_face()


## Starts the idle somewhere in its loop (so the five don't breathe together) and frames the head
## as the clip holds it.
func _ready() -> void:
	if not _anim.has_animation(_idle):
		return
	_anim.play(_idle)
	_anim.seek(_rng.randf() * _anim.current_animation_length, true)
	_frame(_head_at(true))


func _process(delta: float) -> void:
	step(delta)


## Moves the face on by 'delta' seconds: the mood eases in, the mouth speaks (or rests), the eyes
## blink and wander, the head nods, the candle flickers.
func step(delta: float) -> void:
	_time += delta
	_ease_mood(delta)
	_speak(delta)
	_blink(delta)
	_wander(delta)
	_sway(delta)
	_candle.light_energy = CANDLE * (1.0 + 0.05 * sin(_time * 11.0 + sin(_time * 3.7) * 2.0) + 0.025 * sin(_time * 23.0))
	_pose_face()


## How far the mouth is open now, 0 shut to 1 wide.
func mouth_open() -> float:
	return maxf(_open, float(_shape.open))


## The block body on the shared rig, turned and scaled as the trader stands, with their pieces hung
## on it and the Nod that turns the head.
func _build_figure(entry: Dictionary, look: Dictionary) -> void:
	var built := CharacterModel.build(String(entry.get("outfit", "Male_Peasant")))
	_figure = built[0]
	_skel = built[1]
	_anim = built[2]
	add_child(_figure)
	_figure.scale = entry.get("scale", Vector3.ONE)
	_figure.rotation.y = deg_to_rad(float(entry.get("turn", 12.0)))
	Blocky.hide_skins(_figure)
	Blocky.body(_skel, look)
	var pieces: Array = entry.get("pieces", [])
	for p: Array in pieces:
		var made := Blocky.box_on(_skel, p[0], p[1], _mat(look, p[2]), p[3])
		if p.size() > 4:
			var turn: Vector3 = p[4]
			for mi in made:
				mi.transform.basis = mi.transform.basis * Basis.from_euler(turn * PI / 180.0)
	_nod = Nod.new()
	_nod.head = _skel.find_bone("Head")
	_skel.add_child(_nod)


## The moving face on the Head bone, sized by the trader's "face" entry; brows in their own colour.
func _build_face(face: Dictionary, look: Dictionary) -> void:
	var eye: Vector2 = face.get("eye", Vector2(0.04, 0.035))
	var gap: float = face.get("eye_gap", 0.055)
	var brow: Vector2 = face.get("brow", Vector2(0.055, 0.014))
	var width: float = face.get("mouth", 0.05)
	var mouth_z := FACE_Z + 0.004
	var hair: Color = look.get("hair", Color(0.3, 0.2, 0.12))
	var brow_col: Color = look.get("brow", hair.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		_eyes.append(_part("Eye", side, Vector3(eye.x, eye.y, 0.02), _flat("eye", Color(0.035, 0.03, 0.028), 0.3),
			Vector3(gap * side, EYE_Y, FACE_Z)))
		_brows.append(_part("Brow", side, Vector3(brow.x, brow.y, 0.02), _flat("brow", brow_col, 1.0),
			Vector3(gap * side, BROW_Y, FACE_Z + 0.003)))
		_corners.append(_part("Mouth", side, Vector3(CORNER, LIP, 0.02), _flat("mouth", Color(0.15, 0.05, 0.045), 0.8),
			Vector3((width * 0.5 + 0.004) * side, MOUTH_Y, mouth_z)))
	_lips = _part("Mouth", 0.0, Vector3(width, LIP, 0.02), _flat("mouth", Color(0.15, 0.05, 0.045), 0.8), Vector3(0, MOUTH_Y, mouth_z))
	_teeth = _part("Teeth", 0.0, Vector3(width * 0.8, 0.008, 0.01), _flat("teeth", Color(0.86, 0.82, 0.72), 0.6),
		Vector3(0, MOUTH_Y + LIP * 0.5 - 0.004, mouth_z + 0.006))


## A block of the face on the Head bone, remembered where it was built so moods can move it.
func _part(part_name: String, side: float, box: Vector3, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi: MeshInstance3D = Blocky.box_on(_skel, "Head", box, mat, at)[0]
	mi.name = part_name + ("_L" if side < 0.0 else "_R" if side > 0.0 else "")
	_base[mi] = mi.transform
	return mi


## The camera, a candle low at the left, a cold grate's light from behind at the right, and the
## cellar's stone wall behind; _frame places them round the head.
func _build_room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.03, 0.025)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.31, 0.28)
	env.ambient_light_energy = 0.6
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
	var box := BoxMesh.new()
	box.size = Vector3(5.0, 5.0, 0.1)
	_wall.mesh = box
	var stone := Sword.crunchy(Color(0.2, 0.17, 0.15), 16, 0.5, 1.0)
	stone.disable_receive_shadows = true
	_wall.material_override = stone
	add_child(_wall)


## Places the camera on the head and shoulders, with the head in the upper middle of the picture.
func _frame(head: Vector3) -> void:
	var eye := Vector3(0, head.y + 0.03, 1.38)
	_cam.transform = Transform3D(Basis.looking_at(Vector3(0, head.y - 0.08, head.z) - eye, Vector3.UP), eye)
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


## Every number of the face's shape eases toward the current mood's.
func _ease_mood(delta: float) -> void:
	var target := Faces.mood(mood)
	var k := 1.0 - exp(-delta * 9.0)
	for key: String in target:
		_shape[key] = lerpf(float(_shape.get(key, 0.0)), float(target[key]), k)


## Speech in syllables (the mouth opening by a different amount for each, now and then closing on a
## consonant) grouped into words of two to six, with a breath between words.
func _speak(delta: float) -> void:
	if not talking:
		_open_to = 0.0
		_syllables_left = 0
		_syllable_left = 0.0
	else:
		_syllable_left -= delta
		if _syllable_left <= 0.0:
			if _syllables_left <= 0:
				_syllables_left = _rng.randi_range(2, 6)
				_open_to = 0.0
				_syllable_left = _rng.randf_range(0.1, 0.3) if _rng.randf() < 0.8 else _rng.randf_range(0.45, 0.7)
			else:
				_syllables_left -= 1
				_open_to = _rng.randf_range(0.3, 1.0) if _rng.randf() > 0.18 else 0.08
				_syllable_left = _rng.randf_range(0.07, 0.15)
				if _open_to > 0.85:
					_pitch_v += 0.28
	_open = lerpf(_open, _open_to, 1.0 - exp(-delta * 22.0))


## A blink every 2.5 to 6 s, now and then two together.
func _blink(delta: float) -> void:
	if _blink_t >= 0.0:
		_blink_t += delta
		if _blink_t > BLINK:
			_blink_t = -1.0
		return
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink_t = 0.0
		_blink_in = 0.24 if _rng.randf() < 0.15 else _rng.randf_range(2.5, 6.0)


## The eyes flick to somewhere a little off and rest there a while; talking, they come back to
## whoever they are talking to more often.
func _wander(delta: float) -> void:
	_gaze_in -= delta
	if _gaze_in <= 0.0:
		_gaze_in = _rng.randf_range(0.8, 3.0)
		_gaze_to = Vector2(_rng.randf_range(-0.008, 0.008), _rng.randf_range(-0.004, 0.004))
		if talking and _rng.randf() < 0.6:
			_gaze_to = Vector2.ZERO
	_gaze = _gaze.lerp(_gaze_to, 1.0 - exp(-delta * 20.0))


## The nods spring back to rest; under them a slow tilt of the head.
func _sway(delta: float) -> void:
	_pitch_v += (-_pitch * 40.0 - _pitch_v * 9.0) * delta
	_pitch += _pitch_v * delta
	_nod.pitch = _look_up + _pitch + sin(_time * 0.45 + _phase) * 0.015
	_nod.roll = sin(_time * 0.31 + _phase * 2.0) * 0.025


## Sets every part from the face's state. The mouth opens downward from the top lip; its corners sit
## halfway down an open mouth (rounding it), unless a smile holds them up at the top lip.
func _pose_face() -> void:
	var lid := float(_shape.squint)
	if _blink_t >= 0.0:
		lid *= 1.0 - 0.9 * sin(PI * _blink_t / BLINK)
	var gape := mouth_open() * GAPE
	var lip := LIP * float(_shape.thin)
	var middle := (LIP - lip) * 0.5 - gape * 0.5
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_place(_eyes[i], Vector3(_gaze.x, _gaze.y, 0), 0.0, Vector3(1, lid, 1))
		var lift := float(_shape.brow_y) + side * float(_shape.brow_skew) + _open * 0.003
		_place(_brows[i], Vector3(0, lift, 0), side * float(_shape.brow_tilt), Vector3.ONE)
		var curl := float(_shape.smile) + (float(_shape.smirk) if side > 0.0 else 0.0)
		var held_up := clampf(curl / 0.008, 0.0, 1.0)
		_place(_corners[i], Vector3(0, curl + middle * (1.0 - held_up), 0), side * curl * CORNER_CURL,
			Vector3(1, (lip + gape * 0.55) / LIP, 1))
	_place(_lips, Vector3(0, middle, 0), 0.0, Vector3(1, (lip + gape) / LIP, 1))
	_teeth.visible = gape > 0.006
	_place(_teeth, Vector3.ZERO, 0.0, Vector3(1, clampf(gape / 0.02, 0.05, 1.0), 1))


## A face part moved from where it was built, in body terms: shifted, turned about the forward axis
## (roll, degrees) and scaled.
func _place(mi: MeshInstance3D, shift: Vector3, roll: float, stretch: Vector3) -> void:
	var b: Transform3D = _base[mi]
	mi.transform = Transform3D(b.basis * Basis(Vector3.BACK, deg_to_rad(roll)) * Basis.from_scale(stretch), b.origin + b.basis * shift)


## A piece's material from the look: the block style's crunchy colour, or self-lit for a "_glow" key.
static func _mat(look: Dictionary, key: String) -> Material:
	var col: Color = look.get(key, Color(0.5, 0.5, 0.5))
	var glow := key.ends_with("_glow")
	var id := ("glow " if glow else "crunchy ") + col.to_html()
	if not _mats.has(id):
		if glow:
			var m := StandardMaterial3D.new()
			m.albedo_color = col
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_mats[id] = m
		else:
			_mats[id] = Sword.crunchy(col, 16, 0.8, 1.0)
	return _mats[id]


## A plain material for a face part (eyes glint a little; brows and mouth are matte).
static func _flat(kind: String, col: Color, rough: float) -> Material:
	var id := kind + " " + col.to_html()
	if not _mats.has(id):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		_mats[id] = m
	return _mats[id]
