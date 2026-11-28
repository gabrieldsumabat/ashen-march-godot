extends RefCounted
## Two styles after the user's two low-poly knight pictures, for the raider and the knight.
##   cloth: layered cloth and leather over the faceted undersuit (a long robe split up the front
##          over a pale under-robe, a leather mantle with the hood bunched behind, straps, belt,
##          pouch, scabbard, laced bracers, a bucket helm with breathing holes).
##   plate: heroic grey plate (angular stacked shoulder plates with a rust underside, a ridged
##          breastplate over a segmented belly, chunky black gauntlets, plated legs) with a bearded
##          face under a raised barred visor.
## Both reuse the faceted undersuit and head of lowpoly_body.gd.

const PolyBody := preload("res://lab/raider_look/poly_body.gd")
const LowPoly := preload("res://lab/raider_look/lowpoly_body.gd")
const CarvedBody := preload("res://lab/raider_look/carved_body.gd")
const STYLE := {"limb": 6, "body": 8, "round": 8, "flat": true, "grain": false, "detail": false,
	"girth": 1.0, "chest": 1.0, "head": 1.0, "hand": 1.0, "foot": 1.0}

const OUTFITS := {
	"cloth:knight": {
		"colours": {"under": Color(0.24, 0.26, 0.32), "robe": Color(0.3, 0.4, 0.78), "robe_light": Color(0.84, 0.77, 0.62),
			"mantle": Color(0.47, 0.31, 0.2), "metal": Color(0.62, 0.64, 0.68), "leather": Color(0.36, 0.23, 0.14),
			"strap": Color(0.43, 0.28, 0.17), "glove": Color(0.78, 0.6, 0.47), "boot": Color(0.4, 0.25, 0.15),
			"skin": Color(0.87, 0.68, 0.56), "beard": Color(0.36, 0.22, 0.12), "dark": Color(0.05, 0.05, 0.06),
			"buckle": Color(0.82, 0.82, 0.78)},
		"helm": "bucket", "robe_to": 0.13, "bulk": 1.1,
	},
	"cloth:raider": {
		"colours": {"under": Color(0.3, 0.27, 0.23), "robe": Color(0.56, 0.42, 0.24), "robe_light": Color(0.7, 0.63, 0.48),
			"mantle": Color(0.27, 0.33, 0.23), "metal": Color(0.58, 0.6, 0.64), "leather": Color(0.34, 0.22, 0.14),
			"strap": Color(0.4, 0.26, 0.16), "glove": Color(0.4, 0.27, 0.17), "boot": Color(0.33, 0.21, 0.13),
			"skin": Color(0.87, 0.68, 0.56), "beard": Color(0.48, 0.3, 0.15), "dark": Color(0.06, 0.05, 0.05),
			"buckle": Color(0.75, 0.62, 0.3)},
		"helm": "hood", "robe_to": 0.5, "bulk": 1.1,
	},
	"plate:knight": {
		"colours": {"under": Color(0.17, 0.17, 0.19), "metal": Color(0.44, 0.45, 0.47), "metal_dark": Color(0.31, 0.31, 0.33),
			"trim": Color(0.72, 0.38, 0.17), "leather": Color(0.38, 0.27, 0.21), "glove": Color(0.11, 0.11, 0.12),
			"boot": Color(0.3, 0.21, 0.16), "skin": Color(0.88, 0.7, 0.58), "beard": Color(0.42, 0.26, 0.15),
			"dark": Color(0.05, 0.05, 0.06), "buckle": Color(0.78, 0.78, 0.76), "cloth": Color(0.3, 0.3, 0.32)},
		"helm": "open", "legs": "metal", "bulk": 1.3, "hands": 1.42,
	},
	"plate:raider": {
		"colours": {"under": Color(0.24, 0.2, 0.18), "metal": Color(0.48, 0.36, 0.26), "metal_dark": Color(0.36, 0.25, 0.18),
			"trim": Color(0.62, 0.16, 0.12), "leather": Color(0.3, 0.2, 0.14), "glove": Color(0.16, 0.12, 0.1),
			"boot": Color(0.28, 0.19, 0.12), "skin": Color(0.88, 0.7, 0.58), "beard": Color(0.55, 0.33, 0.15),
			"dark": Color(0.06, 0.05, 0.05), "buckle": Color(0.75, 0.62, 0.3), "cloth": Color(0.3, 0.27, 0.22)},
		"helm": "open", "legs": "", "bulk": 1.22, "hands": 1.3,
	},
}


## 'changes' overrides the outfit (colours merge; "head", "bulk", "hands" size it; "carved_head"
## swaps the faceted head for the carved block head, wearing "carved_helm").
static func dress(skel: Skeleton3D, style: String, outfit: String, changes := {}) -> MeshInstance3D:
	var o: Dictionary = PolyBody.merged(OUTFITS[style + ":" + outfit], changes)
	var m = PolyBody.Mesher.new(skel, STYLE, o, false)
	LowPoly._under(m, o)
	if o.get("carved_head", false):
		var carved := o.duplicate()
		carved["helm"] = o.get("carved_helm", "nasal")
		CarvedBody._head(m, carved)
		CarvedBody._helm(m, carved)
	else:
		LowPoly._head(m, o)
	if style == "cloth":
		_cloth(m, o)
	else:
		_plate(m, o)
	return m.build()


# --- cloth -----------------------------------------------------------------------------------------

static func _cloth(m, o: Dictionary) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s1: Vector3 = m.at("spine_01")
	var s2: Vector3 = m.at("spine_02")
	var s3: Vector3 = m.at("spine_03")
	var nk: Vector3 = m.at("neck_01")
	var f := Vector3(0, 0, 0.022)
	m.tube("robe", [Vector3(0, 1.0, pel.z + 0.025), s1 + f, s2 + f, s3 + f, Vector3(0, 1.43, s3.z + 0.012), Vector3(0, 1.5, nk.z + 0.03)],
		[Vector2(0.178, 0.122), Vector2(0.168, 0.115), Vector2(0.172, 0.118), Vector2(0.188, 0.122), Vector2(0.192, 0.115), Vector2(0.1, 0.085)],
		[m.w([["pelvis", 1]]), m.w([["spine_01", 1]]), m.w([["spine_02", 1]]), m.w([["spine_03", 1]]), m.w([["spine_03", 1]]), m.w([["spine_03", 0.6], ["neck_01", 0.4]])],
		8, false, false)
	var bottom: float = o.robe_to
	for side in ["l", "r"]:
		_robe_half(m, side, bottom, pel)
	var inner := func(p: Vector3, k: int, n: int) -> Array:
		var down := float(k) / float(n - 1)
		var left := clampf(0.5 + p.x / 0.1, 0.0, 1.0)
		return m.w([["pelvis", 1.0 - 0.38 * down], ["thigh_l", 0.38 * down * left], ["thigh_r", 0.38 * down * (1.0 - left)]])
	m.tube("robe_light", [Vector3(0, 0.96, pel.z + 0.03), Vector3(0, bottom + 0.06, pel.z + 0.05)], [Vector2(0.15, 0.11), Vector2(0.16, 0.13)], inner, 8, false, false)
	_mantle(m, o, nk)
	if o.get("straps", true):
		_straps(m, s3, pel)
	for side in ["l", "r"]:
		var la: Vector3 = m.at("lowerarm_" + side)
		var hn: Vector3 = m.at("hand_" + side)
		var lower: Array = m.w([["lowerarm_" + side, 1]])
		m.tube("leather", [la.lerp(hn, 0.3), la.lerp(hn, 0.88)], [Vector2(0.054, 0.056), Vector2(0.05, 0.052)], [lower, lower], 6, false, false)
		for t in [0.42, 0.56, 0.7]:
			m.box("dark", la.lerp(hn, t) + Vector3(0, 0.0, 0.054), Vector3(0.022, 0.003, 0.003), lower, Basis(Vector3.BACK, 0.6))
			m.box("dark", la.lerp(hn, t) + Vector3(0, 0.0, 0.054), Vector3(0.022, 0.003, 0.003), lower, Basis(Vector3.BACK, -0.6))
		var ft: Vector3 = m.at("foot_" + side)
		m.tube("strap", [ft + Vector3(0, 0.11, -0.01), ft + Vector3(0, 0.135, -0.01)], [Vector2(0.064, 0.07), Vector2(0.064, 0.07)],
			[m.w([["calf_" + side, 1]]), m.w([["calf_" + side, 1]])], 6, false, false)
	match o.get("helm", ""):
		"bucket":
			_bucket_helm(m)
		"hood":
			_hood(m, o)


## One side of the robe, from the waist to the hem, open at the front (the slit) and overlapping the
## other side at the back; it swings with its thigh. The hem is cut into points.
static func _robe_half(m, side: String, bottom: float, pel: Vector3) -> void:
	var sign := 1.0 if side == "l" else -1.0
	var gap := 0.05
	var a0: float = PI * 0.5 - gap if side == "l" else PI * 0.5 + gap
	var a1: float = -PI * 0.5 - 0.2 if side == "l" else PI * 1.5 + 0.2
	var sides := 6
	var ys := [1.04, 0.92, lerpf(0.92, bottom, 0.35), lerpf(0.92, bottom, 0.7), bottom]
	var rings := []
	for i in ys.size():
		var t := float(i) / float(ys.size() - 1)
		var r := Vector2(0.182, 0.13).lerp(Vector2(0.26, 0.2), t)
		var ring := []
		for j in sides + 1:
			var a := a0 + (a1 - a0) * float(j) / float(sides)
			var y: float = ys[i] - (0.04 if i == ys.size() - 1 and j % 2 == 1 else 0.0)
			ring.append(Vector3(cos(a) * r.x, y, pel.z + 0.03 + sin(a) * r.y))
		rings.append(ring)
	var hold := func(p: Vector3) -> Array:
		var down := clampf((1.04 - p.y) / (1.04 - bottom), 0.0, 1.0)
		return m.w([["pelvis", 1.0 - 0.42 * down], ["thigh_" + side, 0.42 * down]])
	for i in ys.size() - 1:
		var inside := Vector3(sign * 0.02, (ys[i] + ys[i + 1]) * 0.5, pel.z + 0.03)
		for j in sides:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][j + 1]
			var c: Vector3 = rings[i + 1][j]
			var d: Vector3 = rings[i + 1][j + 1]
			var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]
			m.tri("robe", [a, b, c], [hold.call(a), hold.call(b), hold.call(c)], uv, inside)
			m.tri("robe", [b, d, c], [hold.call(b), hold.call(d), hold.call(c)], uv, inside)


## A leather mantle over the shoulders with a cut hem, and the hood bunched behind the neck.
static func _mantle(m, o: Dictionary, nk: Vector3) -> void:
	var hem := func(p: Vector3) -> Vector3:
		if p.y > 0.25:
			p.y += 0.035 * sin(atan2(p.z, p.x) * 6.0)
		return p
	m.lathe("mantle", Vector3(0, 1.545, nk.z + 0.02), Vector3.DOWN, [Vector2(0.085, 0.0), Vector2(0.19, 0.06), Vector2(0.255, 0.14), Vector2(0.285, 0.25), Vector2(0.29, 0.3)],
		9, m.w([["spine_03", 0.75], ["neck_01", 0.25]]), Vector2(1.0, 0.8), Vector2(0.0, TAU), hem)
	if o.get("helm", "") != "hood":
		m.lathe("mantle", Vector3(0, 1.5, nk.z - 0.07), Vector3(0, 0.6, -0.8).normalized(), [Vector2(0.1, 0.0), Vector2(0.11, 0.06), Vector2(0.07, 0.12), Vector2(0.0, 0.14)],
			7, m.w([["spine_03", 0.5], ["neck_01", 0.5]]), Vector2(1.2, 0.7))
	for s in [-1.0, 1.0]:
		m.box("buckle", Vector3(s * 0.055, 1.46, nk.z + 0.2), Vector3(0.012, 0.012, 0.006), m.w([["spine_03", 1]]))


static func _straps(m, s3: Vector3, pel: Vector3) -> void:
	var chest: Array = m.w([["spine_03", 0.6], ["spine_02", 0.4]])
	for face in [1.0, -1.0]:
		m.box("strap", Vector3(0.0, 1.22, s3.z + 0.012 + face * 0.126), Vector3(0.022, 0.24, 0.008), chest, Basis(Vector3.BACK, 0.62 * face))
	m.box("buckle", Vector3(0.025, 1.27, s3.z + 0.145), Vector3(0.018, 0.018, 0.006), chest, Basis(Vector3.BACK, 0.62))
	var waist: Array = m.w([["pelvis", 0.6], ["spine_01", 0.4]])
	m.tube("leather", [Vector3(0, 1.035, pel.z + 0.025), Vector3(0, 0.995, pel.z + 0.025)], [Vector2(0.19, 0.135), Vector2(0.19, 0.135)], [waist, waist], 8, false, false)
	m.box("buckle", Vector3(0, 1.015, pel.z + 0.025 + 0.14), Vector3(0.024, 0.022, 0.007), waist)
	m.box("leather", Vector3(0.1, 0.95, pel.z + 0.17), Vector3(0.04, 0.05, 0.022), m.w([["pelvis", 1]]))        # pouch
	m.box("strap", Vector3(0.1, 0.99, pel.z + 0.19), Vector3(0.042, 0.016, 0.01), m.w([["pelvis", 1]]))
	m.box("leather", Vector3(0.21, 0.66, pel.z - 0.02), Vector3(0.022, 0.38, 0.03), m.w([["pelvis", 0.7], ["thigh_l", 0.3]]), Basis(Vector3.BACK, -0.18) * Basis(Vector3.RIGHT, 0.3))   # scabbard
	m.box("metal", Vector3(0.208, 0.3, pel.z - 0.13), Vector3(0.026, 0.03, 0.034), m.w([["pelvis", 0.7], ["thigh_l", 0.3]]), Basis(Vector3.BACK, -0.18) * Basis(Vector3.RIGHT, 0.3))


## A bucket helm: eight flat sides, a jutting brow over the eye slit, a ridge down the face and rows
## of breathing holes.
static func _bucket_helm(m) -> void:
	var base: Vector3 = m.at("Head") + Vector3(0, -0.055, 0.02)
	var head: Array = m.w([["Head", 1]])
	m.lathe("metal", base, Vector3.UP, [Vector2(0.112, 0.0), Vector2(0.12, 0.12), Vector2(0.118, 0.24), Vector2(0.1, 0.29), Vector2(0.045, 0.315), Vector2(0.0, 0.32)],
		8, head, Vector2(1.0, 1.08))
	m.box("metal", base + Vector3(0, 0.188, 0.124), Vector3(0.104, 0.012, 0.012), head)
	m.box("dark", base + Vector3(0, 0.165, 0.127), Vector3(0.09, 0.011, 0.008), head)
	m.box("metal", base + Vector3(0, 0.08, 0.131), Vector3(0.012, 0.075, 0.008), head)
	for i in 4:
		for j in 3:
			for s in [-1.0, 1.0]:
				m.box("dark", base + Vector3(s * (0.03 + i * 0.016), 0.04 + j * 0.022, 0.128), Vector3(0.004, 0.004, 0.006), head)


static func _hood(m, o: Dictionary) -> void:
	var base: Vector3 = m.at("Head") + Vector3(0, -0.055, 0.0)
	var head: Array = m.w([["Head", 1]])
	m.lathe("mantle", base, Vector3.UP, [Vector2(0.13, -0.02), Vector2(0.124, 0.08), Vector2(0.118, 0.17), Vector2(0.11, 0.235)],
		8, head, Vector2(1.0, 1.15), Vector2(PI * 0.5 + 0.9, PI * 0.5 + TAU - 0.9))
	m.lathe("mantle", base, Vector3.UP, [Vector2(0.11, 0.235), Vector2(0.095, 0.28), Vector2(0.05, 0.315), Vector2(0.0, 0.325)], 8, head, Vector2(1.0, 1.15))
	m.lathe("robe_light", base + Vector3(0, 0.235, 0.0), Vector3.UP, [Vector2(0.116, -0.012), Vector2(0.116, 0.008)], 8, head, Vector2(1.0, 1.16),
		Vector2(PI * 0.5 - 0.9, PI * 0.5 + 0.9))


# --- plate -----------------------------------------------------------------------------------------

static func _plate(m, o: Dictionary) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s3: Vector3 = m.at("spine_03")
	var keel := func(p: Vector3) -> Vector3:
		if p.z > 0.0:
			p.z += 0.04 * (1.0 - clampf(absf(p.x) / 0.21, 0.0, 1.0)) * clampf(p.y / 0.22, 0.3, 1.0)
		return p
	var k: float = o.get("bulk", 1.0)
	var tk := 1.0 + (k - 1.0) * 0.55   # the torso grows less than the limbs; its plates stay just outside the undersuit
	var hk: float = o.get("hands", 1.0)
	var chest: Array = m.w([["spine_02", 0.3], ["spine_03", 0.7]])
	m.lathe("metal", Vector3(0, 1.12, s3.z + 0.02), Vector3.UP, m.scaled([Vector2(0.18, 0.0), Vector2(0.2, 0.12), Vector2(0.215, 0.22), Vector2(0.2, 0.3), Vector2(0.115, 0.37)], 1.0).map(func(p): return Vector2(p.x * tk, p.y)),
		6, chest, Vector2(1.0, 0.7), Vector2(0.0, TAU), keel)
	m.lathe("trim", Vector3(0, 1.12, s3.z + 0.02), Vector3.UP, [Vector2(0.182 * tk, -0.014), Vector2(0.182 * tk, 0.012)], 6, m.w([["spine_02", 1]]), Vector2(1.0, 0.72))
	var rings := [[1.085, 0.186, "metal_dark"], [1.045, 0.19, "metal"], [1.0, 0.196, "metal_dark"]]
	for r in rings:
		var w: Array = m.w([["spine_01", 0.6], ["pelvis", 0.4]]) if r[0] > 1.05 else m.w([["pelvis", 1]])
		var rr: float = r[1] * tk
		m.tube(r[2], [Vector3(0, r[0] + 0.024, pel.z + 0.025), Vector3(0, r[0] - 0.02, pel.z + 0.025)], [Vector2(rr - 0.008, rr * 0.72 - 0.006), Vector2(rr, rr * 0.72)],
			[w, w], 6, false, false)
	var belt: Array = m.w([["pelvis", 1]])
	m.tube("leather", [Vector3(0, 0.975, pel.z + 0.025), Vector3(0, 0.945, pel.z + 0.025)], [Vector2(0.2, 0.145) * tk, Vector2(0.2, 0.145) * tk], [belt, belt], 6, false, false)
	m.box("buckle", Vector3(0, 0.96, pel.z + 0.025 + 0.15 * tk), Vector3(0.03, 0.022, 0.008), belt)
	for side in ["l", "r"]:
		var sign := 1.0 if side == "l" else -1.0
		for j in 2:
			m.box("metal" if j == 0 else "trim", Vector3(sign * 0.1 * tk, 0.885 - j * 0.065, pel.z + 0.15 * tk + j * 0.006), Vector3(0.085 * tk, 0.034, 0.012),
				m.w([["thigh_" + side, 0.55], ["pelvis", 0.45]]), Basis(Vector3.RIGHT, -0.12) * Basis(Vector3.BACK, sign * 0.12))
		_pauldron(m, side, k)
		_gauntlet(m, side, k, hk)
	LowPoly._leg_kit(m, o, "l")
	LowPoly._leg_kit(m, o, "r")


## Angular shoulder plates: a five-sided shell rising to a flared ridge, its underside rust, and two
## lames below it down the arm.
static func _pauldron(m, side: String, bulk: float) -> void:
	var sign := 1.0 if side == "l" else -1.0
	var ua: Vector3 = m.at("upperarm_" + side)
	var la: Vector3 = m.at("lowerarm_" + side)
	var hold: Array = m.w([["upperarm_" + side, 0.8], ["clavicle_" + side, 0.2]])
	var axis := Vector3(sign, 0.55, 0.0).normalized()
	var at := ua + Vector3(-sign * 0.025, 0.035, 0.0)
	m.lathe("metal", at, axis, [Vector2(0.185, -0.05), Vector2(0.172, 0.035), Vector2(0.12, 0.1), Vector2(0.0, 0.13)], 5, hold, Vector2(1.0, 1.08))
	m.lathe("trim", at - axis * 0.01, axis, [Vector2(0.172, -0.05), Vector2(0.16, 0.03), Vector2(0.11, 0.092)], 5, hold, Vector2(1.0, 1.08))
	m.box("metal", ua + Vector3(sign * 0.035, 0.15, 0.0), Vector3(0.13, 0.018, 0.115), hold, Basis(Vector3.BACK, sign * 0.5))       # flared ridge
	for k in 2:
		var c: Vector3 = ua.lerp(la, 0.26 + k * 0.18)
		m.tube("metal" if k == 0 else "trim", [c - Vector3(sign * 0.034, 0, 0), c + Vector3(sign * 0.034, 0, 0)],
			[Vector2(0.082 - k * 0.008, 0.086 - k * 0.008) * bulk, Vector2(0.076 - k * 0.008, 0.08 - k * 0.008) * bulk], [m.w([["upperarm_" + side, 1]]), m.w([["upperarm_" + side, 1]])], 5, false, false)
	m.lathe("metal", la + Vector3(0, 0.0, -0.042), Vector3(0, 0, -1), [Vector2(0.055, 0.0), Vector2(0.047, 0.022), Vector2(0.0, 0.05)], 5,
		m.w([["upperarm_" + side, 0.5], ["lowerarm_" + side, 0.5]]))


## A chunky black gauntlet with a flared plate cuff over a plate vambrace.
static func _gauntlet(m, side: String, bulk: float, hk: float) -> void:
	var la: Vector3 = m.at("lowerarm_" + side)
	var hn: Vector3 = m.at("hand_" + side)
	var d: Vector3 = (m.at("middle_01_" + side) - hn).normalized()
	var lower: Array = m.w([["lowerarm_" + side, 1]])
	var hand: Array = m.w([["hand_" + side, 1]])
	m.tube("metal", [la.lerp(hn, 0.12), la.lerp(hn, 0.8)], [Vector2(0.056, 0.058) * bulk, Vector2(0.048, 0.05) * bulk], [lower, lower], 6, false, false)
	m.lathe("metal_dark", hn - d * 0.05, d, [Vector2(0.05, 0.0) * bulk, Vector2(0.06 * bulk, 0.04)], 6, m.w([["lowerarm_" + side, 0.3], ["hand_" + side, 0.7]]))
