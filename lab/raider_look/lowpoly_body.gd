extends RefCounted
## Faceted low-poly people, after the user's two low-poly knight references: realistic proportions,
## few sides, flat shading, and every piece of kit its own shell laid over a dark undersuit (a
## breastplate with a ridge, hoops and tassets below it, stacked shoulder plates with a coloured
## underside, vambraces, knee plates, greaves, boots), so plate, cloth, leather and trim read as
## separate pieces instead of blending. Built on our skeleton like poly_body.gd.

const PolyBody := preload("res://lab/raider_look/poly_body.gd")
const CarvedBody := preload("res://lab/raider_look/carved_body.gd")
const STYLE := {"limb": 6, "body": 8, "round": 8, "flat": true, "grain": false, "detail": false,
	"girth": 1.0, "chest": 1.0, "head": 1.0, "hand": 1.0, "foot": 1.0}

const OUTFITS := {
	"knight": {
		"colours": {"under": Color(0.27, 0.27, 0.3), "metal": Color(0.62, 0.64, 0.68), "trim": Color(0.74, 0.4, 0.17),
			"leather": Color(0.38, 0.25, 0.16), "glove": Color(0.17, 0.16, 0.16), "boot": Color(0.33, 0.22, 0.15),
			"skin": Color(0.87, 0.68, 0.56), "beard": Color(0.36, 0.22, 0.12), "dark": Color(0.05, 0.05, 0.06),
			"buckle": Color(0.78, 0.78, 0.74), "cloth": Color(0.6, 0.12, 0.1)},
		"helm": "great", "breastplate": "metal", "pauldrons": "metal", "vambraces": "metal", "legs": "metal", "tassets": true,
	},
	"raider": {
		"colours": {"under": Color(0.33, 0.28, 0.23), "metal": Color(0.58, 0.6, 0.64), "trim": Color(0.62, 0.15, 0.12),
			"leather": Color(0.45, 0.29, 0.18), "glove": Color(0.24, 0.17, 0.12), "boot": Color(0.3, 0.2, 0.13),
			"skin": Color(0.87, 0.68, 0.56), "beard": Color(0.5, 0.31, 0.15), "dark": Color(0.06, 0.05, 0.05),
			"buckle": Color(0.75, 0.62, 0.3), "cloth": Color(0.62, 0.56, 0.44)},
		"helm": "open", "breastplate": "leather", "pauldrons": "leather", "vambraces": "leather", "legs": "", "skirt": true,
	},
}


static func dress(skel: Skeleton3D, outfit: String, outline := false, smooth := false) -> MeshInstance3D:
	var o: Dictionary = OUTFITS[outfit]
	var style := STYLE.duplicate()
	style["flat"] = not smooth
	var m = PolyBody.Mesher.new(skel, style, o, false)
	_under(m, o)
	_head(m, o)
	_torso_kit(m, o)
	for side in ["l", "r"]:
		_arm_kit(m, o, side)
		_leg_kit(m, o, side)
	var mi: MeshInstance3D = m.build()
	if outline:
		var sh := Shader.new()
		sh.code = CarvedBody.OUTLINE
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mi.material_overlay = mat
	return mi


## The dark undersuit: torso, arms and legs as few-sided tubes, gloved fists, boots.
static func _under(m, o: Dictionary) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s1: Vector3 = m.at("spine_01")
	var s2: Vector3 = m.at("spine_02")
	var s3: Vector3 = m.at("spine_03")
	var nk: Vector3 = m.at("neck_01")
	var hd: Vector3 = m.at("Head")
	var f := Vector3(0, 0, 0.02)
	var k: float = o.get("bulk", 1.0)
	var hk: float = o.get("hands", 1.0)
	m.tube("under", [Vector3(0, 0.87, pel.z + 0.01), pel + f, s1 + f, s2 + f, s3 + f, Vector3(0, 1.42, s3.z + 0.01), Vector3(0, 1.48, nk.z + 0.03), Vector3(0, 1.52, nk.z + 0.02)],
		_bulk([Vector2(0.14, 0.1), Vector2(0.16, 0.105), Vector2(0.15, 0.1), Vector2(0.155, 0.105), Vector2(0.17, 0.11), Vector2(0.18, 0.105), Vector2(0.15, 0.09), Vector2(0.065, 0.06)], 1.0 + (k - 1.0) * 0.5),
		[m.w([["pelvis", 1]]), m.w([["pelvis", 1]]), m.w([["spine_01", 1]]), m.w([["spine_02", 1]]), m.w([["spine_03", 1]]), m.w([["spine_03", 1]]),
			m.w([["spine_03", 0.7], ["neck_01", 0.3]]), m.w([["neck_01", 1]])], 8, true, false)
	m.tube("skin", [nk + Vector3(0, -0.01, 0.01), hd + Vector3(0, 0.03, 0.015)], [Vector2(0.052, 0.055), Vector2(0.048, 0.05)],
		[m.w([["neck_01", 1]]), m.w([["Head", 1]])], 6, false, false)
	for side in ["l", "r"]:
		var sign := 1.0 if side == "l" else -1.0
		var ua: Vector3 = m.at("upperarm_" + side)
		var la: Vector3 = m.at("lowerarm_" + side)
		var hn: Vector3 = m.at("hand_" + side)
		m.tube("under", [ua + Vector3(-sign * 0.06, -0.005, 0.03), ua, la, hn], _bulk([Vector2(0.062, 0.062), Vector2(0.058, 0.058), Vector2(0.045, 0.047), Vector2(0.035, 0.037)], k),
			[m.w([["upperarm_" + side, 0.7], ["clavicle_" + side, 0.3]]), m.w([["upperarm_" + side, 1]]), m.w([["upperarm_" + side, 0.5], ["lowerarm_" + side, 0.5]]),
				m.w([["lowerarm_" + side, 0.5], ["hand_" + side, 0.5]])], 6, false, false)
		var d: Vector3 = (m.at("middle_01_" + side) - hn).normalized()
		var hand: Array = m.w([["hand_" + side, 1]])
		fist(m, side, hk, "glove")
		var th: Vector3 = m.at("thigh_" + side)
		var ca: Vector3 = m.at("calf_" + side)
		var ft: Vector3 = m.at("foot_" + side)
		var ball: Vector3 = m.at("ball_" + side)
		m.tube("under", [th + Vector3(0, 0.03, 0.012), ca + Vector3(0, 0, 0.008), ft + Vector3(0, 0.05, 0.0)], _bulk([Vector2(0.085, 0.09), Vector2(0.055, 0.058), Vector2(0.044, 0.048)], k),
			[m.w([["thigh_" + side, 0.7], ["pelvis", 0.3]]), m.w([["thigh_" + side, 0.5], ["calf_" + side, 0.5]]), m.w([["calf_" + side, 0.6], ["foot_" + side, 0.4]])], 6, false, false)
		m.tube("boot", [ft + Vector3(0, 0.0, -0.01), ft + Vector3(0, 0.16, -0.01)], [Vector2(0.055, 0.06), Vector2(0.06, 0.066)],
			[m.w([["foot_" + side, 0.6], ["calf_" + side, 0.4]]), m.w([["calf_" + side, 1]])], 6, false, false)
		m.box("boot", Vector3(ft.x, 0.045, ft.z + 0.0), Vector3(0.05, 0.045, 0.07), m.w([["foot_" + side, 1]]))
		m.wedge("boot", Vector3(ft.x, 0.075, ball.z - 0.02), Vector3(ft.x, 0.012, ball.z + 0.1), Vector3(ft.x - 0.05, 0.0, ball.z - 0.02), Vector3(ft.x + 0.05, 0.0, ball.z - 0.02),
			m.w([["ball_" + side, 1]]))


## A faceted head (eight sides, the jaw narrowed, the face flat), a wedge nose, brow, eye slits and
## a faceted beard; then the helm.
static func _head(m, o: Dictionary) -> void:
	var s: float = o.get("head", 1.0)   # head and helm size (a big helm reads heroic)
	var base: Vector3 = m.at("Head") + Vector3(0, -0.015, 0.02)
	var head: Array = m.w([["Head", 1]])
	var at := func(x: float, y: float, z: float) -> Vector3:
		return base + Vector3(x, y, z) * s
	var shape := func(p: Vector3) -> Vector3:
		if p.y < 0.09 * s:
			p.x *= lerpf(0.72, 1.0, clampf(p.y / (0.09 * s), 0.0, 1.0))
		if p.z > 0.062 * s:
			p.z = 0.062 * s + (p.z - 0.062 * s) * 0.5
		return p
	m.lathe("skin", base, Vector3.UP, m.scaled([Vector2(0.04, 0.0), Vector2(0.075, 0.035), Vector2(0.088, 0.09), Vector2(0.09, 0.14), Vector2(0.078, 0.2),
		Vector2(0.04, 0.24), Vector2(0.0, 0.25)], s), 8, head, Vector2(0.95, 1.12), Vector2(0.0, TAU), shape)
	if o.get("helm", "") == "great":
		if not o.get("own_helm", false):
			_great_helm(m, base, head, s)
		return
	var f := 0.085
	m.wedge("skin", at.call(0, 0.14, f - 0.004), at.call(0, 0.095, f + 0.034), at.call(-0.021, 0.09, f + 0.002), at.call(0.021, 0.09, f + 0.002), head)
	for sd in [-1.0, 1.0]:
		m.box("beard", at.call(sd * 0.034, 0.148, f + 0.004), Vector3(0.024, 0.008, 0.01) * s, head, Basis(Vector3.BACK, -sd * 0.18))   # brows
		m.box("dark", at.call(sd * 0.034, 0.126, f - 0.004), Vector3(0.017, 0.006, 0.006) * s, head)                                 # eyes
	if o.get("beard", true):
		m.lathe("beard", at.call(0, -0.028, 0.0), Vector3.UP, m.scaled([Vector2(0.045, 0.0), Vector2(0.075, 0.025), Vector2(0.09, 0.06), Vector2(0.09, 0.085)], s),
			8, head, Vector2(0.98, 1.16), Vector2(PI * 0.5 - 1.35, PI * 0.5 + 1.35), shape)
		m.wedge("beard", at.call(0, 0.092, f + 0.012), at.call(0, 0.07, f + 0.02), at.call(-0.045, 0.06, f + 0.0), at.call(0.045, 0.06, f + 0.0), head)   # moustache
	if o.get("helm", "") == "open":
		_open_helm(m, base, head, s)


## An open helm: a faceted skull with a brow band, a raised barred visor and cheek plates framing
## the face.
static func _open_helm(m, base: Vector3, head: Array, s := 1.0) -> void:
	var rim := base + Vector3(0, 0.15, 0) * s
	m.lathe("metal", rim, Vector3.UP, m.scaled([Vector2(0.1, -0.005), Vector2(0.104, 0.04), Vector2(0.09, 0.09), Vector2(0.055, 0.125), Vector2(0.0, 0.14)], s), 8, head, Vector2(1.0, 1.12))
	m.lathe("trim", rim, Vector3.UP, m.scaled([Vector2(0.108, -0.012), Vector2(0.108, 0.016)], s), 8, head, Vector2(1.0, 1.12))
	for sd in [-1.0, 1.0]:
		m.box("metal", base + Vector3(sd * 0.098, 0.075, 0.035) * s, Vector3(0.012, 0.085, 0.06) * s, head, Basis(Vector3.UP, sd * 0.35))       # cheek plates
	var visor := base + Vector3(0, 0.2, 0.105) * s
	m.box("metal", visor, Vector3(0.085, 0.04, 0.012) * s, head, Basis(Vector3.RIGHT, -0.35))
	for i in 5:
		m.box("dark", visor + Vector3(-0.05 + i * 0.025, -0.004, 0.012) * s, Vector3(0.004, 0.026, 0.004) * s, head, Basis(Vector3.RIGHT, -0.35))


static func _great_helm(m, base: Vector3, head: Array, s := 1.0) -> void:
	var b := base + Vector3(0, -0.04, 0) * s
	m.lathe("metal", b, Vector3.UP, m.scaled([Vector2(0.108, 0.0), Vector2(0.115, 0.12), Vector2(0.113, 0.23), Vector2(0.09, 0.28), Vector2(0.0, 0.295)], s), 8, head, Vector2(1.0, 1.1))
	m.lathe("trim", b, Vector3.UP, m.scaled([Vector2(0.117, -0.004), Vector2(0.117, 0.022)], s), 8, head, Vector2(1.0, 1.1))
	m.box("dark", b + Vector3(0, 0.165, 0.125) * s, Vector3(0.085, 0.01, 0.012) * s, head)
	m.box("trim", b + Vector3(0, 0.1, 0.127) * s, Vector3(0.012, 0.075, 0.008) * s, head)
	for i in 3:
		for j in 3:
			m.box("dark", b + Vector3(0.035 + i * 0.018, 0.06 + j * 0.02, 0.124) * s, Vector3(0.005, 0.005, 0.006) * s, head)


static func _torso_kit(m, o: Dictionary) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s3: Vector3 = m.at("spine_03")
	var plate: String = o.get("breastplate", "")
	if plate != "":
		var keel := func(p: Vector3) -> Vector3:
			if p.z > 0.0:
				p.z += 0.035 * (1.0 - clampf(absf(p.x) / 0.2, 0.0, 1.0)) * clampf(p.y / 0.25, 0.3, 1.0)
			return p
		m.lathe(plate, Vector3(0, 1.06, s3.z + 0.02), Vector3.UP, [Vector2(0.17, 0.0), Vector2(0.176, 0.1), Vector2(0.196, 0.22), Vector2(0.2, 0.3),
			Vector2(0.168, 0.38), Vector2(0.1, 0.42)], 8, m.w([["spine_02", 0.35], ["spine_03", 0.65]]), Vector2(1.0, 0.72), Vector2(0.0, TAU), keel)
		m.lathe("trim", Vector3(0, 1.06, s3.z + 0.02), Vector3.UP, [Vector2(0.176, -0.012), Vector2(0.176, 0.016)], 8, m.w([["spine_02", 0.6], ["spine_01", 0.4]]), Vector2(1.0, 0.75))
		if plate == "leather":
			for y in [1.16, 1.24, 1.32]:
				for x in [-0.1, -0.05, 0.0, 0.05, 0.1]:
					m.box("buckle", Vector3(x, y, s3.z + 0.02 + 0.2 * 0.72 * 0.98 + 0.035 * (1.0 - absf(x) / 0.2) * 0.9), Vector3(0.006, 0.006, 0.005), m.w([["spine_03", 0.7], ["spine_02", 0.3]]))   # rivets
	var hoops := [[1.025, 0.19, 0.138, "metal" if plate == "metal" else "leather"], [0.985, 0.195, 0.142, "trim" if plate == "metal" else "leather"]]
	for h in hoops:
		m.tube(h[3], [Vector3(0, h[0] + 0.022, pel.z + 0.025), Vector3(0, h[0] - 0.022, pel.z + 0.025)], [Vector2(h[1] - 0.01, h[2] - 0.008), Vector2(h[1], h[2])],
			[m.w([["pelvis", 0.6], ["spine_01", 0.4]]), m.w([["pelvis", 1]])], 8, false, false)
	m.tube("leather", [Vector3(0, 1.075, pel.z + 0.025), Vector3(0, 1.045, pel.z + 0.025)], [Vector2(0.182, 0.13), Vector2(0.182, 0.13)],
		[m.w([["spine_01", 0.6], ["pelvis", 0.4]]), m.w([["pelvis", 0.6], ["spine_01", 0.4]])], 8, false, false)
	m.box("buckle", Vector3(0, 1.06, pel.z + 0.025 + 0.135), Vector3(0.026, 0.024, 0.008), m.w([["pelvis", 0.5], ["spine_01", 0.5]]))
	if o.get("tassets", false):
		for side in ["l", "r"]:
			var sign := 1.0 if side == "l" else -1.0
			for k in 2:
				m.box("metal" if k == 0 else "trim", Vector3(sign * 0.095, 0.915 - k * 0.07, pel.z + 0.14 + k * 0.006), Vector3(0.08, 0.036, 0.01),
					m.w([["thigh_" + side, 0.55], ["pelvis", 0.45]]), Basis(Vector3.RIGHT, -0.12))
	if o.get("skirt", false):
		var hips := func(p: Vector3, k: int, n: int) -> Array:
			var down := float(k) / float(n - 1)
			var left := clampf(0.5 + p.x / 0.14, 0.0, 1.0)
			return m.w([["pelvis", 1.0 - 0.75 * down], ["thigh_l", 0.75 * down * left], ["thigh_r", 0.75 * down * (1.0 - left)]])
		m.tube("cloth", [Vector3(0, 0.97, pel.z + 0.025), Vector3(0, 0.86, pel.z + 0.03), Vector3(0, 0.74, pel.z + 0.035)],
			[Vector2(0.185, 0.132), Vector2(0.2, 0.145), Vector2(0.215, 0.158)], hips, 8, false, false)


static func _arm_kit(m, o: Dictionary, side: String) -> void:
	var sign := 1.0 if side == "l" else -1.0
	var ua: Vector3 = m.at("upperarm_" + side)
	var la: Vector3 = m.at("lowerarm_" + side)
	var hn: Vector3 = m.at("hand_" + side)
	var shoulder: Array = m.w([["upperarm_" + side, 0.8], ["clavicle_" + side, 0.2]])
	var pk: String = o.get("pauldrons", "")
	if pk != "":
		var axis := Vector3(sign, 0.45, 0.0).normalized()
		var at := ua + Vector3(-sign * 0.02, 0.025, 0.0)
		m.lathe(pk, at, axis, [Vector2(0.118, -0.03), Vector2(0.112, 0.02), Vector2(0.08, 0.065), Vector2(0.0, 0.082)], 7, shoulder)
		m.lathe("trim", at - axis * 0.006, axis, [Vector2(0.11, -0.03), Vector2(0.104, 0.018), Vector2(0.072, 0.06)], 7, shoulder)      # the coloured underside
		for k in 2:
			var c: Vector3 = ua.lerp(la, 0.22 + k * 0.17)
			m.tube(pk if k == 0 else "trim", [c - Vector3(sign * 0.032, 0, 0), c + Vector3(sign * 0.032, 0, 0)], [Vector2(0.074 - k * 0.006, 0.076 - k * 0.006), Vector2(0.07 - k * 0.006, 0.072 - k * 0.006)],
				[m.w([["upperarm_" + side, 1]]), m.w([["upperarm_" + side, 1]])], 7, false, false)                               # lames down the arm
	var vk: String = o.get("vambraces", "")
	if vk != "":
		var lower: Array = m.w([["lowerarm_" + side, 1]])
		m.tube(vk, [la.lerp(hn, 0.15), la.lerp(hn, 0.85)], [Vector2(0.054, 0.056), Vector2(0.046, 0.048)], [lower, lower], 6, false, false)
		m.tube("trim", [la.lerp(hn, 0.85), la.lerp(hn, 0.95)], [Vector2(0.05, 0.052), Vector2(0.058, 0.06)], [lower, m.w([["lowerarm_" + side, 0.5], ["hand_" + side, 0.5]])], 6, false, false)
		m.lathe(vk, la + Vector3(0, 0.0, -0.04), Vector3(0, 0, -1), [Vector2(0.05, 0.0), Vector2(0.044, 0.02), Vector2(0.0, 0.045)], 5,
			m.w([["upperarm_" + side, 0.5], ["lowerarm_" + side, 0.5]]))                                                        # couter


static func _leg_kit(m, o: Dictionary, side: String) -> void:
	var th: Vector3 = m.at("thigh_" + side)
	var ca: Vector3 = m.at("calf_" + side)
	var ft: Vector3 = m.at("foot_" + side)
	var thigh: Array = m.w([["thigh_" + side, 1]])
	var k: float = o.get("bulk", 1.0)
	var calf: Array = m.w([["calf_" + side, 1]])
	var knee: Array = m.w([["thigh_" + side, 0.5], ["calf_" + side, 0.5]])
	if o.get("legs", "") == "metal":
		m.tube("metal", [th.lerp(ca, 0.25) + Vector3(0, 0, 0.015), th.lerp(ca, 0.85) + Vector3(0, 0, 0.012)], _bulk([Vector2(0.082, 0.088), Vector2(0.062, 0.068)], k), [thigh, thigh], 6, false, false)
		m.tube("metal", [ca.lerp(ft, 0.12), ca.lerp(ft, 0.78)], _bulk([Vector2(0.062, 0.07), Vector2(0.052, 0.058)], k), [calf, calf], 6, false, false)
	m.lathe("metal" if o.get("legs", "") == "metal" else "leather", ca + Vector3(0, 0.005, 0.05 * k), Vector3.BACK, _bulk([Vector2(0.066, 0.0), Vector2(0.058, 0.025), Vector2(0.0, 0.05)], k), 5, knee)   # knee
	m.box("trim", ca + Vector3(0, -0.055, 0.058), Vector3(0.05, 0.01, 0.012), knee)


## Ring sizes made thicker or thinner (an outfit's "bulk": heroic proportions are thicker).
static func _bulk(radii: Array, k: float) -> Array:
	var out := []
	for r in radii:
		out.append(r * k)
	return out


## A closed fist round the weapon's grip, built in the hand bone's own axes (fingers along its y,
## the palm toward its x on the left hand and -x on the right), as solid low-poly masses: the back
## of the hand, a knuckle bar over the grip with a bump per finger, the fingers down the front in
## four blocks, the fingertips tucked under, and a thick thumb over the index finger. 'k' sizes it
## about the grip, so the grip stays in the fist; the game seats the grip 8 cm along the hand,
## the blade across the knuckles (Raider._arm).
const GRIP := Vector3(0.0, 0.08, 0.0)
const FINGER_Z := [0.031, 0.0095, -0.012, -0.0335]        # index, middle, ring, pinky
const CURL_RADIUS := 0.03


static func fist(m, side: String, k: float, key: String) -> void:
	var bone: int = m.skel.find_bone("hand_" + side)
	var g: Transform3D = m.skel.get_bone_global_rest(bone)
	var turn := g.basis.orthonormalized()
	var hold: Array = m.w([["hand_" + side, 1]])
	var palm := Vector3(1, 0, 0) if side == "l" else Vector3(-1, 0, 0)
	var back := -palm
	var up := Vector3(0, 1, 0)
	var across := Vector3(0, 0, 1)
	var put := func(at: Vector3, half: Vector3, axes: Basis, bevel := 0.006) -> void:
		CarvedBody.block(m, key, g * (GRIP + (at - GRIP) * k), half * k, hold, bevel * k, turn * axes)
	var round_grip := func(degrees: float, radius: float, z: float) -> Array:
		var a := deg_to_rad(degrees)
		var r := back * cos(a) + up * sin(a)
		var t := -back * sin(a) + up * cos(a)
		return [Vector3(0, GRIP.y, z) + r * radius, Basis(r, t, across)]
	put.call(back * 0.008 + Vector3(0, 0.036, -0.001), Vector3(0.028, 0.04, 0.048), Basis.IDENTITY, 0.008)   # back of the hand and palm
	var bar: Array = round_grip.call(88.0, CURL_RADIUS, -0.001)
	put.call(bar[0], Vector3(0.014, 0.025, 0.047), bar[1], 0.007)                                           # knuckle bar over the grip
	for i in 4:
		var z: float = FINGER_Z[i]
		var short := 0.85 if i == 3 else 1.0
		var bump: Array = round_grip.call(58.0, CURL_RADIUS + 0.011, z)
		put.call(bump[0], Vector3(0.0075, 0.0115, 0.0095 * short), bump[1], 0.004)                          # knuckle
		var front: Array = round_grip.call(152.0, CURL_RADIUS, z)
		put.call(front[0], Vector3(0.0125, 0.021 * short, 0.0098 * short), front[1], 0.004)                 # middle of the finger
		var tip: Array = round_grip.call(205.0, CURL_RADIUS - 0.002, z)
		put.call(tip[0], Vector3(0.011, 0.013 * short, 0.0092 * short), tip[1], 0.004)                     # tip, tucked under
	var joints := [palm * 0.02 + Vector3(0, 0.028, 0.042), palm * 0.044 + Vector3(0, 0.07, 0.047), palm * 0.036 + Vector3(0, 0.094, 0.022)]
	for j in 2:
		var a: Vector3 = joints[j]
		var b: Vector3 = joints[j + 1]
		var t := (b - a).normalized()
		var r := (palm - t * palm.dot(t)).normalized()
		put.call((a + b) * 0.5, Vector3(0.014, a.distance_to(b) * 0.5 + 0.005, 0.015), Basis(r, t, t.cross(r)), 0.005)   # thumb
