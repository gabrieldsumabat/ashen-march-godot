class_name MoveBook
extends RefCounted
## The moves made from scratch: each a list of keyed poses in PoseRig's controls, baked into
## res://assets/anims/forged_lib.res by tools/forge_moves.gd and played as "fm/<name>".
##
## A move starts from a stance and lists keys. A key names only the controls it sets; a control it
## does not name passes through that moment untouched, on its way between the keys that do name
## it. "ease" says how the body arrives at a key: "inout" (the usual), "in" (gathering speed into
## it: a blow landing), "out" (slowing into it: a wind-up), "linear". "back": true returns every
## control to the stance; "to": a stance to go to. "ends": the stance the move leaves him in, if
## not the one it began in. "strike": [start, end] seconds while the blow travels and can land.
## "lead": true on a key turns the true edge the way the blade is travelling at that moment, as
## near as the wrist allows: a cut lands with its edge. "keep_edge": true on a move holds the edge
## as the stance has it all the way through (a thrust).
## The fighter is right-handed and stands left foot forward, as a man with a shield does.
## Going about (walking, running, stepping back and to either side) is not keyed by hand: each
## set's gaits are made from its stance (GAITS, _gait), so a man walks holding his weapon as he
## stands with it. They are "<set>_walk", "_run", "_back", "_strafe_l" and "_strafe_r".
## There are four fighting sets: "sword_" (one hand, with or without a shield), "long_" (a sword in
## both hands), "pole_" (a polearm, the left hand up the haft) and "spear_" (a spear in both hands,
## which only thrusts); and "ease_" for people who are not fighting. Every set also has
## "_fall_back" and "_fall_front" (FALLS: dying, or knocked down) and "_rise" (getting up again).

const FPS := 30.0
## Degrees a cut's true edge may be off the way its blade travels while it can land (edge_off).
const EDGE_OFF_MOST := 30.0

## A stance names PoseRig controls; "from" builds it on another stance.
const STANCES := {
	# sword and shield, side on: weight low and a little forward, the sword hand by the right hip
	# with the point up at the foe's face, the left arm across the body where a shield hangs
	"sword": {
		"hips": Vector3(-0.02, -0.09, 0.0), "hips_turn": Vector3(6, -30, 0), "chest_turn": Vector3(8, 10, 0), "head_turn": Vector3(-8, 20, 0),
		"foot_l": Vector3(0.14, 0, 0.3), "toe_l": 0.0, "foot_r": Vector3(-0.19, 0, -0.22), "toe_r": 50.0,
		"grip": Vector3(-0.3, 0.98, 0.14), "point": Vector3(0.2, 0.62, 0.75),
		"elbow_r": Vector3(-0.5, -0.5, -0.7),
		"hand_l": Vector3(0.1, 1.14, 0.36), "roll_l": 75.0, "elbow_l": Vector3(0.7, -0.7, 0.0),
	},
	# the sword thrown up across the head to take a blow on the flat
	"sword_parry": {
		"from": "sword",
		"hips": Vector3(-0.02, -0.11, -0.02), "chest_turn": Vector3(4, 12, 0), "head_turn": Vector3(-4, 18, 0),
		"grip": Vector3(-0.14, 1.52, 0.36), "point": Vector3(0.85, 0.42, 0.2),
		"elbow_r": Vector3(-0.9, -0.3, 0.0),
		"hand_l": Vector3(0.14, 1.18, 0.34),
	},
	# the shield arm thrown up and forward, the sword hand drawn back out of the way
	"shield_up": {
		"from": "sword",
		"hips": Vector3(-0.02, -0.12, 0.0), "chest_turn": Vector3(10, 16, 0), "head_turn": Vector3(-4, 12, 0),
		"hand_l": Vector3(0.1, 1.34, 0.42), "roll_l": 60.0, "elbow_l": Vector3(0.8, -0.5, 0.1),
		"grip": Vector3(-0.32, 0.98, 0.1),
	},
	# a sword in both hands: the hands before the belly, the left by the pommel, the point at the
	# foe's face
	"long": {
		"from": "sword",
		"hips_turn": Vector3(6, -24, 0), "chest_turn": Vector3(8, 8, 0), "head_turn": Vector3(-8, 16, 0),
		"grip": Vector3(-0.05, 1.08, 0.34), "point": Vector3(0.12, 0.6, 0.78), "off_hand": -0.14,
		"elbow_r": Vector3(-0.7, -0.7, -0.2), "elbow_l": Vector3(0.7, -0.7, -0.2),
	},
	# the sword thrown up before the brow, its blade across and a little up, to take a blow
	"long_parry": {
		"from": "long",
		"hips": Vector3(-0.02, -0.11, -0.02), "chest_turn": Vector3(4, 8, 0), "head_turn": Vector3(-4, 16, 0),
		"grip": Vector3(-0.04, 1.56, 0.36), "point": Vector3(0.85, 0.42, 0.2),
		"elbow_r": Vector3(-0.9, -0.4, 0.0), "elbow_l": Vector3(0.8, -0.5, 0.0),
	},
	# a polearm: the right hand back by the hip, the left well up the haft, the head toward the foe
	"pole": {
		"from": "sword",
		"hips_turn": Vector3(6, -34, 0), "chest_turn": Vector3(8, 8, 0), "head_turn": Vector3(-8, 26, 0),
		"grip": Vector3(-0.26, 0.98, -0.02), "point": Vector3(0.5, 0.28, 0.82), "off_hand": 0.55,
		"elbow_r": Vector3(-0.6, -0.4, -0.7), "elbow_l": Vector3(0.7, -0.7, 0.0),
	},
	# unarmed and at ease: upright, the arms hanging
	"ease": {
		"hips": Vector3(0.0, -0.02, 0.0), "hips_turn": Vector3(2, 0, 0), "chest_turn": Vector3(2, 0, 0),
		"foot_l": Vector3(0.11, 0, 0.02), "toe_l": 10.0, "foot_r": Vector3(-0.11, 0, -0.02), "toe_r": 10.0,
		"grip": Vector3(-0.27, 0.87, 0.02), "point": Vector3(0.1, -0.5, 0.9), "elbow_r": Vector3(-0.4, 0.0, -1.0),
		"hand_l": Vector3(0.27, 0.87, 0.02), "roll_l": 80.0, "elbow_l": Vector3(0.4, 0.0, -1.0),
	},
	# running unarmed: the elbows bent, the fists up by the ribs
	"ease_run": {
		"from": "ease",
		"grip": Vector3(-0.25, 1.08, 0.14), "point": Vector3(0.15, 0.5, 0.85), "elbow_r": Vector3(-0.3, -0.3, -1.0),
		"hand_l": Vector3(0.25, 1.1, 0.16), "elbow_l": Vector3(0.3, -0.3, -1.0),
	},
	# dead on his back: one knee a little up, the arms flung out, the head rolled aside
	"down_back": {
		"from": "ease",
		"hips": Vector3(0.0, -0.86, -0.56), "hips_turn": Vector3(-84, -6, 3), "chest_turn": Vector3(-4, 0, 6), "head_turn": Vector3(-6, 28, 4),
		"foot_l": Vector3(0.2, 0.0, 0.52), "toe_l": 32.0, "heel_l": -62.0, "foot_r": Vector3(-0.22, 0.0, 0.2), "toe_r": 38.0, "heel_r": -40.0,
		"grip": Vector3(-0.62, 0.09, -0.78), "point": Vector3(-0.5, 0.03, 0.75), "elbow_r": Vector3(-0.6, -0.1, 0.3),
		"hand_l": Vector3(0.52, 0.07, -0.62), "roll_l": 10.0, "elbow_l": Vector3(0.6, -0.1, 0.4),
	},
	# dead on his face: the arms under and ahead of him, the head turned to one side
	"down_front": {
		"from": "ease",
		"hips": Vector3(0.0, -0.85, 0.5), "hips_turn": Vector3(84, 6, -3), "chest_turn": Vector3(-6, 0, -6), "head_turn": Vector3(-10, 62, 0),
		"foot_l": Vector3(0.18, 0.0, -0.38), "toe_l": 30.0, "heel_l": 78.0, "foot_r": Vector3(-0.2, 0.0, -0.5), "toe_r": 20.0, "heel_r": 80.0,
		"grip": Vector3(-0.42, 0.08, 1.25), "point": Vector3(-0.3, 0.02, 0.9), "elbow_r": Vector3(-0.8, 0.2, 0.2),
		"hand_l": Vector3(0.36, 0.07, 1.0), "roll_l": 0.0, "elbow_l": Vector3(0.8, 0.2, 0.2),
	},
	# the haft thrown up across the body to take a blow
	"pole_parry": {
		"from": "pole",
		"hips": Vector3(-0.02, -0.11, -0.02), "chest_turn": Vector3(4, 14, 0), "head_turn": Vector3(-4, 22, 0),
		"grip": Vector3(-0.3, 1.3, 0.22), "point": Vector3(0.9, 0.35, 0.22),
		"elbow_r": Vector3(-0.8, -0.5, -0.2), "elbow_l": Vector3(0.8, -0.5, 0.0),
	},
	# a spear in both hands, levelled: the right hand over the shaft back by the hip, the left under
	# it half a metre up, the point at the foe's chest
	"spear": {
		"from": "sword",
		"hips_turn": Vector3(6, -36, 0), "chest_turn": Vector3(8, 8, 0), "head_turn": Vector3(-8, 28, 0),
		"grip": Vector3(-0.26, 1.02, -0.08), "point": Vector3(0.34, 0.1, 0.93), "off_hand": 0.5,
		"elbow_r": Vector3(-0.6, -0.3, -0.7), "elbow_l": Vector3(0.6, -0.8, 0.0),
	},
	# the shaft thrown up across the body, its point high to the left, to take a blow on the wood
	"spear_parry": {
		"from": "spear",
		"hips": Vector3(-0.02, -0.11, -0.02), "chest_turn": Vector3(4, 14, 0), "head_turn": Vector3(-4, 22, 0),
		"grip": Vector3(-0.3, 1.28, 0.2), "point": Vector3(0.88, 0.4, 0.24),
		"elbow_r": Vector3(-0.8, -0.5, -0.2), "elbow_l": Vector3(0.8, -0.5, 0.0),
	},
	# a captive on his knees: sat back on his heels, the wrists bound together before his belly,
	# the back bent and the head down
	"ease_kneel": {
		"from": "ease",
		"hips": Vector3(0.0, -0.6, -0.06), "hips_turn": Vector3(8, 0, 0), "chest_turn": Vector3(22, 0, 0), "head_turn": Vector3(18, 0, 0),
		"foot_l": Vector3(0.12, 0.05, -0.28), "toe_l": 4.0, "heel_l": 72.0, "foot_r": Vector3(-0.12, 0.05, -0.28), "toe_r": 4.0, "heel_r": 72.0,
		"grip": Vector3(-0.02, 0.5, 0.26), "point": Vector3(0.25, -0.35, 0.9), "elbow_r": Vector3(-0.8, -0.5, -0.3),
		"hand_l": Vector3(0.02, 0.5, 0.2), "roll_l": 80.0, "elbow_l": Vector3(0.8, -0.5, -0.3),
	},
	# standing easy with the arms folded on the chest
	"ease_fold": {
		"from": "ease",
		"hips": Vector3(0.01, -0.02, 0.0), "hips_turn": Vector3(-2, 0, 0), "chest_turn": Vector3(-2, 0, 0),
		"grip": Vector3(0.06, 1.2, 0.17), "point": Vector3(0.64, 0.76, -0.07), "edge": Vector3(0.61, -0.45, 0.65), "elbow_r": Vector3(-0.6, -0.8, 0.1),
		"hand_l": Vector3(-0.03, 1.25, 0.2), "fingers_l": Vector3(-0.95, 0.2, -0.2), "palm_l": Vector3(0, -0.2, -1), "elbow_l": Vector3(0.6, -0.8, 0.1),
	},
	# standing with the hands at the belt
	"ease_belt": {
		"from": "ease",
		"grip": Vector3(-0.16, 1.08, 0.15), "point": Vector3(0.33, 0.77, -0.54), "edge": Vector3(0.93, -0.16, 0.34), "elbow_r": Vector3(-1.0, -0.2, -0.3),
		"hand_l": Vector3(0.17, 1.12, 0.12), "fingers_l": Vector3(-0.5, -0.8, 0.3), "palm_l": Vector3(0, 0, -1), "elbow_l": Vector3(1.0, -0.2, -0.3),
	},
	# standing with the right hand lifted before the chest as if showing something
	"ease_show": {
		"from": "ease",
		"chest_turn": Vector3(2, -6, 0), "head_turn": Vector3(2, -8, 0),
		"grip": Vector3(-0.2, 1.15, 0.36), "point": Vector3(-0.72, 0.22, 0.56), "edge": Vector3(0.65, -0.01, 0.77), "elbow_r": Vector3(-0.5, -0.8, -0.3),
	},
}

const MOVES := {
	# standing on guard, breathing
	"sword_guard": {
		"stance": "sword", "length": 2.6, "loop": true,
		"keys": [
			{"t": 0.0},
			{"t": 1.3, "hips": Vector3(-0.02, -0.1, 0.005), "chest_turn": Vector3(10, 10, 0), "grip": Vector3(-0.3, 0.995, 0.14), "hand_l": Vector3(0.1, 1.15, 0.36)},
			{"t": 2.6, "back": true},
		],
	},
	# stepping forward on guard: the front foot goes, the back foot follows. In place: the game
	# moves him ("stride" metres a cycle). Played backwards it is the step back.
	"sword_advance": {
		"stance": "sword", "length": 0.8, "loop": true, "stride": 0.3,
		"keys": [
			{"t": 0.0, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.15), "foot_r": Vector3(-0.19, 0, -0.156), "hips": Vector3(-0.02, -0.09, 0.0)},
			{"t": 0.12, "ease": "linear", "foot_l": Vector3(0.14, 0.06, 0.3), "heel_l": -8.0, "hips": Vector3(-0.03, -0.085, 0.0)},
			{"t": 0.24, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.45), "heel_l": 0.0, "foot_r": Vector3(-0.19, 0, -0.284), "hips": Vector3(-0.02, -0.095, 0.0)},
			{"t": 0.4, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.364), "foot_r": Vector3(-0.19, 0, -0.37), "heel_r": 0.0, "hips": Vector3(-0.02, -0.09, 0.0)},
			{"t": 0.52, "ease": "linear", "foot_r": Vector3(-0.19, 0.05, -0.22), "heel_r": 14.0, "hips": Vector3(-0.01, -0.085, 0.0)},
			{"t": 0.64, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.236), "foot_r": Vector3(-0.19, 0, -0.07), "heel_r": 0.0, "hips": Vector3(-0.02, -0.095, 0.0)},
			{"t": 0.8, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.15), "foot_r": Vector3(-0.19, 0, -0.156), "hips": Vector3(-0.02, -0.09, 0.0)},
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
				"grip": Vector3(-0.36, 1.56, -0.04), "point": Vector3(-0.1, 0.9, -0.42),
				"elbow_r": Vector3(-0.9, -0.2, -0.2),
				"hand_l": Vector3(0.16, 1.2, 0.4)},
			{"t": 0.46, "ease": "linear",
				"hips": Vector3(-0.02, -0.09, 0.0), "hips_turn": Vector3(5, -26, 0), "chest_turn": Vector3(4, -4, 0), "head_turn": Vector3(-6, 28, 0),
				"grip": Vector3(-0.3, 1.6, 0.26), "point": Vector3(-0.05, 0.95, -0.3),
				"elbow_r": Vector3(-0.2, -1.0, -0.2)},
			{"t": 0.56, "ease": "linear",
				"hips": Vector3(0.0, -0.11, 0.1), "hips_turn": Vector3(8, -6, 0), "chest_turn": Vector3(12, 20, 0), "head_turn": Vector3(-12, -14, 0),
				"heel_r": 25.0,
				"grip": Vector3(-0.12, 1.36, 0.62), "point": Vector3(0.08, 0.85, 0.5),
				"elbow_r": Vector3(-0.1, -1.0, -0.1),
				"hand_l": Vector3(0.3, 1.02, 0.14)},
			{"t": 0.7, "ease": "linear",
				"hips": Vector3(0.02, -0.13, 0.13), "hips_turn": Vector3(10, 4, 0), "chest_turn": Vector3(18, 32, 0), "head_turn": Vector3(-14, -34, 0),
				"grip": Vector3(0.18, 0.95, 0.5), "point": Vector3(0.4, 0.05, 0.9), "elbow_r": Vector3(-0.5, 0.2, -0.6),
				"hand_l": Vector3(0.34, 0.98, 0.06)},
			{"t": 0.84, "ease": "out",
				"grip": Vector3(0.3, 0.8, 0.3), "point": Vector3(0.7, -0.45, 0.5)},
			{"t": 1.3, "back": true},
		],
	},
	# the level cut from the right, at the neck: the hand goes out wide and comes round with the hips
	"sword_cut_side": {
		"stance": "sword", "length": 1.25, "strike": [0.44, 0.62],
		"keys": [
			{"t": 0.0},
			{"t": 0.32, "ease": "out",
				"hips": Vector3(-0.05, -0.09, -0.07), "hips_turn": Vector3(4, -44, 0), "chest_turn": Vector3(4, -24, 0), "head_turn": Vector3(-6, 55, 0),
				"grip": Vector3(-0.48, 1.3, 0.0), "point": Vector3(-0.45, 0.7, -0.5),
				"elbow_r": Vector3(-0.6, -0.5, -0.6),
				"hand_l": Vector3(0.18, 1.18, 0.4)},
			{"t": 0.44, "ease": "linear",
				"hips": Vector3(-0.02, -0.1, 0.0), "hips_turn": Vector3(6, -24, 0), "chest_turn": Vector3(6, -2, 0), "head_turn": Vector3(-8, 26, 0),
				"grip": Vector3(-0.44, 1.3, 0.3), "point": Vector3(-0.75, 0.25, 0.3),
				"elbow_r": Vector3(-0.9, -0.1, -0.4)},
			{"t": 0.46, "ease": "linear",
				"hips": Vector3(0.0, -0.11, 0.09), "hips_turn": Vector3(8, -4, 0), "chest_turn": Vector3(10, 22, 0), "head_turn": Vector3(-10, -16, 0),
				"heel_r": 25.0,
				"grip": Vector3(-0.1, 1.3, 0.6), "point": Vector3(-0.2, 0.2, 0.96), "elbow_r": Vector3(-1.0, -0.05, -0.2),
				"hand_l": Vector3(0.3, 1.05, 0.12)},
			{"t": 0.68, "ease": "linear",
				"hips": Vector3(0.02, -0.12, 0.1), "hips_turn": Vector3(8, 6, 0), "chest_turn": Vector3(12, 34, 0), "head_turn": Vector3(-10, -38, 0),
				"grip": Vector3(0.24, 1.2, 0.4), "point": Vector3(0.55, 0.2, 0.8),
				"elbow_r": Vector3(-0.8, -0.1, -0.5)},
			{"t": 0.82, "ease": "out",
				"grip": Vector3(0.32, 1.12, 0.24), "point": Vector3(0.9, 0.15, 0.15)},
			{"t": 1.25, "back": true},
		],
	},
	# the backhand: the hand goes across to the left shoulder and the cut comes back level to the right
	"sword_cut_back": {
		"stance": "sword", "length": 1.25, "strike": [0.44, 0.62],
		"keys": [
			{"t": 0.0},
			{"t": 0.32, "ease": "out",
				"hips": Vector3(0.02, -0.09, -0.03), "hips_turn": Vector3(6, -10, 0), "chest_turn": Vector3(6, 34, 0), "head_turn": Vector3(-8, -24, 0),
				"grip": Vector3(0.16, 1.34, 0.24), "point": Vector3(0.55, 0.6, -0.45),
				"elbow_r": Vector3(0.3, -0.6, 0.7),
				"hand_l": Vector3(0.32, 1.0, 0.1)},
			{"t": 0.44, "ease": "linear",
				"hips_turn": Vector3(6, -16, 0), "chest_turn": Vector3(8, 16, 0), "head_turn": Vector3(-8, 0, 0),
				"grip": Vector3(0.04, 1.33, 0.5), "point": Vector3(0.75, 0.3, 0.55), "elbow_r": Vector3(0.6, -0.1, 0.5)},
			{"t": 0.46, "ease": "linear",
				"hips": Vector3(-0.01, -0.11, 0.08), "hips_turn": Vector3(6, -30, 0), "chest_turn": Vector3(8, -6, 0), "head_turn": Vector3(-8, 36, 0),
				"heel_r": 15.0,
				"grip": Vector3(-0.2, 1.3, 0.62), "point": Vector3(0.65, 0.25, 0.7),
				"elbow_r": Vector3(1.0, -0.05, 0.2)},
			{"t": 0.68, "ease": "linear",
				"hips_turn": Vector3(4, -40, 0), "chest_turn": Vector3(6, -22, 0), "head_turn": Vector3(-6, 55, 0),
				"grip": Vector3(-0.5, 1.25, 0.32), "point": Vector3(-0.1, 0.2, 0.98),
				"elbow_r": Vector3(0.5, -0.2, 0.8)},
			{"t": 0.82, "ease": "out",
				"grip": Vector3(-0.55, 1.18, 0.1), "point": Vector3(-0.7, 0.18, 0.7)},
			{"t": 1.25, "back": true},
		],
	},
	# the thrust: the hand drawn back by the hip, then the whole body behind the point as the
	# front foot goes out
	"sword_thrust": {
		"stance": "sword", "length": 1.1, "strike": [0.34, 0.52], "thrust": true,
		"keys": [
			{"t": 0.0},
			{"t": 0.26, "ease": "out",
				"hips": Vector3(-0.04, -0.1, -0.07), "hips_turn": Vector3(4, -42, 0), "chest_turn": Vector3(6, -8, 0), "head_turn": Vector3(-6, 50, 0),
				"grip": Vector3(-0.38, 1.14, -0.04), "point": Vector3(0.14, 0.1, 1.0),
				"elbow_r": Vector3(-0.4, -0.2, -0.9),
				"hand_l": Vector3(0.16, 1.2, 0.42), "foot_l": Vector3(0.14, 0, 0.3)},
			{"t": 0.32, "ease": "linear", "foot_l": Vector3(0.14, 0.04, 0.38)},
			{"t": 0.4, "ease": "in",
				"hips": Vector3(0.0, -0.15, 0.17), "hips_turn": Vector3(10, -8, 0), "chest_turn": Vector3(14, 26, 0), "head_turn": Vector3(-18, -16, 0),
				"heel_r": 30.0, "foot_l": Vector3(0.14, 0, 0.46),
				"grip": Vector3(-0.1, 1.24, 0.84), "point": Vector3(0.05, 0.12, 1.0),
				"elbow_r": Vector3(-0.5, -0.8, -0.1),
				"hand_l": Vector3(0.34, 1.0, 0.0)},
			{"t": 0.54, "grip": Vector3(-0.1, 1.235, 0.85)},
			{"t": 1.1, "back": true},
		],
	},
	# throwing the sword up to parry: the game holds the last pose while the guard is up
	"sword_parry": {
		"stance": "sword", "length": 0.26, "ends": "sword_parry",
		"keys": [
			{"t": 0.0},
			{"t": 0.22, "ease": "out", "to": "sword_parry"},
		],
	},
	# a blow taken on the raised sword: it drives the hand down and the body back, and he recovers
	"sword_parry_hit": {
		"stance": "sword_parry", "length": 0.5,
		"keys": [
			{"t": 0.0},
			{"t": 0.08, "ease": "out",
				"hips": Vector3(-0.03, -0.14, -0.07), "chest_turn": Vector3(-4, 8, 0), "head_turn": Vector3(2, 20, 0),
				"grip": Vector3(-0.16, 1.4, 0.28), "hand_l": Vector3(0.16, 1.12, 0.3)},
			{"t": 0.5, "back": true},
		],
	},
	# throwing the shield up: the game holds the last pose while it is raised
	"shield_up": {
		"stance": "sword", "length": 0.24, "ends": "shield_up",
		"keys": [
			{"t": 0.0},
			{"t": 0.2, "ease": "out", "to": "shield_up"},
		],
	},
	# a blow taken on the raised shield
	"shield_hit": {
		"stance": "shield_up", "length": 0.45,
		"keys": [
			{"t": 0.0},
			{"t": 0.08, "ease": "out",
				"hips": Vector3(-0.03, -0.14, -0.06), "chest_turn": Vector3(4, 10, 0),
				"hand_l": Vector3(0.12, 1.3, 0.3)},
			{"t": 0.45, "back": true},
		],
	},
	# struck about the head: it snaps back and round, the guard drops, he gathers himself
	"hit_head": {
		"stance": "sword", "length": 0.65,
		"keys": [
			{"t": 0.0},
			{"t": 0.1, "ease": "out",
				"hips": Vector3(-0.04, -0.1, -0.09), "chest_turn": Vector3(-10, -4, 6), "head_turn": Vector3(-16, 4, 10),
				"grip": Vector3(-0.34, 0.94, 0.04), "hand_l": Vector3(0.18, 1.04, 0.26)},
			{"t": 0.65, "back": true},
		],
	},
	# struck in the body: he folds over it
	"hit_body": {
		"stance": "sword", "length": 0.7,
		"keys": [
			{"t": 0.0},
			{"t": 0.12, "ease": "out",
				"hips": Vector3(-0.02, -0.14, -0.07), "chest_turn": Vector3(24, 14, 0), "head_turn": Vector3(8, 14, 0),
				"grip": Vector3(-0.3, 0.92, 0.1), "hand_l": Vector3(0.1, 1.0, 0.22)},
			{"t": 0.7, "back": true},
		],
	},
	# ------------------------------------------------------------------ a sword in both hands
	"long_guard": {
		"stance": "long", "length": 2.8, "loop": true,
		"keys": [
			{"t": 0.0},
			{"t": 1.4, "hips": Vector3(-0.02, -0.1, 0.005), "chest_turn": Vector3(10, 8, 0), "grip": Vector3(-0.05, 1.095, 0.34)},
			{"t": 2.8, "back": true},
		],
	},
	"long_advance": {
		"stance": "long", "length": 0.8, "loop": true, "stride": 0.3,
		"keys": [
			{"t": 0.0, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.15), "foot_r": Vector3(-0.19, 0, -0.156), "hips": Vector3(-0.02, -0.09, 0.0)},
			{"t": 0.12, "ease": "linear", "foot_l": Vector3(0.14, 0.06, 0.3), "heel_l": -8.0, "hips": Vector3(-0.03, -0.085, 0.0)},
			{"t": 0.24, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.45), "heel_l": 0.0, "foot_r": Vector3(-0.19, 0, -0.284), "hips": Vector3(-0.02, -0.095, 0.0)},
			{"t": 0.4, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.364), "foot_r": Vector3(-0.19, 0, -0.37), "heel_r": 0.0, "hips": Vector3(-0.02, -0.09, 0.0)},
			{"t": 0.52, "ease": "linear", "foot_r": Vector3(-0.19, 0.05, -0.22), "heel_r": 14.0, "hips": Vector3(-0.01, -0.085, 0.0)},
			{"t": 0.64, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.236), "foot_r": Vector3(-0.19, 0, -0.07), "heel_r": 0.0, "hips": Vector3(-0.02, -0.095, 0.0)},
			{"t": 0.8, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.15), "foot_r": Vector3(-0.19, 0, -0.156), "hips": Vector3(-0.02, -0.09, 0.0)},
		],
	},
	# the great falling cut: both arms carry the sword up over the head and on back until it hangs
	# behind the shoulders, the body opening under it; then the hips lead it over and down, and it
	# ends low on the left
	"long_cut_high": {
		"stance": "long", "length": 1.6, "strike": [0.6, 0.82],
		"keys": [
			{"t": 0.0},
			{"t": 0.48, "ease": "out",
				"hips": Vector3(-0.05, -0.07, -0.1), "hips_turn": Vector3(0, -42, 0), "chest_turn": Vector3(-10, -16, 0), "head_turn": Vector3(0, 52, 0),
				"grip": Vector3(-0.1, 1.75, -0.1), "point": Vector3(-0.12, 0.5, -0.86),
				"elbow_r": Vector3(-0.6, -0.6, 0.4), "elbow_l": Vector3(0.6, -0.6, 0.4)},
			{"t": 0.6, "ease": "linear", "lead": true,
				"hips": Vector3(-0.02, -0.09, 0.0), "hips_turn": Vector3(5, -26, 0), "chest_turn": Vector3(2, -4, 0), "head_turn": Vector3(-6, 28, 0),
				"grip": Vector3(-0.14, 1.7, 0.2), "point": Vector3(-0.03, 0.97, -0.1),
				"elbow_r": Vector3(-0.5, -0.8, -0.2)},
			{"t": 0.7, "ease": "linear", "lead": true,
				"hips": Vector3(0.0, -0.11, 0.1), "hips_turn": Vector3(8, -8, 0), "chest_turn": Vector3(12, 14, 0), "head_turn": Vector3(-12, -8, 0),
				"heel_r": 25.0,
				"grip": Vector3(-0.04, 1.4, 0.6), "point": Vector3(0.05, 0.7, 0.7),
				"elbow_r": Vector3(-0.6, -0.8, -0.1), "elbow_l": Vector3(0.7, -0.7, -0.1)},
			{"t": 0.84, "ease": "linear", "lead": true,
				"hips": Vector3(0.02, -0.14, 0.13), "hips_turn": Vector3(10, 2, 0), "chest_turn": Vector3(20, 22, 0), "head_turn": Vector3(-16, -24, 0),
				"grip": Vector3(0.08, 0.96, 0.5), "point": Vector3(0.25, 0.05, 0.96), "elbow_r": Vector3(-0.7, -0.2, -0.6)},
			{"t": 1.0, "ease": "out",
				"grip": Vector3(0.14, 0.84, 0.38), "point": Vector3(0.5, -0.4, 0.75)},
			{"t": 1.6, "back": true},
		],
	},
	# the level cut from the right: the sword is drawn back past the right shoulder until its blade
	# points behind him, hips and chest wound up with it, then both hands carry it round with the hips
	"long_cut_side": {
		"stance": "long", "length": 1.5, "strike": [0.56, 0.78],
		"keys": [
			{"t": 0.0},
			{"t": 0.44, "ease": "out",
				"hips": Vector3(-0.06, -0.09, -0.08), "hips_turn": Vector3(4, -52, 0), "chest_turn": Vector3(4, -36, 0), "head_turn": Vector3(-6, 74, 0),
				"grip": Vector3(-0.38, 1.35, 0.0), "point": Vector3(-0.5, 0.3, -0.81),
				"elbow_r": Vector3(-0.2, -0.7, 0.6), "elbow_l": Vector3(0.2, -0.7, 0.6)},
			{"t": 0.56, "ease": "linear", "lead": true,
				"hips": Vector3(-0.02, -0.1, 0.0), "hips_turn": Vector3(6, -28, 0), "chest_turn": Vector3(6, -10, 0), "head_turn": Vector3(-8, 32, 0),
				"grip": Vector3(-0.3, 1.3, 0.34), "point": Vector3(-0.96, 0.25, -0.05),
				"elbow_r": Vector3(0.1, -0.6, 0.8)},
			{"t": 0.66, "ease": "linear", "lead": true,
				"hips": Vector3(0.0, -0.11, 0.09), "hips_turn": Vector3(8, -4, 0), "chest_turn": Vector3(10, 18, 0), "head_turn": Vector3(-10, -12, 0),
				"heel_r": 25.0,
				"grip": Vector3(-0.04, 1.3, 0.56), "point": Vector3(-0.2, 0.2, 0.96), "elbow_r": Vector3(-1.0, -0.2, -0.2), "elbow_l": Vector3(0.7, -0.7, -0.1)},
			{"t": 0.8, "ease": "linear", "lead": true,
				"hips": Vector3(0.02, -0.12, 0.1), "hips_turn": Vector3(8, 6, 0), "chest_turn": Vector3(12, 30, 0), "head_turn": Vector3(-10, -34, 0),
				"grip": Vector3(0.18, 1.22, 0.42), "point": Vector3(0.55, 0.2, 0.8),
				"elbow_r": Vector3(-0.8, -0.3, -0.5)},
			{"t": 0.94, "ease": "out",
				"grip": Vector3(0.24, 1.14, 0.28), "point": Vector3(0.9, 0.15, 0.15)},
			{"t": 1.5, "back": true},
		],
	},
	# the cut back from the left: the sword drawn back past the left shoulder until its blade points
	# behind him, then carried level round to the right
	"long_cut_back": {
		"stance": "long", "length": 1.5, "strike": [0.56, 0.78],
		"keys": [
			{"t": 0.0},
			{"t": 0.44, "ease": "out",
				"hips": Vector3(0.03, -0.09, -0.05), "hips_turn": Vector3(6, -4, 0), "chest_turn": Vector3(6, 40, 0), "head_turn": Vector3(-8, -34, 0),
				"grip": Vector3(0.26, 1.4, 0.1), "point": Vector3(0.52, 0.3, -0.8),
				"elbow_r": Vector3(0.3, -0.7, 0.6), "elbow_l": Vector3(0.8, -0.5, -0.3)},
			{"t": 0.56, "ease": "linear", "lead": true,
				"hips_turn": Vector3(6, -16, 0), "chest_turn": Vector3(8, 14, 0), "head_turn": Vector3(-8, 2, 0),
				"grip": Vector3(0.12, 1.34, 0.46), "point": Vector3(0.96, 0.27, 0.1), "elbow_r": Vector3(0.5, -0.3, 0.5)},
			{"t": 0.66, "ease": "linear", "lead": true,
				"hips": Vector3(-0.01, -0.11, 0.08), "hips_turn": Vector3(6, -28, 0), "chest_turn": Vector3(8, -4, 0), "head_turn": Vector3(-8, 32, 0),
				"heel_r": 15.0,
				"grip": Vector3(-0.1, 1.3, 0.58), "point": Vector3(0.45, 0.25, 0.86),
				"elbow_r": Vector3(0.6, -0.5, 0.2), "elbow_l": Vector3(0.7, -0.7, -0.1)},
			{"t": 0.8, "ease": "linear", "lead": true,
				"hips_turn": Vector3(4, -38, 0), "chest_turn": Vector3(6, -20, 0), "head_turn": Vector3(-6, 52, 0),
				"grip": Vector3(-0.3, 1.26, 0.4), "point": Vector3(-0.3, 0.2, 0.93),
				"elbow_r": Vector3(-0.2, -0.6, 0.6)},
			{"t": 0.94, "ease": "out",
				"grip": Vector3(-0.36, 1.2, 0.22), "point": Vector3(-0.8, 0.18, 0.57)},
			{"t": 1.5, "back": true},
		],
	},
	# the thrust with both hands behind it
	"long_thrust": {
		"stance": "long", "length": 1.2, "strike": [0.38, 0.56], "thrust": true, "keep_edge": true,
		"keys": [
			{"t": 0.0},
			{"t": 0.3, "ease": "out",
				"hips": Vector3(-0.04, -0.1, -0.07), "hips_turn": Vector3(4, -40, 0), "chest_turn": Vector3(6, -10, 0), "head_turn": Vector3(-6, 50, 0),
				"grip": Vector3(-0.2, 1.16, 0.06), "point": Vector3(0.12, 0.1, 1.0),
				"elbow_r": Vector3(-0.5, -0.4, -0.8), "foot_l": Vector3(0.14, 0, 0.3)},
			{"t": 0.36, "ease": "linear", "foot_l": Vector3(0.14, 0.04, 0.38)},
			{"t": 0.44, "ease": "in",
				"hips": Vector3(0.0, -0.15, 0.17), "hips_turn": Vector3(10, -10, 0), "chest_turn": Vector3(14, 16, 0), "head_turn": Vector3(-18, -6, 0),
				"heel_r": 30.0, "foot_l": Vector3(0.14, 0, 0.46),
				"grip": Vector3(-0.03, 1.27, 0.78), "point": Vector3(0.03, 0.1, 1.0),
				"elbow_r": Vector3(-0.6, -0.8, -0.1)},
			{"t": 0.58, "grip": Vector3(-0.03, 1.265, 0.79)},
			{"t": 1.2, "back": true},
		],
	},
	"long_parry": {
		"stance": "long", "length": 0.28, "ends": "long_parry",
		"keys": [
			{"t": 0.0},
			{"t": 0.24, "ease": "out", "to": "long_parry"},
		],
	},
	"long_parry_hit": {
		"stance": "long_parry", "length": 0.5,
		"keys": [
			{"t": 0.0},
			{"t": 0.08, "ease": "out",
				"hips": Vector3(-0.03, -0.14, -0.07), "chest_turn": Vector3(-4, 6, 0), "head_turn": Vector3(2, 18, 0),
				"grip": Vector3(-0.05, 1.44, 0.28)},
			{"t": 0.5, "back": true},
		],
	},
	"long_hit_head": {
		"stance": "long", "length": 0.65,
		"keys": [
			{"t": 0.0},
			{"t": 0.1, "ease": "out",
				"hips": Vector3(-0.04, -0.1, -0.09), "chest_turn": Vector3(-10, -4, 6), "head_turn": Vector3(-16, 4, 10),
				"grip": Vector3(-0.08, 1.02, 0.26)},
			{"t": 0.65, "back": true},
		],
	},
	"long_hit_body": {
		"stance": "long", "length": 0.7,
		"keys": [
			{"t": 0.0},
			{"t": 0.12, "ease": "out",
				"hips": Vector3(-0.02, -0.14, -0.07), "chest_turn": Vector3(24, 12, 0), "head_turn": Vector3(8, 14, 0),
				"grip": Vector3(-0.05, 0.98, 0.3)},
			{"t": 0.7, "back": true},
		],
	},
	# ------------------------------------------------------------------ a polearm
	"pole_guard": {
		"stance": "pole", "length": 2.8, "loop": true,
		"keys": [
			{"t": 0.0},
			{"t": 1.4, "hips": Vector3(-0.02, -0.1, 0.005), "chest_turn": Vector3(10, 8, 0), "grip": Vector3(-0.26, 0.995, -0.02)},
			{"t": 2.8, "back": true},
		],
	},
	"pole_advance": {
		"stance": "pole", "length": 0.8, "loop": true, "stride": 0.3,
		"keys": [
			{"t": 0.0, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.15), "foot_r": Vector3(-0.19, 0, -0.156), "hips": Vector3(-0.02, -0.09, 0.0)},
			{"t": 0.12, "ease": "linear", "foot_l": Vector3(0.14, 0.06, 0.3), "heel_l": -8.0, "hips": Vector3(-0.03, -0.085, 0.0)},
			{"t": 0.24, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.45), "heel_l": 0.0, "foot_r": Vector3(-0.19, 0, -0.284), "hips": Vector3(-0.02, -0.095, 0.0)},
			{"t": 0.4, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.364), "foot_r": Vector3(-0.19, 0, -0.37), "heel_r": 0.0, "hips": Vector3(-0.02, -0.09, 0.0)},
			{"t": 0.52, "ease": "linear", "foot_r": Vector3(-0.19, 0.05, -0.22), "heel_r": 14.0, "hips": Vector3(-0.01, -0.085, 0.0)},
			{"t": 0.64, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.236), "foot_r": Vector3(-0.19, 0, -0.07), "heel_r": 0.0, "hips": Vector3(-0.02, -0.095, 0.0)},
			{"t": 0.8, "ease": "linear", "foot_l": Vector3(0.14, 0, 0.15), "foot_r": Vector3(-0.19, 0, -0.156), "hips": Vector3(-0.02, -0.09, 0.0)},
		],
	},
	# the thrust with the head: drawn back along the hip, then driven out with the whole body, the
	# left hand letting the haft run through it
	"pole_thrust": {
		"stance": "pole", "length": 1.25, "strike": [0.4, 0.58], "thrust": true, "keep_edge": true,
		"keys": [
			{"t": 0.0},
			{"t": 0.32, "ease": "out",
				"hips": Vector3(-0.04, -0.1, -0.07), "hips_turn": Vector3(4, -44, 0), "chest_turn": Vector3(6, -6, 0), "head_turn": Vector3(-6, 48, 0),
				"grip": Vector3(-0.34, 1.02, -0.22), "point": Vector3(0.36, 0.18, 0.92),
				"elbow_r": Vector3(-0.5, -0.2, -0.9), "foot_l": Vector3(0.14, 0, 0.3)},
			{"t": 0.38, "ease": "linear", "foot_l": Vector3(0.14, 0.04, 0.38)},
			{"t": 0.46, "ease": "in",
				"hips": Vector3(0.0, -0.15, 0.17), "hips_turn": Vector3(10, -14, 0), "chest_turn": Vector3(14, 14, 0), "head_turn": Vector3(-18, 0, 0),
				"heel_r": 30.0, "foot_l": Vector3(0.14, 0, 0.46),
				"grip": Vector3(-0.14, 1.14, 0.36), "point": Vector3(0.16, 0.1, 0.98), "off_hand": 0.32,
				"elbow_r": Vector3(-0.6, -0.6, -0.4)},
			{"t": 0.6, "grip": Vector3(-0.14, 1.135, 0.37)},
			{"t": 1.25, "back": true},
		],
	},
	# the sweep: the butt is pushed forward across the body and the head swung away behind his right
	# side, hips and chest wound up with it; then it comes round level across the foe
	"pole_cut_side": {
		"stance": "pole", "length": 1.6, "strike": [0.58, 0.8],
		"keys": [
			{"t": 0.0},
			{"t": 0.46, "ease": "out",
				"hips": Vector3(-0.06, -0.09, -0.08), "hips_turn": Vector3(4, -56, 0), "chest_turn": Vector3(2, -34, 0), "head_turn": Vector3(-6, 78, 0),
				"grip": Vector3(-0.4, 1.15, 0.05), "point": Vector3(-0.66, 0.28, -0.7), "off_hand": 0.42,
				"elbow_r": Vector3(-0.3, -0.6, 0.7)},
			{"t": 0.58, "ease": "linear", "lead": true,
				"hips": Vector3(-0.02, -0.1, 0.0), "hips_turn": Vector3(6, -38, 0), "chest_turn": Vector3(6, -12, 0), "head_turn": Vector3(-8, 44, 0),
				"grip": Vector3(-0.3, 1.15, 0.2), "point": Vector3(-0.97, 0.22, 0.08), "off_hand": 0.5,
				"elbow_r": Vector3(0.15, -0.6, 0.75)},
			{"t": 0.68, "ease": "linear", "lead": true,
				"hips": Vector3(0.0, -0.11, 0.08), "hips_turn": Vector3(8, -18, 0), "chest_turn": Vector3(10, 10, 0), "head_turn": Vector3(-10, 6, 0),
				"heel_r": 20.0,
				"grip": Vector3(-0.22, 1.08, 0.22), "point": Vector3(0.0, 0.22, 0.97), "off_hand": 0.55, "elbow_r": Vector3(-0.6, -0.4, -0.7)},
			{"t": 0.82, "ease": "linear", "lead": true,
				"hips": Vector3(0.02, -0.12, 0.1), "hips_turn": Vector3(8, -6, 0), "chest_turn": Vector3(12, 24, 0), "head_turn": Vector3(-10, -18, 0),
				"grip": Vector3(-0.08, 1.05, 0.3), "point": Vector3(0.6, 0.15, 0.78)},
			{"t": 0.96, "ease": "out",
				"grip": Vector3(-0.02, 1.02, 0.26), "point": Vector3(0.85, 0.1, 0.5)},
			{"t": 1.6, "back": true},
		],
	},
	# the chop: both hands lift the haft up and over until the head hangs behind his right shoulder,
	# the body opening under it; then it is brought over and straight down
	"pole_cut_high": {
		"stance": "pole", "length": 1.7, "strike": [0.62, 0.84],
		"keys": [
			{"t": 0.0},
			{"t": 0.5, "ease": "out",
				"hips": Vector3(-0.06, -0.07, -0.1), "hips_turn": Vector3(0, -46, 0), "chest_turn": Vector3(-10, -14, 0), "head_turn": Vector3(0, 54, 0),
				"grip": Vector3(-0.2, 1.6, 0.05), "point": Vector3(-0.16, 0.68, -0.72), "off_hand": 0.42,
				"elbow_r": Vector3(-0.3, -0.6, 0.7), "elbow_l": Vector3(0.6, -0.5, 0.5)},
			{"t": 0.62, "ease": "linear", "lead": true,
				"hips": Vector3(-0.02, -0.09, 0.0), "hips_turn": Vector3(5, -34, 0), "chest_turn": Vector3(2, -2, 0), "head_turn": Vector3(-6, 34, 0),
				"grip": Vector3(-0.24, 1.42, 0.14), "point": Vector3(0.02, 0.97, 0.24), "off_hand": 0.5,
				"elbow_r": Vector3(-0.5, -0.6, 0.3), "elbow_l": Vector3(0.7, -0.5, 0.3)},
			{"t": 0.72, "ease": "linear", "lead": true,
				"hips": Vector3(0.0, -0.11, 0.09), "hips_turn": Vector3(8, -24, 0), "chest_turn": Vector3(14, 8, 0), "head_turn": Vector3(-12, 16, 0),
				"heel_r": 20.0,
				"grip": Vector3(-0.24, 1.08, 0.2), "point": Vector3(0.14, 0.45, 0.88), "off_hand": 0.55, "elbow_r": Vector3(-0.7, -0.5, -0.5), "elbow_l": Vector3(0.7, -0.7, 0.0)},
			{"t": 0.86, "ease": "linear", "lead": true,
				"hips": Vector3(0.02, -0.15, 0.12), "hips_turn": Vector3(10, -18, 0), "chest_turn": Vector3(24, 10, 0), "head_turn": Vector3(-18, 8, 0),
				"grip": Vector3(-0.2, 0.9, 0.3), "point": Vector3(0.22, -0.12, 0.97)},
			{"t": 1.02, "ease": "out",
				"grip": Vector3(-0.18, 0.84, 0.3), "point": Vector3(0.26, -0.3, 0.92)},
			{"t": 1.7, "back": true},
		],
	},
	"pole_parry": {
		"stance": "pole", "length": 0.3, "ends": "pole_parry",
		"keys": [
			{"t": 0.0},
			{"t": 0.26, "ease": "out", "to": "pole_parry"},
		],
	},
	"pole_parry_hit": {
		"stance": "pole_parry", "length": 0.5,
		"keys": [
			{"t": 0.0},
			{"t": 0.08, "ease": "out",
				"hips": Vector3(-0.03, -0.14, -0.07), "chest_turn": Vector3(-4, 10, 0), "head_turn": Vector3(2, 22, 0),
				"grip": Vector3(-0.3, 1.2, 0.14)},
			{"t": 0.5, "back": true},
		],
	},
	"pole_hit_head": {
		"stance": "pole", "length": 0.65,
		"keys": [
			{"t": 0.0},
			{"t": 0.1, "ease": "out",
				"hips": Vector3(-0.04, -0.1, -0.09), "chest_turn": Vector3(-10, -4, 6), "head_turn": Vector3(-16, 10, 10),
				"grip": Vector3(-0.3, 0.94, -0.08)},
			{"t": 0.65, "back": true},
		],
	},
	"pole_hit_body": {
		"stance": "pole", "length": 0.7,
		"keys": [
			{"t": 0.0},
			{"t": 0.12, "ease": "out",
				"hips": Vector3(-0.02, -0.14, -0.07), "chest_turn": Vector3(24, 12, 0), "head_turn": Vector3(8, 20, 0),
				"grip": Vector3(-0.27, 0.92, -0.04)},
			{"t": 0.7, "back": true},
		],
	},
	# ------------------------------------------------------------------ a spear in both hands
	"spear_guard": {
		"stance": "spear", "length": 2.8, "loop": true,
		"keys": [
			{"t": 0.0},
			{"t": 1.4, "hips": Vector3(-0.02, -0.1, 0.005), "chest_turn": Vector3(10, 8, 0), "grip": Vector3(-0.26, 1.035, -0.08)},
			{"t": 2.8, "back": true},
		],
	},
	# the thrust at the face: the spear drawn back along its own line past the hip, then driven up
	# and out with the body behind it, the shaft running through the left hand
	"spear_thrust_high": {
		"stance": "spear", "length": 1.25, "strike": [0.4, 0.58], "thrust": true, "keep_edge": true,
		"keys": [
			{"t": 0.0},
			{"t": 0.32, "ease": "out",
				"hips": Vector3(-0.04, -0.1, -0.07), "hips_turn": Vector3(4, -46, 0), "chest_turn": Vector3(6, -6, 0), "head_turn": Vector3(-6, 50, 0),
				"grip": Vector3(-0.36, 1.1, -0.3), "point": Vector3(0.3, 0.16, 0.94),
				"elbow_r": Vector3(-0.5, -0.2, -0.9), "foot_l": Vector3(0.14, 0, 0.3)},
			{"t": 0.38, "ease": "linear", "foot_l": Vector3(0.14, 0.04, 0.38)},
			{"t": 0.46, "ease": "in",
				"hips": Vector3(0.0, -0.14, 0.17), "hips_turn": Vector3(10, -14, 0), "chest_turn": Vector3(12, 14, 0), "head_turn": Vector3(-16, 0, 0),
				"heel_r": 30.0, "foot_l": Vector3(0.14, 0, 0.46),
				"grip": Vector3(0.0, 1.1, 0.32), "point": Vector3(0.08, 0.2, 0.98), "off_hand": 0.3,
				"elbow_r": Vector3(-0.2, 0.2, -1.0)},
			{"t": 0.6, "grip": Vector3(0.0, 1.095, 0.33)},
			{"t": 1.25, "back": true},
		],
	},
	# the thrust at the belly and thigh: the same, sunk on the front knee with the point dipped
	"spear_thrust_low": {
		"stance": "spear", "length": 1.25, "strike": [0.4, 0.58], "thrust": true, "keep_edge": true,
		"keys": [
			{"t": 0.0},
			{"t": 0.32, "ease": "out",
				"hips": Vector3(-0.04, -0.11, -0.07), "hips_turn": Vector3(4, -46, 0), "chest_turn": Vector3(8, -6, 0), "head_turn": Vector3(-4, 50, 0),
				"grip": Vector3(-0.36, 1.0, -0.3), "point": Vector3(0.3, 0.0, 0.95),
				"elbow_r": Vector3(-0.5, -0.2, -0.9), "foot_l": Vector3(0.14, 0, 0.3)},
			{"t": 0.38, "ease": "linear", "foot_l": Vector3(0.14, 0.04, 0.38)},
			{"t": 0.46, "ease": "in",
				"hips": Vector3(0.0, -0.2, 0.18), "hips_turn": Vector3(12, -14, 0), "chest_turn": Vector3(18, 14, 0), "head_turn": Vector3(-14, 0, 0),
				"heel_r": 30.0, "foot_l": Vector3(0.14, 0, 0.48),
				"grip": Vector3(-0.12, 0.96, 0.4), "point": Vector3(0.1, -0.2, 0.97), "off_hand": 0.3,
				"elbow_r": Vector3(-0.6, -0.5, -0.5)},
			{"t": 0.6, "grip": Vector3(-0.12, 0.955, 0.41)},
			{"t": 1.25, "back": true},
		],
	},
	# the driven thrust: the whole body coiled back over the right foot with the spear drawn far
	# behind the hip, a long step, and the spear run out to the end of both arms
	"spear_thrust_heavy": {
		"stance": "spear", "length": 1.7, "strike": [0.62, 0.84], "thrust": true, "keep_edge": true,
		"keys": [
			{"t": 0.0},
			{"t": 0.5, "ease": "out",
				"hips": Vector3(-0.07, -0.13, -0.13), "hips_turn": Vector3(2, -56, 0), "chest_turn": Vector3(4, -14, 0), "head_turn": Vector3(-4, 68, 0),
				"grip": Vector3(-0.28, 1.08, -0.38), "point": Vector3(0.24, 0.1, 0.96), "off_hand": 0.6,
				"elbow_r": Vector3(-0.5, -0.1, -0.9), "foot_l": Vector3(0.14, 0, 0.3)},
			{"t": 0.6, "ease": "linear", "foot_l": Vector3(0.14, 0.06, 0.42)},
			{"t": 0.7, "ease": "in",
				"hips": Vector3(0.02, -0.19, 0.24), "hips_turn": Vector3(12, -6, 0), "chest_turn": Vector3(16, 20, 0), "head_turn": Vector3(-18, -12, 0),
				"heel_r": 38.0, "foot_l": Vector3(0.14, 0, 0.58),
				"grip": Vector3(0.06, 1.04, 0.46), "point": Vector3(0.03, 0.1, 1.0), "off_hand": 0.24,
				"elbow_r": Vector3(-0.6, 0.2, -1.0)},
			{"t": 0.88, "grip": Vector3(0.06, 1.035, 0.47)},
			{"t": 1.7, "back": true},
		],
	},
	"spear_parry": {
		"stance": "spear", "length": 0.3, "ends": "spear_parry",
		"keys": [
			{"t": 0.0},
			{"t": 0.26, "ease": "out", "to": "spear_parry"},
		],
	},
	"spear_parry_hit": {
		"stance": "spear_parry", "length": 0.5,
		"keys": [
			{"t": 0.0},
			{"t": 0.08, "ease": "out",
				"hips": Vector3(-0.03, -0.14, -0.07), "chest_turn": Vector3(-4, 10, 0), "head_turn": Vector3(2, 22, 0),
				"grip": Vector3(-0.3, 1.18, 0.12)},
			{"t": 0.5, "back": true},
		],
	},
	"spear_hit_head": {
		"stance": "spear", "length": 0.65,
		"keys": [
			{"t": 0.0},
			{"t": 0.1, "ease": "out",
				"hips": Vector3(-0.04, -0.1, -0.09), "chest_turn": Vector3(-10, -4, 6), "head_turn": Vector3(-16, 10, 10),
				"grip": Vector3(-0.3, 0.98, -0.14)},
			{"t": 0.65, "back": true},
		],
	},
	"spear_hit_body": {
		"stance": "spear", "length": 0.7,
		"keys": [
			{"t": 0.0},
			{"t": 0.12, "ease": "out",
				"hips": Vector3(-0.02, -0.14, -0.07), "chest_turn": Vector3(24, 12, 0), "head_turn": Vector3(8, 20, 0),
				"grip": Vector3(-0.27, 0.96, -0.1)},
			{"t": 0.7, "back": true},
		],
	},
	# a spear in one hand beside a shield, or any one-handed thrust meant to end it: drawn far back
	# past the hip, then a long step behind the point
	"sword_lunge": {
		"stance": "sword", "length": 1.5, "strike": [0.56, 0.76], "thrust": true, "keep_edge": true,
		"keys": [
			{"t": 0.0},
			{"t": 0.44, "ease": "out",
				"hips": Vector3(-0.06, -0.12, -0.11), "hips_turn": Vector3(4, -50, 0), "chest_turn": Vector3(6, -14, 0), "head_turn": Vector3(-6, 62, 0),
				"grip": Vector3(-0.42, 1.12, -0.16), "point": Vector3(0.16, 0.1, 1.0),
				"elbow_r": Vector3(-0.4, -0.2, -0.9),
				"hand_l": Vector3(0.16, 1.22, 0.44), "foot_l": Vector3(0.14, 0, 0.3)},
			{"t": 0.54, "ease": "linear", "foot_l": Vector3(0.14, 0.05, 0.42)},
			{"t": 0.63, "ease": "in",
				"hips": Vector3(0.01, -0.18, 0.22), "hips_turn": Vector3(12, -6, 0), "chest_turn": Vector3(16, 28, 0), "head_turn": Vector3(-18, -20, 0),
				"heel_r": 36.0, "foot_l": Vector3(0.14, 0, 0.56),
				"grip": Vector3(-0.08, 1.22, 0.92), "point": Vector3(0.04, 0.1, 1.0),
				"elbow_r": Vector3(-1.0, 0.4, -0.8),
				"hand_l": Vector3(0.34, 1.0, 0.0)},
			{"t": 0.8, "grip": Vector3(-0.08, 1.215, 0.93)},
			{"t": 1.5, "back": true},
		],
	},
	# ------------------------------------------------------------------ people who are not fighting
	# a captive kneeling bound, rocking a little as he breathes
	"ease_kneel": {
		"stance": "ease_kneel", "length": 3.4, "loop": true,
		"keys": [
			{"t": 0.0},
			{"t": 1.7, "hips": Vector3(0.0, -0.6, -0.05), "chest_turn": Vector3(26, 0, 0), "head_turn": Vector3(22, 0, 0),
				"grip": Vector3(-0.02, 0.49, 0.27), "hand_l": Vector3(0.02, 0.49, 0.21)},
			{"t": 3.4, "back": true},
		],
	},
	# cut loose: the left foot is set down in front, he pushes up off the right knee and stands
	"ease_rise": {
		"stance": "ease_kneel", "length": 1.1, "ends": "ease",
		"keys": [
			{"t": 0.0},
			{"t": 0.3, "ease": "out",
				"hips": Vector3(0.0, -0.5, 0.0), "hips_turn": Vector3(14, 0, 0), "chest_turn": Vector3(24, 0, 0), "head_turn": Vector3(-10, 0, 0),
				"foot_l": Vector3(0.14, 0.0, 0.26), "heel_l": 0.0,
				"grip": Vector3(-0.2, 0.62, 0.3), "hand_l": Vector3(0.2, 0.62, 0.32)},
			{"t": 0.7, "ease": "inout",
				"hips": Vector3(0.0, -0.2, 0.08), "hips_turn": Vector3(12, 0, 0), "chest_turn": Vector3(14, 0, 0), "head_turn": Vector3(-6, 0, 0),
				"foot_r": Vector3(-0.12, 0.02, -0.12), "heel_r": 30.0,
				"grip": Vector3(-0.27, 0.86, 0.14), "hand_l": Vector3(0.27, 0.86, 0.14)},
			{"t": 1.1, "to": "ease"},
		],
	},
	"ease_fold": {
		"stance": "ease_fold", "length": 4.0, "loop": true,
		"keys": [
			{"t": 0.0},
			{"t": 2.0, "hips": Vector3(0.014, -0.024, 0.003), "chest_turn": Vector3(0, 0, 0), "head_turn": Vector3(1, 3, 0),
				"grip": Vector3(0.06, 1.21, 0.175), "hand_l": Vector3(-0.03, 1.26, 0.205)},
			{"t": 4.0, "back": true},
		],
	},
	"ease_belt": {
		"stance": "ease_belt", "length": 3.6, "loop": true,
		"keys": [
			{"t": 0.0},
			{"t": 1.8, "hips": Vector3(-0.012, -0.024, 0.003), "chest_turn": Vector3(4, 0, 0), "head_turn": Vector3(0, -3, 0)},
			{"t": 3.6, "back": true},
		],
	},
	"ease_show": {
		"stance": "ease_show", "length": 4.4, "loop": true,
		"keys": [
			{"t": 0.0},
			{"t": 1.2, "grip": Vector3(-0.19, 1.18, 0.39), "chest_turn": Vector3(4, -8, 0), "head_turn": Vector3(4, -12, 0)},
			{"t": 2.6, "grip": Vector3(-0.21, 1.14, 0.35), "hips": Vector3(0.0, -0.026, 0.004), "head_turn": Vector3(0, -4, 0)},
			{"t": 4.4, "back": true},
		],
	},
}

## How a man goes about. step: metres a foot travels on the ground each stride; time: seconds for
## the two strides of a cycle; lift: how high the foot comes off the ground; way: where he is going
## (x his left, y forward); square: how far the hips turn from the stance's side-on toward the way
## he goes, 0 to 1; sink: the hips lowered; lean: degrees the body tips forward; swing: metres free
## hands swing.
const GAITS := {
	"walk": {"step": 0.56, "time": 0.8, "lift": 0.07, "way": Vector2(0, 1), "square": 0.5, "sink": 0.0, "lean": 2.0, "swing": 0.1},
	"run": {"step": 0.9, "time": 0.5, "lift": 0.15, "way": Vector2(0, 1), "square": 0.75, "sink": -0.04, "lean": 12.0, "swing": 0.2},
	"back": {"step": 0.42, "time": 0.7, "lift": 0.05, "way": Vector2(0, -1), "square": 0.3, "sink": -0.01, "lean": 0.0, "swing": 0.05},
	"strafe_l": {"step": 0.36, "time": 0.56, "lift": 0.05, "way": Vector2(1, 0), "square": 0.0, "sink": -0.01, "lean": 0.0, "swing": 0.0},
	"strafe_r": {"step": 0.36, "time": 0.56, "lift": 0.05, "way": Vector2(-1, 0), "square": 0.0, "sink": -0.01, "lean": 0.0, "swing": 0.0},
}
## The stance each set goes about in, and the one it runs in where that differs.
const GAIT_SETS := {"sword": {}, "long": {}, "pole": {}, "spear": {}, "ease": {"run": "ease_run"}}

## How a man dies, from any stance: the keys of his fall and the stance he is left lying in. The
## game plays "<set>_fall_back" when the blow came from in front of him and "_fall_front" when it
## came from behind, and leaves him as the move ends. Each key is reached faster than the last until he
## hits the ground: a key he slowed into would hang him in the air.
const FALLS := {
	"fall_back": {"length": 0.85, "ends": "down_back", "keys": [
		{"t": 0.0},
		{"t": 0.26, "ease": "in", "off_hand": 0.0,
			"hips": Vector3(-0.02, -0.2, -0.14), "hips_turn": Vector3(-14, -10, 0), "chest_turn": Vector3(-18, 0, 4), "head_turn": Vector3(-20, 10, 6),
			"grip": Vector3(-0.42, 1.1, 0.1), "point": Vector3(-0.3, 0.6, 0.7), "hand_l": Vector3(0.42, 1.05, 0.15)},
		{"t": 0.46, "ease": "linear",
			"hips": Vector3(0.0, -0.54, -0.4), "hips_turn": Vector3(-52, -6, 0), "chest_turn": Vector3(-10, 0, 4), "head_turn": Vector3(10, 10, 0),
			"foot_l": Vector3(0.16, 0.0, 0.34), "heel_l": -20.0, "foot_r": Vector3(-0.2, 0.0, 0.1), "heel_r": -15.0,
			"grip": Vector3(-0.55, 0.5, -0.5), "point": Vector3(-0.5, 0.3, 0.7), "hand_l": Vector3(0.5, 0.45, -0.45)},
		{"t": 0.55, "ease": "linear", "to": "down_back"},
		{"t": 0.63, "ease": "out", "hips": Vector3(0.0, -0.83, -0.56), "head_turn": Vector3(-2, 22, 4)},
		{"t": 0.85, "to": "down_back"},
	]},
	"fall_front": {"length": 0.85, "ends": "down_front", "keys": [
		{"t": 0.0},
		{"t": 0.26, "ease": "in", "off_hand": 0.0,
			"hips": Vector3(0.0, -0.16, 0.1), "hips_turn": Vector3(16, 0, 0), "chest_turn": Vector3(22, 0, -4), "head_turn": Vector3(14, -10, 0),
			"grip": Vector3(-0.3, 0.9, 0.5), "point": Vector3(0.1, -0.4, 0.9), "hand_l": Vector3(0.3, 0.9, 0.5)},
		{"t": 0.46, "ease": "linear",
			"hips": Vector3(0.0, -0.5, 0.36), "hips_turn": Vector3(40, 4, 0), "chest_turn": Vector3(20, 0, -4), "head_turn": Vector3(-10, 30, 0),
			"foot_l": Vector3(0.14, 0.0, 0.1), "heel_l": 40.0, "foot_r": Vector3(-0.19, 0.0, -0.3), "heel_r": 60.0,
			"grip": Vector3(-0.3, 0.4, 0.8), "point": Vector3(-0.1, -0.2, 0.9), "hand_l": Vector3(0.3, 0.4, 0.8)},
		{"t": 0.55, "ease": "linear", "to": "down_front"},
		{"t": 0.63, "ease": "out", "hips": Vector3(0.0, -0.82, 0.5)},
		{"t": 0.85, "to": "down_front"},
	]},
}

## Seconds a man knocked down takes to get up ("<set>_rise") when the move plays at its own speed.
const RISE := 1.53

## Controls that travel on a curve through their keys (the rest go straight from key to key).
const CURVED := ["grip", "hand_l", "hips"]

static var _solver: PoseRig
static var _tracks := {}
static var _made := {}


static func names() -> Array:
	return MOVES.keys() + _gaits().keys()


## A move by name: one keyed by hand (MOVES) or a gait made from its set's stance.
static func move_of(move: String) -> Dictionary:
	return MOVES[move] if MOVES.has(move) else _gaits().get(move, {})


static func _gaits() -> Dictionary:
	if _made.is_empty():
		for set_name: String in GAIT_SETS:
			for gait: String in GAITS:
				_made["%s_%s" % [set_name, gait]] = _gait(str(GAIT_SETS[set_name].get(gait, set_name)), GAITS[gait])
			for fall: String in FALLS:
				_made["%s_%s" % [set_name, fall]] = (FALLS[fall] as Dictionary).merged({"stance": set_name})
			if set_name != "ease":   # nobody at ease is knocked down; "ease_rise" is a captive getting off his knees
				_made["%s_rise" % set_name] = _rise(set_name)
		_made["spear_advance"] = (MOVES.pole_advance as Dictionary).merged({"stance": "spear"}, true)
		_made["ease_stand"] = {"stance": "ease", "length": 3.0, "loop": true, "keys": [
			{"t": 0.0}, {"t": 1.5, "hips": Vector3(0.0, -0.026, 0.004), "chest_turn": Vector3(4, 0, 0)}, {"t": 3.0, "back": true}]}
	return _made


## Getting up after being knocked onto his back ("<set>_fall_back" laid him there, weapon still
## in his right hand): he sits up off his left hand, gets his feet under him, and comes up through
## a crouch into his stance, the left hand going back to the weapon last.
static func _rise(set_name: String) -> Dictionary:
	var up := stance(set_name)
	var held := float(up.off_hand) != 0.0
	return {"stance": "down_back", "length": RISE, "ends": set_name, "keys": [
		{"t": 0.0},
		{"t": 0.42, "ease": "out",
			"hips": Vector3(0.0, -0.7, -0.42), "hips_turn": Vector3(-30, -6, 0), "chest_turn": Vector3(26, 0, 0), "head_turn": Vector3(10, 6, 0),
			"foot_l": Vector3(0.18, 0.0, 0.14), "heel_l": 0.0, "foot_r": Vector3(-0.2, 0.0, 0.02), "heel_r": 0.0,
			"grip": Vector3(-0.42, 0.34, -0.2), "point": Vector3(0.2, 0.25, 0.9), "elbow_r": Vector3(-0.8, 0.0, -0.5),
			"hand_l": Vector3(0.38, 0.1, -0.62), "roll_l": 0.0, "elbow_l": Vector3(0.6, 0.2, -0.7)},
		{"t": 0.86, "ease": "inout",
			"hips": Vector3(0.0, -0.42, -0.08), "hips_turn": Vector3(30, -12, 0), "chest_turn": Vector3(24, 4, 0), "head_turn": Vector3(-22, 10, 0),
			"foot_l": Vector3(0.16, 0.0, 0.2), "foot_r": Vector3(-0.19, 0.0, -0.14), "heel_r": 24.0,
			"grip": (up.grip as Vector3) + Vector3(0.0, -0.32, 0.08), "point": up.point, "elbow_r": up.elbow_r,
			"hand_l": Vector3(0.3, 0.5, 0.26), "roll_l": 60.0, "elbow_l": Vector3(0.7, -0.4, -0.5)},
		{"t": 1.25, "ease": "inout",
			"hips": (up.hips as Vector3) + Vector3(0.0, -0.07, 0.0), "hips_turn": up.hips_turn, "chest_turn": up.chest_turn, "head_turn": up.head_turn,
			"foot_l": up.foot_l, "foot_r": up.foot_r, "toe_l": up.toe_l, "toe_r": up.toe_r, "heel_r": 0.0,
			"grip": up.grip, "point": up.point,
			"hand_l": ((up.grip as Vector3) + Vector3(0.14, 0.0, 0.12)) if held else (up.hand_l as Vector3), "roll_l": up.roll_l, "elbow_l": up.elbow_l,
			"off_hand": 0.0},
		{"t": RISE, "to": set_name},
	]}


## A gait as a looping move in a stance: each foot is on the ground for half the cycle, carried
## back under him as he goes, then lifted and swung through; the hips ride over the planted foot
## and the chest turns a little against them. The arms keep the stance, weapon and all, unless the
## hands are free to swing.
static func _gait(stance_name: String, g: Dictionary) -> Dictionary:
	var start := stance(stance_name)
	var way := Vector3((g.way as Vector2).x, 0.0, (g.way as Vector2).y)
	var ahead := way.z > 0.0
	var sideways := absf(way.x) > 0.0
	var feet := {"l": Vector3(0.19 if sideways else 0.12, 0.0, 0.06 if sideways else 0.03), "r": Vector3(-0.19 if sideways else -0.13, 0.0, -0.06 if sideways else 0.0)}
	var hips_turn := (start.hips_turn as Vector3) * Vector3(1.0, 1.0 - float(g.square), 1.0)
	var free := float(start.off_hand) == 0.0 and float(g.swing) > 0.0 and stance_name.begins_with("ease")
	var keys: Array = []
	for i in 9:
		var p := (i % 8) / 8.0
		var key := {"t": float(g.time) * i / 8.0, "ease": "linear"}
		for side: String in ["l", "r"]:
			var q := fposmod(p + (0.0 if side == "l" else 0.5), 1.0)
			var along := 0.0
			var up := 0.0
			var heel := 0.0
			if q < 0.5:   # planted, and carried back under him
				var u := q / 0.5
				along = float(g.step) * (0.5 - u)
				heel = 20.0 * maxf(0.0, (u - 0.7) / 0.3) if ahead else 0.0
			else:   # lifted and swung through
				var u := (q - 0.5) / 0.5
				along = float(g.step) * (u * u * (3.0 - 2.0 * u) - 0.5)
				up = float(g.lift) * sin(PI * u)
				heel = (20.0 * (1.0 - u) - 12.0 * u * u) if ahead else 6.0 * sin(PI * u)
			key["foot_" + side] = (feet[side] as Vector3) + way * along + Vector3(0.0, up, 0.0)
			key["heel_" + side] = heel
			key["toe_" + side] = minf(float(start["toe_" + side]), 24.0 if sideways else 12.0)
		var swing := sin(TAU * p)
		key["hips"] = (start.hips as Vector3) + Vector3(0.012 * swing, float(g.sink) - 0.25 * float(g.lift) * (0.5 + 0.5 * cos(2.0 * TAU * p)), 0.0)
		key["hips_turn"] = hips_turn + Vector3(float(g.lean) * 0.4, 4.0 * swing * way.z, 0.0)
		key["chest_turn"] = (start.chest_turn as Vector3) + Vector3(float(g.lean) * 0.6, -5.0 * swing * way.z, 0.0)
		if free:   # the right hand goes forward with the left foot
			key["grip"] = (start.grip as Vector3) + Vector3(0.0, 0.03 * absf(swing), float(g.swing) * swing)
			key["hand_l"] = (start.hand_l as Vector3) + Vector3(0.0, 0.03 * absf(swing), -float(g.swing) * swing)
		keys.append(key)
	return {"stance": stance_name, "length": float(g.time), "loop": true, "stride": 2.0 * float(g.step), "pace": 2.0 * float(g.step) / float(g.time), "keys": keys}


## Metres a second a gait carries him when its clip plays at its own speed.
static func pace(move: String) -> float:
	return float(move_of(move).get("pace", 1.0))


static func length(move: String) -> float:
	return float(move_of(move).length)


## When a blow's wind-up tops out, in seconds into the move: its last key before the blow begins.
static func top_of(move: String) -> float:
	var m := move_of(move)
	var top := 0.0
	for key: Dictionary in m.keys:
		if float(key.t) <= float(m.strike[0]) - 0.05:
			top = maxf(top, float(key.t))
	return top


## When a blow lands, in seconds into the move: the middle of the time it can (Raider).
static func lands_at(move: String) -> float:
	var m := move_of(move)
	return (float(m.strike[0]) + float(m.strike[1])) * 0.5


## Degrees the weapon swings through from the top of a blow's wind-up to where it lands. A blow
## wound up through a wide arc is seen coming (SwingTell).
static func swung_through(move: String) -> float:
	var top := (controls_at(move, top_of(move)).point as Vector3).normalized()
	var landing := (controls_at(move, lands_at(move)).point as Vector3).normalized()
	return rad_to_deg(top.angle_to(landing))


## A stance's controls, every one filled in.
static func stance(stance_name: String) -> Dictionary:
	var s: Dictionary = STANCES[stance_name]
	var base: Dictionary = stance(s.from) if s.has("from") else PoseRig.DEFAULTS
	var out := base.merged(s, true)
	out.erase("from")
	return out


## The times of the move's keys.
static func key_times(move: String) -> Array[float]:
	var out: Array[float] = []
	for key: Dictionary in move_of(move)["keys"]:
		out.append(float(key.t))
	return out


## The pose at each of the move's keys: PoseRig controls, and "t".
static func full_keys(move: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in key_times(move):
		var pose := controls_at(move, t)
		pose["t"] = t
		out.append(pose)
	return out


## PoseRig controls at a time in the move.
static func controls_at(move: String, t: float) -> Dictionary:
	var out := {"edge_free": 0.0}
	var tracks := _tracks_of(move)
	for control: String in tracks:
		out[control] = _along(tracks[control], t, control in CURVED)
	return out


## The worst angle, in degrees, between the way the true edge faces and the way the blade is
## travelling while the move's blow can land: 0 is a clean cut, 90 strikes with the flat. A thrust
## travels along its blade and has no edge to lead, so it reports 0.
static func edge_off(move: String) -> float:
	var m: Dictionary = move_of(move)
	if not m.has("strike") or m.get("thrust", false):
		return 0.0
	var rig := _rig()
	var hand := rig.bone("hand_r")
	var worst := 0.0
	var t := float(m.strike[0])
	while t < float(m.strike[1]):
		var now := rig.solve(controls_at(move, t))[hand]
		var soon := rig.solve(controls_at(move, t + 1.0 / FPS))[hand]
		var blade := now.basis * PoseRig.SEAT.y
		var reach := PoseRig.SEAT_AT + PoseRig.SEAT.y * 0.5   # half a metre up the blade, in the hand
		var travel := soon * reach - now * reach
		travel -= blade * travel.dot(blade)
		if travel.length() > 0.005:
			worst = maxf(worst, rad_to_deg(travel.angle_to(now.basis * PoseRig.SEAT.x)))
		t += 1.0 / FPS
	return worst

static func eased(u: float, how: String) -> float:
	match how:
		"linear":
			return u
		"in":
			return u * u
		"out":
			return 1.0 - (1.0 - u) * (1.0 - u)
	return u * u * (3.0 - 2.0 * u)


## Each control's own keys through the move, as [t, value, ease], the edge settled at every key
## where the wrist is easiest (PoseRig.eased_edge).
static func _tracks_of(move: String) -> Dictionary:
	if _tracks.has(move):
		return _tracks[move]
	var m: Dictionary = move_of(move)
	var start := stance(m.stance)
	var tracks := {}
	for control: String in PoseRig.DEFAULTS:
		tracks[control] = [[0.0, start[control], "inout"]]
	for key: Dictionary in m["keys"]:
		var named: Dictionary = key
		if key.get("back", false):
			named = start
		elif key.has("to"):
			named = stance(key.to)
		for control: String in PoseRig.DEFAULTS:
			if not named.has(control):
				continue
			if float(key.t) > 0.0:
				(tracks[control] as Array).append([float(key.t), named[control], str(key.get("ease", "inout"))])
			else:
				tracks[control][0][1] = named[control]
	var settled := []
	var carried := Vector3.ZERO   # the edge a cut landed with, kept through its follow-through: the blade does not spin in the hand
	var keeps := bool(m.get("keep_edge", false))   # a thrust: the edge stays as the stance holds it, from first to last
	for t in key_times(move):
		var pose := {}
		for control: String in tracks:
			pose[control] = _along(tracks[control], t, control in CURVED)
		if _leads(m, t):
			var travel := _blade_at(tracks, t + 0.5 / FPS) - _blade_at(tracks, t - 0.5 / FPS)
			if travel.length() > 0.001:
				pose["edge"] = travel
				pose["edge_free"] = PoseRig.EDGE_GIVE
		elif carried != Vector3.ZERO and (keeps or not _returns(m, t)):
			pose["edge"] = carried
			pose["edge_free"] = PoseRig.EDGE_GIVE
		var edge := _rig().eased_edge(pose)
		carried = edge if (keeps or _leads(m, t) or (carried != Vector3.ZERO and not _returns(m, t))) else Vector3.ZERO
		settled.append([t, edge, "inout"])
	tracks["edge"] = settled
	tracks.erase("edge_free")
	_tracks[move] = tracks
	return tracks


## Whether the key at a time goes back to a stance.
static func _returns(m: Dictionary, t: float) -> bool:
	for key: Dictionary in m["keys"]:
		if is_equal_approx(float(key.t), t):
			return bool(key.get("back", false)) or key.has("to")
	return false


static func _leads(m: Dictionary, t: float) -> bool:
	for key: Dictionary in m["keys"]:
		if is_equal_approx(float(key.t), t):
			return bool(key.get("lead", false))
	return false


## A point half a metre up the blade at a time, from the grip and the point asked for.
static func _blade_at(tracks: Dictionary, t: float) -> Vector3:
	var grip: Vector3 = _along(tracks["grip"], t, true)
	var point: Vector3 = _along(tracks["point"], t, false)
	return grip + point.normalized() * 0.5


## A control's value at a time, between the two of its own keys the time falls between.
static func _along(track: Array, t: float, curved: bool) -> Variant:
	var i := 0
	while i < track.size() - 2 and t >= float(track[i + 1][0]):
		i += 1
	var a: Array = track[i]
	var b: Array = track[mini(i + 1, track.size() - 1)]
	var span := float(b[0]) - float(a[0])
	var u := eased(clampf((t - float(a[0])) / span, 0.0, 1.0) if span > 0.0 else 0.0, str(b[2]))
	if a[1] is float:
		return lerpf(a[1], b[1], u)
	if curved:
		var before: Array = track[maxi(i - 1, 0)]
		var after: Array = track[mini(i + 2, track.size() - 1)]
		return (a[1] as Vector3).cubic_interpolate(b[1], before[1], after[1], u)
	return (a[1] as Vector3).lerp(b[1], u)


static func _rig() -> PoseRig:
	if _solver == null:
		_solver = PoseRig.new()
	return _solver
