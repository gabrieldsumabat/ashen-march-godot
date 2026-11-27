class_name Faces
extends RefCounted
## How each trader looks, for their Portrait: the block body's palette (Blocky.LOOKS keys, plus the
## colours their pieces use), the pieces hung on it with Blocky.box_on, and the face's proportions.
##
## trader entry:
##   idle    the clip they stand in: a calm one (mx/idle is a fighting stance that swings the head)
##   look    palette; "helmet": true drops the default hair because headwear or a tonsure replaces it;
##           a colour key ending in "_glow" lights itself (a flame)
##   look_up radians the head is lifted from the idle, to look at whoever it is talking to
##   scale   the whole figure (Osric is broad)
##   turn    degrees the figure is turned from the camera
##   rest    the mood their face falls back to
##   face    "eye" size, "eye_gap" (centre to each eye), "brow" size, "mouth" width
##   pieces  [bone, size, colour key, offset, rotation in degrees (optional)], all in body terms
##           (x the body's right, y up, z forward, at rest) from the bone, as Blocky.box_on takes them
##
## Head bone landmarks: the head block spans x ±0.12, y -0.02..0.24, z ±0.12 (face at z 0.12); the
## eyes sit at y 0.13, the brows at 0.168, the mouth at 0.055. On spine_03 the chest leans back 13
## degrees, so its front is at z 0.123 - 0.231 * height; chest pieces take rotation (-13, 0, 0).
##
## mood entry (all eased into, so faces change smoothly):
##   brow_y     brows up (+) or down (-)         brow_tilt  degrees, inner ends down (+) or up (-)
##   brow_skew  right brow up, left down by it   smile      mouth corners up (+) or down (-)
##   smirk      right corner only, up by it      open       lips parted, 0..1
##   squint     eye height, 1 open               thin       lip thickness, 1 full

const CHEST_LEAN := Vector3(-13, 0, 0)

const TRADERS := {
	"maud": {
		"outfit": "Male_Peasant", "idle": "Idle_Rail", "look_up": -0.34, "scale": Vector3(0.95, 0.95, 0.95), "turn": 16.0, "rest": "glad",
		"look": {"skin": Color(0.82, 0.63, 0.51), "shirt": Color(0.5, 0.24, 0.19), "sleeve": Color(0.45, 0.22, 0.17),
			"pants": Color(0.33, 0.21, 0.16), "boots": Color(0.2, 0.15, 0.11), "hair": Color(0.68, 0.66, 0.62),
			"belt": Color(0.3, 0.2, 0.13), "helmet": true,
			"linen": Color(0.86, 0.81, 0.69), "cheek": Color(0.86, 0.5, 0.45), "brow": Color(0.5, 0.48, 0.45)},
		"face": {"eye": Vector2(0.038, 0.034), "eye_gap": 0.055, "brow": Vector2(0.05, 0.013), "mouth": 0.056},
		"pieces": [
			["Head", Vector3(0.272, 0.075, 0.272), "linen", Vector3(0, 0.24, -0.01)],        # kerchief over the crown
			["Head", Vector3(0.272, 0.16, 0.06), "linen", Vector3(0, 0.15, -0.115)],         # and down the back
			["Head", Vector3(0.07, 0.05, 0.045), "linen", Vector3(0, 0.1, -0.165)],          # its knot
			["Head", Vector3(0.18, 0.02, 0.02), "hair", Vector3(0, 0.195, 0.123)],            # grey hair at its edge
			["Head", Vector3(0.022, 0.07, 0.07), "hair", Vector3(-0.128, 0.16, 0.03)],
			["Head", Vector3(0.022, 0.07, 0.07), "hair", Vector3(0.128, 0.16, 0.03)],
			["Head", Vector3(0.11, 0.07, 0.06), "hair", Vector3(0, 0.06, -0.135)],            # a grey bun below the knot
			["Head", Vector3(0.042, 0.045, 0.036), "skin", Vector3(0, 0.093, 0.13)],          # a snub nose
			["Head", Vector3(0.034, 0.022, 0.01), "cheek", Vector3(-0.074, 0.08, 0.121)],
			["Head", Vector3(0.034, 0.022, 0.01), "cheek", Vector3(0.074, 0.08, 0.121)],
			["spine_03", Vector3(0.22, 0.15, 0.022), "linen", Vector3(0, 0.085, 0.115), CHEST_LEAN],   # apron bib
			["spine_03", Vector3(0.03, 0.07, 0.02), "linen", Vector3(-0.095, 0.185, 0.092), CHEST_LEAN],
			["spine_03", Vector3(0.03, 0.07, 0.02), "linen", Vector3(0.095, 0.185, 0.092), CHEST_LEAN],
		],
	},
	"ysolde": {
		"outfit": "Male_Peasant", "idle": "Idle_Lantern", "scale": Vector3(0.94, 0.95, 0.94), "turn": 22.0, "rest": "sly",
		"look": {"skin": Color(0.75, 0.56, 0.42), "shirt": Color(0.13, 0.42, 0.42), "sleeve": Color(0.12, 0.36, 0.36),
			"pants": Color(0.42, 0.16, 0.13), "boots": Color(0.22, 0.15, 0.1), "hair": Color(0.45, 0.2, 0.09),
			"belt": Color(0.62, 0.14, 0.12), "helmet": true,
			"scarf": Color(0.72, 0.15, 0.13), "band": Color(0.92, 0.66, 0.16), "strap": Color(0.36, 0.24, 0.14), "brow": Color(0.3, 0.14, 0.07),
			"bead_red": Color(0.8, 0.12, 0.1), "bead_blue": Color(0.18, 0.34, 0.85), "bead_amber": Color(0.95, 0.66, 0.22)},
		"face": {"eye": Vector2(0.04, 0.038), "eye_gap": 0.053, "brow": Vector2(0.05, 0.012), "mouth": 0.048},
		"pieces": [
			["Head", Vector3(0.276, 0.07, 0.27), "scarf", Vector3(0, 0.245, -0.005)],        # headscarf
			["Head", Vector3(0.28, 0.034, 0.03), "band", Vector3(0, 0.212, 0.122)],           # its saffron band on the brow
			["Head", Vector3(0.03, 0.21, 0.2), "scarf", Vector3(-0.136, 0.125, -0.02)],       # over the ears
			["Head", Vector3(0.03, 0.21, 0.2), "scarf", Vector3(0.136, 0.125, -0.02)],
			["Head", Vector3(0.276, 0.24, 0.05), "scarf", Vector3(0, 0.12, -0.135)],
			["Head", Vector3(0.024, 0.13, 0.026), "hair", Vector3(0.108, 0.1, 0.118)],        # a stray lock
			["Head", Vector3(0.034, 0.05, 0.042), "skin", Vector3(0, 0.097, 0.132)],          # a narrow nose
			["spine_03", Vector3(0.07, 0.16, 0.026), "scarf", Vector3(-0.125, 0.12, 0.108), CHEST_LEAN],   # its tail
			["spine_03", Vector3(0.05, 0.34, 0.02), "strap", Vector3(0.03, 0.1, 0.112), Vector3(-13, 0, 38)],  # pack strap
			["spine_03", Vector3(0.03, 0.03, 0.03), "bead_red", Vector3(-0.042, 0.172, 0.094)],
			["spine_03", Vector3(0.034, 0.034, 0.034), "bead_amber", Vector3(0, 0.158, 0.1)],
			["spine_03", Vector3(0.03, 0.03, 0.03), "bead_blue", Vector3(0.042, 0.172, 0.094)],
			["hand_r", Vector3(0.036, 0.042, 0.03), "bead_amber", Vector3(0.1, 0.07, 0)],         # an amber held up to sell
		],
	},
	"osric": {
		"outfit": "Male_Peasant", "idle": "Idle_FoldArms", "scale": Vector3(1.12, 1.04, 1.1), "turn": 12.0, "rest": "plain",
		"look": {"skin": Color(0.78, 0.55, 0.41), "shirt": Color(0.42, 0.38, 0.31), "sleeve": Color(0.78, 0.55, 0.41),
			"pants": Color(0.26, 0.22, 0.18), "boots": Color(0.16, 0.12, 0.09), "hair": Color(0.13, 0.09, 0.07),
			"belt": Color(0.22, 0.15, 0.1),
			"leather": Color(0.4, 0.25, 0.14), "soot": Color(0.2, 0.17, 0.15), "brow": Color(0.1, 0.07, 0.05)},
		"face": {"eye": Vector2(0.036, 0.032), "eye_gap": 0.058, "brow": Vector2(0.06, 0.02), "mouth": 0.05},
		"pieces": [
			["Head", Vector3(0.2, 0.07, 0.05), "hair", Vector3(0, 0.008, 0.112)],             # short dark beard
			["Head", Vector3(0.032, 0.11, 0.17), "hair", Vector3(-0.11, 0.04, 0.035)],
			["Head", Vector3(0.032, 0.11, 0.17), "hair", Vector3(0.11, 0.04, 0.035)],
			["Head", Vector3(0.11, 0.022, 0.026), "hair", Vector3(0, 0.073, 0.127)],          # moustache
			["Head", Vector3(0.052, 0.05, 0.042), "skin", Vector3(0, 0.097, 0.135)],          # a broad nose
			["Head", Vector3(0.06, 0.016, 0.01), "soot", Vector3(0.045, 0.205, 0.121), Vector3(0, 0, -10)],   # soot where he wiped his brow
			["neck_01", Vector3(0.16, 0.09, 0.15), "skin", Vector3(0, 0.035, 0.0)],          # a bull neck
			["upperarm_l", Vector3(0.17, 0.2, 0.17), "shirt", Vector3(0, -0.075, 0)],
			["upperarm_r", Vector3(0.17, 0.2, 0.17), "shirt", Vector3(0, -0.075, 0)],
			["spine_03", Vector3(0.3, 0.2, 0.03), "leather", Vector3(0, 0.09, 0.118), CHEST_LEAN],    # leather apron
			["spine_03", Vector3(0.035, 0.08, 0.024), "leather", Vector3(-0.115, 0.2, 0.088), CHEST_LEAN],
			["spine_03", Vector3(0.035, 0.08, 0.024), "leather", Vector3(0.115, 0.2, 0.088), CHEST_LEAN],
		],
	},
	"anselm": {
		"outfit": "Male_Peasant", "idle": "Idle_Lantern", "scale": Vector3(1.0, 1.0, 1.0), "turn": 14.0, "rest": "plain",
		"look": {"skin": Color(0.82, 0.68, 0.58), "shirt": Color(0.26, 0.21, 0.17), "sleeve": Color(0.26, 0.21, 0.17),
			"pants": Color(0.26, 0.21, 0.17), "boots": Color(0.13, 0.1, 0.08), "hair": Color(0.42, 0.35, 0.28),
			"belt": Color(0.6, 0.53, 0.38), "helmet": true,
			"cowl": Color(0.22, 0.18, 0.14), "wood": Color(0.58, 0.43, 0.25), "brow": Color(0.32, 0.26, 0.2),
			"wax": Color(0.9, 0.86, 0.72), "flame_glow": Color(1.0, 0.8, 0.35)},
		"face": {"eye": Vector2(0.036, 0.034), "eye_gap": 0.054, "brow": Vector2(0.046, 0.01), "mouth": 0.044},
		"pieces": [
			["Head", Vector3(0.264, 0.08, 0.06), "hair", Vector3(0, 0.16, -0.112)],           # the tonsure's ring
			["Head", Vector3(0.028, 0.08, 0.2), "hair", Vector3(-0.126, 0.16, -0.02)],
			["Head", Vector3(0.028, 0.08, 0.2), "hair", Vector3(0.126, 0.16, -0.02)],
			["Head", Vector3(0.264, 0.024, 0.03), "hair", Vector3(0, 0.196, 0.118)],
			["Head", Vector3(0.2, 0.035, 0.2), "skin", Vector3(0, 0.252, -0.005)],            # the shaven crown
			["Head", Vector3(0.036, 0.062, 0.042), "skin", Vector3(0, 0.09, 0.132)],          # a long nose
			["neck_01", Vector3(0.3, 0.14, 0.09), "cowl", Vector3(0, 0.03, -0.11)],           # the cowl, down round the neck
			["neck_01", Vector3(0.07, 0.11, 0.18), "cowl", Vector3(-0.115, 0.0, -0.03)],
			["neck_01", Vector3(0.07, 0.11, 0.18), "cowl", Vector3(0.115, 0.0, -0.03)],
			["spine_03", Vector3(0.34, 0.17, 0.11), "cowl", Vector3(0, 0.225, -0.175)],
			["spine_03", Vector3(0.1, 0.07, 0.25), "cowl", Vector3(-0.13, 0.215, -0.05)],
			["spine_03", Vector3(0.1, 0.07, 0.25), "cowl", Vector3(0.13, 0.215, -0.05)],
			["spine_03", Vector3(0.09, 0.075, 0.045), "cowl", Vector3(-0.07, 0.19, 0.098), CHEST_LEAN],
			["spine_03", Vector3(0.09, 0.075, 0.045), "cowl", Vector3(0.07, 0.19, 0.098), CHEST_LEAN],
			["spine_03", Vector3(0.022, 0.065, 0.016), "wood", Vector3(0, 0.1, 0.108), CHEST_LEAN],    # a wooden cross
			["spine_03", Vector3(0.05, 0.016, 0.016), "wood", Vector3(0, 0.116, 0.108), CHEST_LEAN],
			["hand_r", Vector3(0.03, 0.08, 0.03), "wax", Vector3(0.1, 0.07, 0)],               # the candle he carries
			["hand_r", Vector3(0.016, 0.03, 0.016), "flame_glow", Vector3(0.1, 0.125, 0)],
		],
	},
	"brand": {
		"outfit": "Male_Ranger", "idle": "Idle_FoldArms", "scale": Vector3(1.02, 1.01, 1.02), "turn": 10.0, "rest": "stern",
		"look": {"skin": Color(0.72, 0.54, 0.42), "shirt": Color(0.36, 0.37, 0.38), "sleeve": Color(0.56, 0.47, 0.3),
			"pants": Color(0.25, 0.23, 0.2), "boots": Color(0.15, 0.11, 0.08), "hair": Color(0.58, 0.57, 0.55),
			"belt": Color(0.24, 0.17, 0.11), "helmet": true,
			"gambeson": Color(0.56, 0.47, 0.3), "stitch": Color(0.38, 0.31, 0.2), "stubble": Color(0.6, 0.49, 0.42),
			"scar": Color(0.93, 0.72, 0.66), "badge": Color(0.74, 0.74, 0.72), "brow": Color(0.42, 0.41, 0.4)},
		"face": {"eye": Vector2(0.04, 0.026), "eye_gap": 0.056, "brow": Vector2(0.058, 0.018), "mouth": 0.052},
		"pieces": [
			["Head", Vector3(0.26, 0.04, 0.22), "hair", Vector3(0, 0.24, -0.03)],             # grey, cropped, receding
			["Head", Vector3(0.26, 0.15, 0.05), "hair", Vector3(0, 0.165, -0.11)],
			["Head", Vector3(0.022, 0.06, 0.14), "hair", Vector3(-0.124, 0.18, -0.04)],
			["Head", Vector3(0.022, 0.06, 0.14), "hair", Vector3(0.124, 0.18, -0.04)],
			["Head", Vector3(0.2, 0.07, 0.012), "stubble", Vector3(0, 0.022, 0.122)],        # grey stubble
			["Head", Vector3(0.012, 0.1, 0.16), "stubble", Vector3(-0.122, 0.05, 0.04)],
			["Head", Vector3(0.012, 0.1, 0.16), "stubble", Vector3(0.122, 0.05, 0.04)],
			["Head", Vector3(0.08, 0.016, 0.01), "stubble", Vector3(0, 0.071, 0.122)],
			["Head", Vector3(0.016, 0.11, 0.01), "scar", Vector3(-0.074, 0.128, 0.124), Vector3(0, 0, 14)],   # the scar
			["Head", Vector3(0.042, 0.05, 0.036), "skin", Vector3(0.008, 0.094, 0.131), Vector3(0, 0, 8)],   # broken nose
			["spine_03", Vector3(0.2, 0.05, 0.06), "gambeson", Vector3(0, 0.215, 0.042)],     # the gambeson's padded collar
			["spine_03", Vector3(0.24, 0.1, 0.06), "gambeson", Vector3(0, 0.24, -0.138)],
			["spine_03", Vector3(0.06, 0.09, 0.24), "gambeson", Vector3(-0.09, 0.235, -0.048)],
			["spine_03", Vector3(0.06, 0.09, 0.24), "gambeson", Vector3(0.09, 0.235, -0.048)],
			["spine_03", Vector3(0.202, 0.006, 0.062), "stitch", Vector3(0, 0.215, 0.042)],
			["upperarm_l", Vector3(0.155, 0.11, 0.155), "gambeson", Vector3(0, -0.035, 0)],
			["upperarm_r", Vector3(0.155, 0.11, 0.155), "gambeson", Vector3(0, -0.035, 0)],
			["spine_03", Vector3(0.06, 0.06, 0.012), "badge", Vector3(-0.09, 0.12, 0.1), CHEST_LEAN],   # the Grey Company's badge
		],
	},
}

const MOODS := {
	"plain": {"brow_y": 0.0, "brow_tilt": 0.0, "brow_skew": 0.0, "smile": 0.0, "smirk": 0.0, "open": 0.0, "squint": 1.0, "thin": 1.0},
	"glad": {"brow_y": 0.007, "brow_tilt": -4.0, "brow_skew": 0.0, "smile": 0.011, "smirk": 0.0, "open": 0.3, "squint": 0.8, "thin": 1.0},
	"stern": {"brow_y": -0.008, "brow_tilt": 9.0, "brow_skew": 0.0, "smile": -0.003, "smirk": 0.0, "open": 0.0, "squint": 0.78, "thin": 0.6},
	"sad": {"brow_y": 0.004, "brow_tilt": -20.0, "brow_skew": 0.0, "smile": -0.01, "smirk": 0.0, "open": 0.0, "squint": 0.88, "thin": 0.9},
	"sly": {"brow_y": 0.0, "brow_tilt": 5.0, "brow_skew": 0.011, "smile": 0.002, "smirk": 0.012, "open": 0.0, "squint": 0.62, "thin": 0.8},
	"angry": {"brow_y": -0.012, "brow_tilt": 26.0, "brow_skew": 0.0, "smile": -0.008, "smirk": 0.0, "open": 0.4, "squint": 0.72, "thin": 1.0},
}


## The trader ids that have a face.
static func ids() -> Array[String]:
	var out: Array[String] = []
	for k: String in TRADERS:
		out.append(k)
	return out


## Whether the trader has a face.
static func has(trader_id: String) -> bool:
	return TRADERS.has(trader_id)


## A trader's look entry (see the header); an empty Dictionary for anyone without a face.
static func of(trader_id: String) -> Dictionary:
	var entry: Dictionary = TRADERS.get(trader_id, {})
	return entry


## A mood's shape; an unknown mood is the plain face.
static func mood(mood_name: String) -> Dictionary:
	var shape: Dictionary = MOODS.get(mood_name, MOODS.plain)
	return shape
