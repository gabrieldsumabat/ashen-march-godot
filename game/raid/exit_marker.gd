class_name ExitMarker
extends Node3D
## A way out: a post with a lantern, a ring on the ground you stand in to leave, and the exit's
## name floating above, all in the colour of its state: green open, amber open at a price, red
## closed. You can read your way out of a raid from a distance by colour alone.

const RADIUS := 3.5

var exit_id := ""
var exit_name := ""
var state := "closed"
var _lantern: MeshInstance3D
var _light: OmniLight3D
var _ring: MeshInstance3D
var _label: Label3D


func build(def: Dictionary) -> void:
	exit_id = def.id
	exit_name = def.name
	Mats.box(Vector3(0.22, 3.2, 0.22), Color(0.22, 0.16, 0.11), Vector3(0, 1.6, 0), self)
	Mats.box(Vector3(0.9, 0.12, 0.12), Color(0.22, 0.16, 0.11), Vector3(0.35, 3.05, 0), self)
	_lantern = Mats.box(Vector3(0.28, 0.36, 0.28), Palette.BAD, Vector3(0.7, 2.8, 0), self)
	_light = OmniLight3D.new()
	_light.omni_range = 9.0
	_light.light_energy = 1.6
	_light.position = Vector3(0.7, 2.6, 0)
	add_child(_light)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = RADIUS - 0.18
	torus.outer_radius = RADIUS
	torus.rings = 32
	torus.ring_segments = 4
	_ring.mesh = torus
	_ring.scale = Vector3(1, 0.15, 1)
	_ring.position.y = 0.08
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_label = Label3D.new()
	_label.text = exit_name
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0, 3.8, 0)
	_label.font_size = 64
	_label.pixel_size = 0.006
	_label.outline_size = 10
	_label.no_depth_test = false
	add_child(_label)
	set_state("closed")


func set_state(s: String) -> void:
	state = s
	var col: Color = Palette.EXIT_STATE[s]
	_lantern.material_override = Mats.glow(col)
	_light.light_color = col
	_light.light_energy = 1.6 if s != "closed" else 0.6
	_ring.material_override = Mats.glow(col, 0.55)
	_label.modulate = col
	_label.outline_modulate = Color(0, 0, 0, 0.8)
