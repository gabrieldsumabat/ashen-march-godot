class_name Torch
extends Node3D
## A torch as it is held: the grip at the origin, the shaft up +Y, a head of pitch-soaked rag at
## its top. Whoever holds it hangs its flame on it (Torch.flame, at head()): the flame is part of the
## torch, wrapped round its head, and the one in your own hand is drawn through the view's lens with it.

const LONG := 0.62          # metres, end to end
const BELOW := 0.12         # of that, under the fist
const SHAFT := 0.016        # the shaft's radius
const HEAD_LONG := 0.13
const HEAD := 0.034         # the rag's radius
const FLAME := 0.3          # the flame's size (Flame)
const FLAME_HELD := 0.2     # and of the one in your own hand, a hand's breadth from your eyes
const HELD_SCALE := 1.35    # how much bigger the torch in your own hand is drawn ("make my torch bigger")
const LIGHT_HELD := 2.8     # your own torch's light: it is nearer what you look at than another man's is
const LIGHT := 3.0          # its light's energy, before the dark brightens it (Flame.in_the_dark)
const REACH := 17.0         # metres its light carries
const SHADOWS_WITHIN := 30.0   # metres from the eye within which a torch casts shadows

static var _wood: StandardMaterial3D
static var _rag: StandardMaterial3D


func _init() -> void:
	var shaft := MeshInstance3D.new()
	var turned := CylinderMesh.new()
	turned.top_radius = SHAFT
	turned.bottom_radius = SHAFT * 0.85
	turned.height = LONG - HEAD_LONG
	turned.radial_segments = 8
	shaft.mesh = turned
	shaft.position.y = turned.height * 0.5 - BELOW
	shaft.set_surface_override_material(0, _material(false))
	add_child(shaft)
	var rag := MeshInstance3D.new()
	var bound := CylinderMesh.new()
	bound.top_radius = HEAD * 0.8
	bound.bottom_radius = HEAD
	bound.height = HEAD_LONG
	bound.radial_segments = 8
	rag.mesh = bound
	rag.position.y = LONG - BELOW - HEAD_LONG * 0.5
	rag.set_surface_override_material(0, _material(true))
	add_child(rag)


## Where its flame rises from, in its own frame: the foot of its head, so that the whole of the
## rag is alight and not only its top ("The entire torch head should be aflame").
static func head() -> Vector3:
	return Vector3(0.0, LONG - BELOW - HEAD_LONG, 0.0)


## A flame for a torch (held: the one in your own hand), with a torch's light: far brighter for its size than a hearth's, and
## casting shadows for whoever is near enough to see them.
static func flame(held := false) -> Flame:
	var burning := Flame.new()
	burning.build(FLAME_HELD if held else FLAME, held, HEAD * 1.25)
	burning.burn(LIGHT_HELD if held else LIGHT, REACH, SHADOWS_WITHIN)
	return burning


static func _material(rag: bool) -> StandardMaterial3D:
	if _wood == null:
		_wood = StandardMaterial3D.new()
		_wood.albedo_color = Color(0.3, 0.22, 0.15)
		_wood.roughness = 0.9
		_rag = StandardMaterial3D.new()
		_rag.albedo_color = Color(0.07, 0.06, 0.05)
		_rag.roughness = 1.0
		_rag.emission_enabled = true
		_rag.emission = Color(1.0, 0.35, 0.08)
		_rag.emission_energy_multiplier = 0.06
	return _rag if rag else _wood
