class_name ContainerProp
extends Node3D
## A searchable thing in the world: a pip and a small light over it (the world draws the thing
## itself; a body is the fallen man) in the colour of what's left in it (Palette.CONTAINER): amber
## unsearched, dim amber searched, blue locked, gold if a quest wants something inside, red for a
## body. Empty ones go dark.

var container_id := ""
var _pip: MeshInstance3D
var _light: OmniLight3D
var _spin := randf() * TAU


func build(c: RaidContainer) -> void:
	container_id = c.id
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
	if c.is_empty():
		return "empty"
	for it in c.grid.items() + c.gear.values():
		if wanted.has((it as Item).id):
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
