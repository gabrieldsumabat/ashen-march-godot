class_name MoveKeys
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
## set's gaits are made from its stance (GAITS, MoveBook._gait), so a man walks holding his weapon as he
## stands with it. They are "<set>_walk", "_run", "_back", "_strafe_l" and "_strafe_r".
## There are four fighting sets: "sword_" (one hand, with or without a shield), "long_" (a sword in
## both hands), "pole_" (a polearm, the left hand up the haft) and "spear_" (a spear in both hands,
## which only thrusts); and "ease_" for people who are not fighting. Every set also has
## "_fall_back" and "_fall_front" (FALLS: dying, or knocked down) and "_rise" (getting up again).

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
