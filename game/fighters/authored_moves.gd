class_name AuthoredMoves
extends RefCounted
## Hand-authored enemy attacks, baked by tools/author_anims.gd into res://assets/anims/authored_lib.res
## (played as "au/<name>").
##
## Each move starts from a base stance (a frame of a baked Mixamo clip) and lists keys:
##   t: seconds
##   pose: bone -> either {"aim": direction} pointing the bone that way around the body, or a
##         Vector3 of degrees about the character's own axes added to the stance
##         (x: positive tips forward, y: positive turns to the character's left, z: roll).
##   hips: pelvis offset in metres.
## Directions and offsets use the character's axes: x = their left, y = up, z = forward.
## "strike" = [start, end] seconds when the blow is travelling and can land.

const R_OUT := -1.0   # x of the right side (the character's right is -x)

const MOVES := {
	"test_axes": {
		"base": ["mx/idle", 0.5], "strike": [0.0, 0.1], "length": 1.0,
		"keys": [{"t": 0.0, "pose": {"upperarm_r": {"aim": Vector3(0, 0, 1)}, "lowerarm_r": {"aim": Vector3(0, 0, 1)}}, "hips": Vector3(0, 0, 0.3)},
			{"t": 1.0, "pose": {"upperarm_r": {"aim": Vector3(0, 0, 1)}, "lowerarm_r": {"aim": Vector3(0, 0, 1)}}, "hips": Vector3(0, 0, 0.3)}],
	},
	# The raider's heavy: the sword drawn up and back over the right shoulder, chest leaning back,
	# then a falling cut that throws his weight forward.
	"raider_overhead": {
		"base": ["mx/idle", 0.5], "strike": [1.05, 1.25], "length": 2.0,
		"keys": [
			{"t": 0.0, "pose": {}},
			{"t": 0.9, "pose": {
				"spine_01": Vector3(-6, -10, 0), "spine_03": Vector3(-10, -15, 0), "Head": Vector3(8, 10, 0),
				"upperarm_r": {"aim": Vector3(-0.35, 0.9, -0.25)}, "lowerarm_r": {"aim": Vector3(0.15, 0.3, -1.0)}, "hand_r": {"blade": Vector3(0.1, 0.1, -1.0)},
				"upperarm_l": {"aim": Vector3(0.4, -0.2, 0.8)}, "lowerarm_l": {"aim": Vector3(0.1, 0.2, 1.0)}},
				"hips": Vector3(0, -0.03, -0.08)},
			{"t": 1.05, "pose": {
				"spine_01": Vector3(4, -5, 0), "spine_03": Vector3(8, -5, 0),
				"upperarm_r": {"aim": Vector3(-0.25, 0.75, 0.6)}, "lowerarm_r": {"aim": Vector3(-0.05, 0.6, 0.8)}, "hand_r": {"blade": Vector3(0.0, 1.0, 0.3)},
				"upperarm_l": {"aim": Vector3(0.35, -0.5, 0.6)}},
				"hips": Vector3(0, -0.06, 0.12)},
			{"t": 1.25, "pose": {
				"spine_01": Vector3(14, 5, 0), "spine_03": Vector3(22, 8, 0), "Head": Vector3(-10, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.15, 0.0, 1.0)}, "lowerarm_r": {"aim": Vector3(0.0, -0.45, 0.9)}, "hand_r": {"blade": Vector3(0.0, -0.2, 1.0)},
				"upperarm_l": {"aim": Vector3(0.4, -0.8, 0.2)}},
				"hips": Vector3(0, -0.12, 0.28)},
			{"t": 1.45, "pose": {
				"spine_01": Vector3(12, 8, 0), "spine_03": Vector3(18, 10, 0),
				"upperarm_r": {"aim": Vector3(-0.15, -0.5, 0.85)}, "lowerarm_r": {"aim": Vector3(0.05, -0.85, 0.5)}, "hand_r": {"blade": Vector3(0.0, -0.85, 0.5)},
				"upperarm_l": {"aim": Vector3(0.4, -0.85, 0.1)}},
				"hips": Vector3(0, -0.1, 0.28)},
			{"t": 2.0, "pose": {}},
		],
	},
	# The raider's light: a diagonal cut from high right to low left, the shoulders turning through it.
	"raider_cut": {
		"base": ["mx/idle", 0.5], "strike": [0.72, 0.9], "length": 1.5,
		"keys": [
			{"t": 0.0, "pose": {}},
			{"t": 0.62, "pose": {
				"spine_01": Vector3(0, -15, 0), "spine_03": Vector3(-4, -30, 0),
				"upperarm_r": {"aim": Vector3(-0.85, 0.45, 0.1)}, "lowerarm_r": {"aim": Vector3(-0.3, 0.9, -0.2)}, "hand_r": {"blade": Vector3(-0.4, 0.8, -0.4)},
				"upperarm_l": {"aim": Vector3(0.3, -0.3, 0.9)}},
				"hips": Vector3(0, -0.02, -0.05)},
			{"t": 0.81, "pose": {
				"spine_01": Vector3(4, 0, 0), "spine_03": Vector3(6, 5, 0),
				"upperarm_r": {"aim": Vector3(-0.35, 0.3, 0.9)}, "lowerarm_r": {"aim": Vector3(0.1, 0.25, 1.0)}, "hand_r": {"blade": Vector3(0.25, 0.2, 1.0)},
				"upperarm_l": {"aim": Vector3(0.4, -0.6, 0.6)}},
				"hips": Vector3(0, -0.05, 0.18)},
			{"t": 0.95, "pose": {
				"spine_01": Vector3(5, 15, 0), "spine_03": Vector3(10, 30, 0),
				"upperarm_r": {"aim": Vector3(0.45, -0.3, 0.85)}, "lowerarm_r": {"aim": Vector3(0.85, -0.45, 0.3)}, "hand_r": {"blade": Vector3(0.8, -0.55, 0.1)},
				"upperarm_l": {"aim": Vector3(0.5, -0.8, 0.1)}},
				"hips": Vector3(0, -0.06, 0.22)},
			{"t": 1.5, "pose": {}},
		],
	},
	# A thrall's chop: wild, both hands up over the head, the whole body thrown down into it.
	"thrall_chop": {
		"base": ["mx/axe_idle", 0.4], "strike": [1.02, 1.2], "length": 1.9,
		"keys": [
			{"t": 0.0, "pose": {}},
			{"t": 0.85, "pose": {
				"spine_01": Vector3(-12, 0, 0), "spine_03": Vector3(-16, -5, 0), "Head": Vector3(12, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.2, 1.0, -0.25)}, "lowerarm_r": {"aim": Vector3(0.05, 0.4, -1.0)}, "hand_r": {"blade": Vector3(0.0, 0.1, -1.0)},
				"upperarm_l": {"aim": Vector3(0.2, 1.0, -0.25)}, "lowerarm_l": {"aim": Vector3(-0.05, 0.4, -1.0)}},
				"hips": Vector3(0, 0.0, -0.1)},
			{"t": 1.1, "pose": {
				"spine_01": Vector3(18, 0, 0), "spine_03": Vector3(26, 0, 0), "Head": Vector3(-10, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.1, 0.2, 1.0)}, "lowerarm_r": {"aim": Vector3(0.0, -0.3, 1.0)}, "hand_r": {"blade": Vector3(0.0, 0.3, 1.0)},
				"upperarm_l": {"aim": Vector3(0.1, 0.2, 1.0)}, "lowerarm_l": {"aim": Vector3(0.0, -0.3, 1.0)}},
				"hips": Vector3(0, -0.1, 0.25)},
			{"t": 1.3, "pose": {
				"spine_01": Vector3(24, 0, 0), "spine_03": Vector3(32, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.1, -0.7, 0.7)}, "lowerarm_r": {"aim": Vector3(0.0, -0.95, 0.3)}, "hand_r": {"blade": Vector3(0.0, -0.8, 0.6)},
				"upperarm_l": {"aim": Vector3(0.1, -0.7, 0.7)}, "lowerarm_l": {"aim": Vector3(0.0, -0.95, 0.3)}},
				"hips": Vector3(0, -0.15, 0.3)},
			{"t": 1.9, "pose": {}},
		],
	},
	# A thrall's swipe: a flat backhand from left to right at belly height.
	"thrall_swipe": {
		"base": ["mx/axe_idle", 0.4], "strike": [0.78, 0.95], "length": 1.5,
		"keys": [
			{"t": 0.0, "pose": {}},
			{"t": 0.66, "pose": {
				"spine_01": Vector3(0, 15, 0), "spine_03": Vector3(0, 35, 0),
				"upperarm_r": {"aim": Vector3(0.6, 0.0, 0.7)}, "lowerarm_r": {"aim": Vector3(0.95, 0.1, -0.2)}, "hand_r": {"blade": Vector3(0.95, 0.1, -0.3)}},
				"hips": Vector3(0, -0.03, -0.05)},
			{"t": 0.87, "pose": {
				"spine_01": Vector3(4, 0, 0), "spine_03": Vector3(4, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.15, -0.1, 1.0)}, "lowerarm_r": {"aim": Vector3(-0.2, -0.05, 1.0)}, "hand_r": {"blade": Vector3(0.0, 0.0, 1.0)}},
				"hips": Vector3(0, -0.05, 0.2)},
			{"t": 1.0, "pose": {
				"spine_01": Vector3(2, -15, 0), "spine_03": Vector3(4, -35, 0),
				"upperarm_r": {"aim": Vector3(-0.9, -0.1, 0.4)}, "lowerarm_r": {"aim": Vector3(-0.85, -0.1, -0.4)}, "hand_r": {"blade": Vector3(-1.0, 0.0, -0.2)}},
				"hips": Vector3(0, -0.05, 0.22)},
			{"t": 1.5, "pose": {}},
		],
	},
	# The halberdier's heavy: both hands draw the polearm up and back over the head, then it
	# comes down like a falling tree.
	"halberd_overhead": {
		"base": ["mx/idle", 0.5], "strike": [1.1, 1.35], "length": 2.1,
		"keys": [
			{"t": 0.0, "pose": {}},
			{"t": 0.95, "pose": {
				"spine_01": Vector3(-6, 0, 0), "spine_03": Vector3(-12, -5, 0), "Head": Vector3(10, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.3, 1.0, -0.2)}, "lowerarm_r": {"aim": Vector3(0.05, 0.5, -0.9)}, "hand_r": {"blade": Vector3(0.0, 0.35, -1.0)},
				"upperarm_l": {"aim": Vector3(0.3, 1.0, -0.1)}, "lowerarm_l": {"aim": Vector3(-0.05, 0.5, -0.9)}},
				"hips": Vector3(0, -0.02, -0.1)},
			{"t": 1.15, "pose": {
				"spine_01": Vector3(6, 0, 0), "spine_03": Vector3(8, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.2, 0.5, 0.85)}, "lowerarm_r": {"aim": Vector3(0.0, 0.2, 1.0)}, "hand_r": {"blade": Vector3(0.0, 0.6, 0.8)},
				"upperarm_l": {"aim": Vector3(0.2, 0.45, 0.85)}, "lowerarm_l": {"aim": Vector3(0.0, 0.15, 1.0)}},
				"hips": Vector3(0, -0.06, 0.15)},
			{"t": 1.32, "pose": {
				"spine_01": Vector3(16, 0, 0), "spine_03": Vector3(24, 0, 0), "Head": Vector3(-8, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.15, -0.25, 1.0)}, "lowerarm_r": {"aim": Vector3(0.0, -0.5, 0.85)}, "hand_r": {"blade": Vector3(0.0, -0.45, 0.9)},
				"upperarm_l": {"aim": Vector3(0.15, -0.3, 1.0)}, "lowerarm_l": {"aim": Vector3(0.0, -0.55, 0.8)}},
				"hips": Vector3(0, -0.12, 0.28)},
			{"t": 1.55, "pose": {
				"spine_01": Vector3(14, 0, 0), "spine_03": Vector3(20, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.15, -0.6, 0.8)}, "lowerarm_r": {"aim": Vector3(0.0, -0.8, 0.55)}, "hand_r": {"blade": Vector3(0.0, -0.8, 0.6)},
				"upperarm_l": {"aim": Vector3(0.15, -0.6, 0.8)}, "lowerarm_l": {"aim": Vector3(0.0, -0.8, 0.55)}},
				"hips": Vector3(0, -0.1, 0.28)},
			{"t": 2.1, "pose": {}},
		],
	},
	# The halberdier's light: a wide turning sweep, right to left, that covers a broad arc.
	"halberd_sweep": {
		"base": ["mx/idle", 0.5], "strike": [0.8, 1.02], "length": 1.6,
		"keys": [
			{"t": 0.0, "pose": {}},
			{"t": 0.7, "pose": {
				"spine_01": Vector3(0, -20, 0), "spine_03": Vector3(0, -40, 0),
				"upperarm_r": {"aim": Vector3(-0.9, 0.2, 0.15)}, "lowerarm_r": {"aim": Vector3(-0.8, 0.15, -0.5)}, "hand_r": {"blade": Vector3(-1.0, 0.1, -0.4)},
				"upperarm_l": {"aim": Vector3(-0.3, 0.0, 0.85)}, "lowerarm_l": {"aim": Vector3(-0.9, 0.1, 0.2)}},
				"hips": Vector3(0, -0.04, -0.05)},
			{"t": 0.9, "pose": {
				"spine_01": Vector3(4, 0, 0), "spine_03": Vector3(5, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.2, 0.0, 1.0)}, "lowerarm_r": {"aim": Vector3(0.0, 0.0, 1.0)}, "hand_r": {"blade": Vector3(0.1, 0.05, 1.0)},
				"upperarm_l": {"aim": Vector3(0.15, -0.1, 1.0)}, "lowerarm_l": {"aim": Vector3(0.0, 0.0, 1.0)}},
				"hips": Vector3(0, -0.06, 0.15)},
			{"t": 1.08, "pose": {
				"spine_01": Vector3(4, 20, 0), "spine_03": Vector3(6, 40, 0),
				"upperarm_r": {"aim": Vector3(0.65, -0.1, 0.7)}, "lowerarm_r": {"aim": Vector3(0.95, 0.0, 0.15)}, "hand_r": {"blade": Vector3(1.0, 0.0, 0.2)},
				"upperarm_l": {"aim": Vector3(0.8, -0.2, 0.4)}, "lowerarm_l": {"aim": Vector3(0.9, 0.0, -0.2)}},
				"hips": Vector3(0, -0.06, 0.2)},
			{"t": 1.6, "pose": {}},
		],
	},
	# The knight's heavy: the greatsword raised high over the head for a long, terrible beat.
	"knight_overhead": {
		"base": ["mx/idle", 0.5], "strike": [1.4, 1.66], "length": 2.6,
		"keys": [
			{"t": 0.0, "pose": {}},
			{"t": 1.22, "pose": {
				"spine_01": Vector3(-8, 0, 0), "spine_03": Vector3(-14, -6, 0), "Head": Vector3(10, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.25, 1.0, -0.25)}, "lowerarm_r": {"aim": Vector3(0.05, 0.6, -0.8)}, "hand_r": {"blade": Vector3(0.0, 0.2, -1.0)},
				"upperarm_l": {"aim": Vector3(0.25, 1.0, -0.2)}, "lowerarm_l": {"aim": Vector3(-0.05, 0.6, -0.8)}},
				"hips": Vector3(0, -0.02, -0.12)},
			{"t": 1.45, "pose": {
				"spine_01": Vector3(6, 0, 0), "spine_03": Vector3(8, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.2, 0.55, 0.8)}, "lowerarm_r": {"aim": Vector3(0.0, 0.25, 1.0)}, "hand_r": {"blade": Vector3(0.0, 0.7, 0.7)},
				"upperarm_l": {"aim": Vector3(0.2, 0.5, 0.8)}, "lowerarm_l": {"aim": Vector3(0.0, 0.2, 1.0)}},
				"hips": Vector3(0, -0.06, 0.15)},
			{"t": 1.62, "pose": {
				"spine_01": Vector3(18, 0, 0), "spine_03": Vector3(26, 0, 0), "Head": Vector3(-8, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.15, -0.3, 1.0)}, "lowerarm_r": {"aim": Vector3(0.0, -0.55, 0.85)}, "hand_r": {"blade": Vector3(0.0, -0.5, 0.85)},
				"upperarm_l": {"aim": Vector3(0.15, -0.3, 1.0)}, "lowerarm_l": {"aim": Vector3(0.0, -0.55, 0.8)}},
				"hips": Vector3(0, -0.14, 0.3)},
			{"t": 1.9, "pose": {
				"spine_01": Vector3(15, 0, 0), "spine_03": Vector3(22, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.15, -0.7, 0.7)}, "lowerarm_r": {"aim": Vector3(0.0, -0.85, 0.5)}, "hand_r": {"blade": Vector3(0.0, -0.85, 0.5)},
				"upperarm_l": {"aim": Vector3(0.15, -0.7, 0.7)}, "lowerarm_l": {"aim": Vector3(0.0, -0.85, 0.5)}},
				"hips": Vector3(0, -0.12, 0.3)},
			{"t": 2.6, "pose": {}},
		],
	},
	# The knight's light: a huge turning sweep that clears everything in front of him.
	"knight_sweep": {
		"base": ["mx/idle", 0.5], "strike": [1.12, 1.4], "length": 2.2,
		"keys": [
			{"t": 0.0, "pose": {}},
			{"t": 0.98, "pose": {
				"spine_01": Vector3(0, -25, 0), "spine_03": Vector3(0, -55, 0),
				"upperarm_r": {"aim": Vector3(-0.9, 0.3, -0.1)}, "lowerarm_r": {"aim": Vector3(-0.7, 0.3, -0.65)}, "hand_r": {"blade": Vector3(-0.9, 0.25, -0.6)},
				"upperarm_l": {"aim": Vector3(-0.4, 0.1, 0.8)}, "lowerarm_l": {"aim": Vector3(-0.9, 0.2, 0.0)}},
				"hips": Vector3(0, -0.05, -0.08)},
			{"t": 1.24, "pose": {
				"spine_01": Vector3(5, 0, 0), "spine_03": Vector3(6, 0, 0),
				"upperarm_r": {"aim": Vector3(-0.2, 0.05, 1.0)}, "lowerarm_r": {"aim": Vector3(0.0, 0.05, 1.0)}, "hand_r": {"blade": Vector3(0.1, 0.1, 1.0)},
				"upperarm_l": {"aim": Vector3(0.15, -0.05, 1.0)}, "lowerarm_l": {"aim": Vector3(0.0, 0.05, 1.0)}},
				"hips": Vector3(0, -0.08, 0.18)},
			{"t": 1.48, "pose": {
				"spine_01": Vector3(5, 25, 0), "spine_03": Vector3(8, 55, 0),
				"upperarm_r": {"aim": Vector3(0.7, -0.1, 0.65)}, "lowerarm_r": {"aim": Vector3(0.95, 0.0, 0.0)}, "hand_r": {"blade": Vector3(1.0, 0.0, -0.1)},
				"upperarm_l": {"aim": Vector3(0.85, -0.15, 0.4)}, "lowerarm_l": {"aim": Vector3(0.9, 0.0, -0.3)}},
				"hips": Vector3(0, -0.08, 0.22)},
			{"t": 2.2, "pose": {}},
		],
	},
}
