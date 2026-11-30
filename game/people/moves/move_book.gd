class_name MoveBook
extends RefCounted
## The moves made from scratch: each a list of keyed poses in PoseRig's controls, baked into
## res://assets/anims/forged_lib.res by tools/forge_moves.gd and played as "fm/<name>".
##
## A move starts from a stance and lists keys. A key names only what changes; the rest carries on
## from the key before. "ease" says how the body arrives at a key: "inout" (the usual), "in"
## (gathering speed into it: a blow landing), "out" (slowing into it: a wind-up), "linear".
## "strike": [start, end] seconds while the blow travels and can land.
## The fighter is right-handed and stands left foot forward, as a man with a shield does.

const FPS := 30.0

const STANCES := {
	# sword and shield, side on: weight low and a little forward, the sword hand by the right hip
	# with the point up at the foe's face, the left arm across the body where a shield hangs
	"sword": {
		"hips": Vector3(-0.02, -0.09, 0.0), "hips_turn": Vector3(6, -30, 0), "chest_turn": Vector3(8, 10, 0), "head_turn": Vector3(-8, 20, 0),
		"foot_l": Vector3(0.14, 0, 0.3), "toe_l": 0.0, "foot_r": Vector3(-0.19, 0, -0.22), "toe_r": 50.0,
		"grip": Vector3(-0.3, 0.98, 0.14), "point": Vector3(0.2, 0.62, 0.75), "edge": Vector3(0.0, -0.75, 0.65),
		"elbow_r": Vector3(-0.5, -0.5, -0.7),
		"hand_l": Vector3(0.1, 1.14, 0.36), "roll_l": 75.0, "elbow_l": Vector3(0.7, -0.7, 0.0),
	},
}

const MOVES := {
	# standing on guard, breathing
	"sword_guard": {
		"stance": "sword", "length": 2.6, "loop": true,
		"keys": [
			{"t": 0.0},
			{"t": 1.3, "hips": Vector3(-0.02, -0.1, 0.005), "chest_turn": Vector3(10, 10, 0), "grip": Vector3(-0.3, 0.995, 0.14), "hand_l": Vector3(0.1, 1.15, 0.36)},
			{"t": 2.6, "hips": Vector3(-0.02, -0.09, 0.0), "chest_turn": Vector3(8, 10, 0), "grip": Vector3(-0.3, 0.98, 0.14), "hand_l": Vector3(0.1, 1.14, 0.36)},
		],
	},
	# the falling cut from the right shoulder down to the left hip: the body coils back over the
	# right foot, the hand leads and the blade trails, the weight goes forward as it lands
	"sword_cut_high": {
		"stance": "sword", "length": 1.3, "strike": [0.46, 0.66],
		"keys": [
			{"t": 0.0},
			{"t": 0.34, "ease": "out",
				"hips": Vector3(-0.05, -0.09, -0.08), "hips_turn": Vector3(2, -42, 0), "chest_turn": Vector3(0, -22, 0), "head_turn": Vector3(-4, 55, 0),
				"grip": Vector3(-0.36, 1.56, -0.04), "point": Vector3(-0.1, 0.9, -0.42), "edge": Vector3(0, 0.45, 0.9),
				"elbow_r": Vector3(-0.9, -0.2, -0.2),
				"hand_l": Vector3(0.16, 1.2, 0.4)},
			{"t": 0.46, "ease": "linear",
				"hips": Vector3(-0.02, -0.09, 0.0), "hips_turn": Vector3(5, -26, 0), "chest_turn": Vector3(4, -4, 0), "head_turn": Vector3(-6, 28, 0),
				"grip": Vector3(-0.3, 1.6, 0.26), "point": Vector3(-0.05, 0.95, -0.3), "edge": Vector3(0, 0.3, 0.95),
				"elbow_r": Vector3(-0.8, -0.4, -0.1)},
			{"t": 0.56, "ease": "linear",
				"hips": Vector3(0.0, -0.11, 0.1), "hips_turn": Vector3(8, -6, 0), "chest_turn": Vector3(12, 20, 0), "head_turn": Vector3(-12, -14, 0),
				"heel_r": 25.0,
				"grip": Vector3(-0.12, 1.36, 0.62), "point": Vector3(0.12, 0.55, 0.83), "edge": Vector3(0.05, -0.83, 0.55),
				"elbow_r": Vector3(-0.6, -0.7, -0.1),
				"hand_l": Vector3(0.3, 1.02, 0.14)},
			{"t": 0.7, "ease": "linear",
				"hips": Vector3(0.02, -0.13, 0.13), "hips_turn": Vector3(10, 4, 0), "chest_turn": Vector3(18, 32, 0), "head_turn": Vector3(-14, -34, 0),
				"grip": Vector3(0.18, 0.95, 0.5), "point": Vector3(0.5, -0.3, 0.8), "edge": Vector3(0.3, -0.8, -0.5),
				"hand_l": Vector3(0.34, 0.98, 0.06)},
			{"t": 0.84, "ease": "out",
				"grip": Vector3(0.3, 0.8, 0.3), "point": Vector3(0.7, -0.55, 0.3), "edge": Vector3(0.3, -0.5, -0.8)},
			{"t": 1.3,
				"hips": Vector3(-0.02, -0.09, 0.0), "hips_turn": Vector3(6, -30, 0), "chest_turn": Vector3(8, 10, 0), "head_turn": Vector3(-8, 20, 0),
				"heel_r": 0.0,
				"grip": Vector3(-0.3, 0.98, 0.14), "point": Vector3(0.2, 0.62, 0.75), "edge": Vector3(0.0, -0.75, 0.65),
				"elbow_r": Vector3(-0.5, -0.5, -0.7),
				"hand_l": Vector3(0.1, 1.14, 0.36)},
		],
	},
}

## Controls that travel on a curve through their keys (the rest go straight from key to key).
const CURVED := ["grip", "hand_l", "hips"]

static var _solver: PoseRig


static func names() -> Array:
	return MOVES.keys()


static func length(move: String) -> float:
	return float(MOVES[move].length)


## The move's keys, each with every control filled in (what it does not name carried from before)
## and its edge settled where the wrist is easiest (PoseRig.eased_edge).
static func full_keys(move: String) -> Array[Dictionary]:
	var m: Dictionary = MOVES[move]
	var held: Dictionary = PoseRig.DEFAULTS.merged(STANCES[m.stance], true)
	var out: Array[Dictionary] = []
	for key: Dictionary in m["keys"]:
		held = held.merged(key, true)
		held["ease"] = key.get("ease", "inout")
		var settled := held.duplicate()
		settled["edge"] = _rig().eased_edge(held)
		settled["edge_free"] = 0.0
		out.append(settled)
	return out


static func _rig() -> PoseRig:
	if _solver == null:
		_solver = PoseRig.new()
	return _solver

## PoseRig controls at a time in the move.
static func controls_at(move: String, t: float) -> Dictionary:
	var keys := full_keys(move)
	var i := 0
	while i < keys.size() - 2 and t >= float(keys[i + 1].t):
		i += 1
	var a := keys[i]
	var b := keys[mini(i + 1, keys.size() - 1)]
	var span := float(b.t) - float(a.t)
	var u := eased(clampf((t - float(a.t)) / span, 0.0, 1.0) if span > 0.0 else 0.0, str(b.ease))
	var before := keys[maxi(i - 1, 0)]
	var after := keys[mini(i + 2, keys.size() - 1)]
	var out := {}
	for control: String in PoseRig.DEFAULTS:
		if a[control] is float:
			out[control] = lerpf(a[control], b[control], u)
		elif control in CURVED:
			out[control] = (a[control] as Vector3).cubic_interpolate(b[control], before[control], after[control], u)
		else:
			out[control] = (a[control] as Vector3).lerp(b[control], u)
	return out


static func eased(u: float, how: String) -> float:
	match how:
		"linear":
			return u
		"in":
			return u * u
		"out":
			return 1.0 - (1.0 - u) * (1.0 - u)
	return u * u * (3.0 - 2.0 * u)
