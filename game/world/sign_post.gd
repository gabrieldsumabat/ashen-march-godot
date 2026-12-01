class_name SignPost
extends Node3D
## A signpost at a meeting of roads (RoadSigns): a timber post with a board for each way, the
## board pointing along its road and painted with where that road leads, to be read from either
## side. Nothing stops at it: it is too thin to be worth walking round.

const TALL := 2.5
const THICK := 0.13
const BOARD_HIGH := 0.2
const BOARD_THICK := 0.035
const TOP_ARM := 2.25        # metres up to the middle of the highest board
const ARM_STEP := 0.27       # and down to each board under it
const LETTER := 0.066        # metres a letter is wide, about, at the size painted
const PIXEL := 0.0032        # metres to a pixel of the lettering
const PAINT := Color(0.9, 0.86, 0.72)

static var _timber: StandardMaterial3D


## arms: [{"name", "toward": Vector2 on the ground}] (RoadSigns.arms_at).
static func make(arms: Array) -> SignPost:
	var sign := SignPost.new()
	var post := MeshInstance3D.new()
	var shaft := BoxMesh.new()
	shaft.size = Vector3(THICK, TALL, THICK)
	post.mesh = shaft
	post.position.y = TALL * 0.5
	post.rotation.y = PI / 4.0
	post.material_override = _wood()
	sign.add_child(post)
	for which in arms.size():
		sign._board(arms[which], TOP_ARM - which * ARM_STEP)
	return sign


func _board(arm: Dictionary, up: float) -> void:
	var text := str(arm.name)
	var long := text.length() * LETTER + 0.24
	var toward: Vector2 = arm.toward
	var turned := Node3D.new()
	turned.position.y = up
	turned.rotation.y = atan2(-toward.y, toward.x)   # its own +x along the way it points
	add_child(turned)
	var board := MeshInstance3D.new()
	var plank := BoxMesh.new()
	plank.size = Vector3(long, BOARD_HIGH, BOARD_THICK)
	board.mesh = plank
	board.position.x = long * 0.5 + THICK * 0.3
	board.material_override = _wood()
	turned.add_child(board)
	for face: float in [1.0, -1.0]:
		var words := Label3D.new()
		words.text = text
		words.font_size = 44
		words.pixel_size = PIXEL
		words.outline_size = 0
		words.modulate = PAINT
		words.shaded = true
		words.double_sided = false
		words.position = Vector3(board.position.x, 0.0, face * (BOARD_THICK * 0.5 + 0.004))
		words.rotation.y = 0.0 if face > 0.0 else PI
		turned.add_child(words)


static func _wood() -> StandardMaterial3D:
	if _timber == null:
		_timber = StandardMaterial3D.new()
		_timber.albedo_texture = load("res://assets/world/tex/planks.png")
		_timber.albedo_color = Color(0.95, 0.9, 0.8)
		_timber.roughness = 0.9
		_timber.uv1_scale = Vector3(0.6, 0.6, 0.6)
	return _timber
