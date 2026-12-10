class_name ExitMarker
extends Node3D
## A way out: a forged post with an iron lantern hung from its arm, and the exit's name floating
## above, both green while it is open. In a raid it always is; the tutorial's opens only at the rout
## (shut, it is red). No ring on the ground (the user, 2026-12-05): the name in its colour is enough
## to read your way out from a distance.

const RADIUS := 3.5
const LANTERN := Vector3(0.7, 2.8, 0)   # where the forged lantern hangs from its post (forge/goods.py lantern_post)
const OPEN_LIGHT := 1.6
const SHUT_LIGHT := 0.6
const POST_AT := Vector3(RADIUS, 0, 0)  # the post stands at the edge of where you leave from, its arm reaching in: the middle is where people come in and stand

var exit_id := ""
var exit_name := ""
var _lantern: MeshInstance3D
var _light: OmniLight3D
var _label: Label3D


func build(def: Dictionary) -> void:
	exit_id = def.id
	exit_name = def.name
	var post := Node3D.new()
	post.position = POST_AT
	post.rotation.y = PI
	add_child(post)
	post.add_child(ForgedPiece.make(PropPieces.piece("exit", 0)))
	_lantern = Mats.box(Vector3(0.17, 0.3, 0.17), Palette.GOOD, LANTERN, post)   # the light in the lantern's cage
	_light = OmniLight3D.new()
	_light.omni_range = 9.0
	_light.position = LANTERN + Vector3(0, -0.3, 0)
	post.add_child(_light)
	_label = Label3D.new()
	_label.text = exit_name
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0, 3.8, 0)
	_label.font_size = 64
	_label.pixel_size = 0.006
	_label.outline_size = 10
	_label.no_depth_test = false
	_label.outline_modulate = Color(0, 0, 0, 0.8)
	add_child(_label)
	set_open(true)


## Open, it shows green and burns bright; shut, red and low.
func set_open(open: bool) -> void:
	var col := Palette.GOOD if open else Palette.BAD
	_lantern.material_override = Mats.glow(col)
	_light.light_color = col
	_light.light_energy = OPEN_LIGHT if open else SHUT_LIGHT
	_label.modulate = col
