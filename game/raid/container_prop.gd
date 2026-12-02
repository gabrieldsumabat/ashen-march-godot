class_name ContainerProp
extends Node3D
## A searchable thing in the world (the world draws the thing itself; a body is the fallen man):
## while there is anything left to take from it, a small yellow glow hangs over it and lights it
## faintly, so that it can be found in the dark. Fainter once you have been through it, a little
## stronger and slowly pulsing if a quest wants something in it, and gone when it is empty. A
## thing that is locked glows blue instead ("We can restore the blue light for locked"). It is
## the one mark of its kind: nothing floats over a man any more. The user (2026-12-01): "Id like a
## small yellow glow above items that can be looted but remove the glow above the enemy."

const GLOW := Color(1.0, 0.82, 0.3)
const LOCKED := Color(0.42, 0.62, 1.0)   # a thing that wants a key
const UP := 1.1             # metres over the thing
const ACROSS := 0.16        # how wide the glow is
const SHINE := {"unsearched": 0.85, "body": 0.85, "locked": 0.85, "quest": 1.0, "searched": 0.35}   # how strong, by what is left (state_of)
const LIGHT := 0.45         # its light's energy at full strength
const REACH := 1.8          # and how far that carries

var container_id := ""
var _glow: MeshInstance3D
var _light: OmniLight3D
var _shine := 0.0
var _quest := false
var _colour := GLOW
var _beat := randf() * TAU


func build(c: RaidContainer) -> void:
	container_id = c.id
	_light = OmniLight3D.new()
	_light.omni_range = REACH
	_light.light_color = GLOW
	_light.shadow_enabled = false
	_light.position = Vector3(0, UP, 0)
	add_child(_light)
	_glow = Mats.mote(self, UP, GLOW, ACROSS)


## What is left in it: "unsearched", "searched", "empty", "locked", "quest" (a quest wants
## something inside) or "body".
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
	_shine = float(SHINE.get(state, 0.0))
	_quest = state == "quest"
	_colour = LOCKED if state == "locked" else GLOW
	_light.light_color = _colour
	_glow.visible = _shine > 0.0
	_light.visible = _shine > 0.0


func _process(dt: float) -> void:
	if _glow == null or not _glow.visible:
		return
	_beat += dt * 2.2
	var now := _shine * ((0.8 + 0.2 * sin(_beat)) if _quest else 1.0)
	(_glow.material_override as StandardMaterial3D).albedo_color = Color(_colour, now)
	_light.light_energy = LIGHT * now
