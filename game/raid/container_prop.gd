class_name ContainerProp
extends Node3D
## A searchable thing in the world: a block model of its kind, with a pip and a small light in the
## colour of what's left in it (Palette.CONTAINER): amber unsearched, dim amber searched, blue
## locked, gold if a quest wants something inside, red for a body. Empty ones go dark.

const WOOD := Color(0.36, 0.25, 0.16)
const IRON := Color(0.3, 0.3, 0.32)
const CLOTH := Color(0.62, 0.55, 0.4)
const STONE := Color(0.5, 0.48, 0.45)
const BONE := Color(0.82, 0.78, 0.68)

var container_id := ""
var _pip: MeshInstance3D
var _light: OmniLight3D
var _spin := randf() * TAU


func build(c: RaidContainer) -> void:
	container_id = c.id
	match c.kind:
		"chest", "coffer", "armoury":
			Mats.box(Vector3(0.9, 0.5, 0.55), WOOD, Vector3(0, 0.25, 0), self)
			Mats.box(Vector3(0.94, 0.06, 0.58), IRON, Vector3(0, 0.42, 0), self)
		"crate", "toolbox", "medchest":
			Mats.box(Vector3(0.75, 0.7, 0.75), WOOD.lightened(0.1), Vector3(0, 0.35, 0), self)
		"sack":
			Mats.box(Vector3(0.55, 0.62, 0.45), CLOTH, Vector3(0, 0.31, 0), self, Vector3(0, 0, 6))
		"barrel":
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.32
			cyl.bottom_radius = 0.32
			cyl.height = 0.85
			cyl.radial_segments = 8
			mi.mesh = cyl
			mi.material_override = Mats.flat(WOOD)
			mi.position.y = 0.42
			add_child(mi)
		"rack":
			Mats.box(Vector3(1.2, 0.08, 0.3), WOOD, Vector3(0, 1.1, 0), self)
			Mats.box(Vector3(0.08, 1.2, 0.08), WOOD, Vector3(-0.55, 0.6, 0), self)
			Mats.box(Vector3(0.08, 1.2, 0.08), WOOD, Vector3(0.55, 0.6, 0), self)
		"desk":
			Mats.box(Vector3(1.0, 0.08, 0.6), WOOD, Vector3(0, 0.75, 0), self)
			Mats.box(Vector3(0.9, 0.7, 0.08), WOOD.darkened(0.2), Vector3(0, 0.37, -0.22), self)
		"altar":
			Mats.box(Vector3(1.4, 0.95, 0.7), STONE, Vector3(0, 0.47, 0), self)
		"remains", "body":
			Mats.box(Vector3(0.5, 0.12, 0.3), BONE if c.kind == "remains" else Color(0.3, 0.22, 0.18), Vector3(0, 0.06, 0), self, Vector3(0, 30, 0))
		"woodpile":
			for i in 3:
				Mats.box(Vector3(1.2, 0.22, 0.22), WOOD, Vector3(0, 0.12 + i * 0.2, (i - 1) * 0.12), self, Vector3(0, 0, 0))
		"herbpatch":
			for i in 5:
				Mats.box(Vector3(0.12, 0.35, 0.12), Color(0.35, 0.5, 0.22), Vector3(randf_range(-0.4, 0.4), 0.17, randf_range(-0.4, 0.4)), self)
		"cartwreck":
			Mats.box(Vector3(1.8, 0.12, 1.0), WOOD.darkened(0.25), Vector3(0, 0.45, 0), self, Vector3(0, 0, 12))
			Mats.box(Vector3(0.12, 0.9, 0.9), WOOD.darkened(0.3), Vector3(0.7, 0.45, 0.6), self, Vector3(0, 0, 80))
		"cache":
			Mats.box(Vector3(0.9, 0.18, 0.7), Color(0.3, 0.22, 0.15), Vector3(0, 0.09, 0), self)
		_:
			Mats.box(Vector3(0.6, 0.6, 0.6), WOOD, Vector3(0, 0.3, 0), self)
	_light = OmniLight3D.new()
	_light.omni_range = 2.6
	_light.light_energy = 0.7
	_light.shadow_enabled = false
	_light.position = Vector3(0, 1.2, 0)
	add_child(_light)
	_pip = Mats.pip(self, 1.45, Palette.CONTAINER.unsearched)


## state: a key of Palette.CONTAINER ("unsearched", "searched", "empty", "locked", "quest", "body").
static func state_of(c: RaidContainer, wanted: Dictionary) -> String:
	if c.is_locked():
		return "locked"
	if c.grid.is_empty():
		return "empty"
	for it in c.grid.items():
		if wanted.has(it.id):
			return "quest"
	if c.kind == "body":
		return "body"
	return "searched" if c.searched else "unsearched"


func refresh(c: RaidContainer, wanted: Dictionary) -> void:
	var state := state_of(c, wanted)
	var col: Color = Palette.CONTAINER[state]
	_pip.visible = state != "empty"
	_light.visible = state != "empty" and state != "searched"
	_pip.material_override = Mats.glow(col)
	_light.light_color = col


func _process(dt: float) -> void:
	if _pip and _pip.visible:
		_spin += dt * 1.6
		_pip.rotation.y = _spin
		_pip.position.y = 1.45 + sin(_spin * 1.3) * 0.06
