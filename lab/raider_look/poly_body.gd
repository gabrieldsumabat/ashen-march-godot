extends RefCounted
## Procedural low-poly people on our skeleton: one skinned mesh per man, shaped from tubes, lathed
## shells and boxes laid along the skeleton's rest pose and weighted to its bones (blended at the
## joints), so every clip drives it with no rigging step.
## A style sets the sides, the shading, the proportions (girth, chest, head, hands, feet) and
## whether the small pieces and the drawn patterns (quilting, mail, weave) are made; an outfit sets
## the colours and the gear.

const STYLES := {
	"faceted": {"limb": 6, "body": 8, "round": 8, "flat": true, "grain": false, "detail": false,
		"girth": 1.0, "chest": 1.0, "head": 1.0, "hand": 1.0, "foot": 1.0},
	"smooth": {"limb": 10, "body": 14, "round": 16, "flat": false, "grain": true, "detail": false,
		"girth": 1.0, "chest": 1.0, "head": 1.0, "hand": 1.0, "foot": 1.0},
	"detailed": {"limb": 12, "body": 18, "round": 20, "flat": false, "grain": true, "detail": true,
		"girth": 1.0, "chest": 1.0, "head": 1.0, "hand": 1.0, "foot": 1.0},
	"chunky": {"limb": 7, "body": 9, "round": 9, "flat": true, "grain": false, "detail": false,
		"girth": 1.38, "chest": 1.22, "head": 1.34, "hand": 1.6, "foot": 1.35},
	"cartoon": {"limb": 10, "body": 12, "round": 14, "flat": false, "grain": false, "detail": false,
		"girth": 1.45, "chest": 1.25, "head": 1.55, "hand": 1.75, "foot": 1.45},
	"clay": {"limb": 14, "body": 18, "round": 20, "flat": false, "grain": false, "detail": false,
		"girth": 1.18, "chest": 1.1, "head": 1.2, "hand": 1.35, "foot": 1.2},
}

const OUTFITS := {
	"levy": {
		"colours": {"skin": Color(0.78, 0.6, 0.47), "shirt": Color(0.5, 0.42, 0.3), "upper": Color(0.5, 0.42, 0.3),
			"forearm": Color(0.46, 0.38, 0.27), "hand": Color(0.78, 0.6, 0.47), "pants": Color(0.3, 0.25, 0.19),
			"shins": Color(0.55, 0.5, 0.42), "boots": Color(0.22, 0.16, 0.11), "belt": Color(0.2, 0.14, 0.09),
			"hair": Color(0.32, 0.21, 0.12), "hood": Color(0.27, 0.33, 0.2), "dark": Color(0.08, 0.06, 0.05)},
		"skirt": {"key": "shirt", "to": 0.72, "flare": 1.15}, "belt": true, "hood": true, "beard": true,
	},
	"marauder": {
		"colours": {"skin": Color(0.72, 0.55, 0.42), "shirt": Color(0.42, 0.13, 0.1), "upper": Color(0.42, 0.13, 0.1),
			"forearm": Color(0.72, 0.55, 0.42), "hand": Color(0.72, 0.55, 0.42), "pants": Color(0.2, 0.19, 0.18),
			"shins": Color(0.2, 0.19, 0.18), "boots": Color(0.14, 0.11, 0.09), "belt": Color(0.3, 0.22, 0.14),
			"hair": Color(0.12, 0.1, 0.09), "dark": Color(0.08, 0.06, 0.05), "fur": Color(0.36, 0.3, 0.24)},
		"belt": true, "hair": true, "beard": true, "fur": true,
	},
	"raider": {
		"colours": {"skin": Color(0.74, 0.57, 0.45), "shirt": Color(0.62, 0.56, 0.44), "upper": Color(0.62, 0.56, 0.44),
			"forearm": Color(0.3, 0.22, 0.15), "hand": Color(0.3, 0.22, 0.15), "pants": Color(0.24, 0.22, 0.2),
			"shins": Color(0.3, 0.22, 0.15), "boots": Color(0.15, 0.11, 0.08), "belt": Color(0.25, 0.18, 0.11),
			"hair": Color(0.42, 0.27, 0.14), "dark": Color(0.08, 0.06, 0.05), "metal": Color(0.62, 0.63, 0.65),
			"sash": Color(0.5, 0.12, 0.1), "trim": Color(0.42, 0.35, 0.25), "buckle": Color(0.75, 0.62, 0.3),
			"leather": Color(0.33, 0.24, 0.16), "aventail": Color(0.5, 0.5, 0.52), "cuff": Color(0.2, 0.15, 0.1)},
		"patterns": {"shirt": "quilt", "upper": "quilt", "aventail": "mail", "leather": "leather", "forearm": "leather", "shins": "leather"},
		"skirt": {"key": "shirt", "to": 0.76, "flare": 1.1}, "belt": true, "helm": "nasal", "beard": true, "sash": true,
	},
	"knight": {
		"colours": {"skin": Color(0.76, 0.6, 0.48), "shirt": Color(0.45, 0.1, 0.09), "upper": Color(0.55, 0.56, 0.58),
			"forearm": Color(0.55, 0.56, 0.58), "hand": Color(0.62, 0.63, 0.65), "pants": Color(0.55, 0.56, 0.58),
			"shins": Color(0.55, 0.56, 0.58), "boots": Color(0.62, 0.63, 0.65), "belt": Color(0.14, 0.1, 0.08),
			"dark": Color(0.03, 0.03, 0.03), "metal": Color(0.62, 0.63, 0.65), "emblem": Color(0.8, 0.66, 0.25),
			"trim": Color(0.8, 0.66, 0.25), "buckle": Color(0.8, 0.66, 0.25), "aventail": Color(0.5, 0.51, 0.53)},
		"patterns": {"upper": "mail", "forearm": "mail", "pants": "mail", "shins": "mail", "aventail": "mail", "shirt": "cloth"},
		"skirt": {"key": "shirt", "to": 0.56, "flare": 1.3}, "belt": true, "helm": "great", "pauldrons": true, "emblem": true,
	},
}

const ARMOURED := ["metal", "upper", "forearm", "pants", "shins", "boots", "hand"]   # metal when the outfit is armoured
const ALWAYS_METAL := ["metal", "aventail", "buckle"]
const PATTERN_SCALE := {"quilt": Vector3(5, 2.6, 1), "mail": Vector3(2.6, 2.2, 1), "cloth": Vector3(9, 9, 1), "leather": Vector3(2, 2, 1)}


static func dress(skel: Skeleton3D, outfit: String, style: String) -> MeshInstance3D:
	var o: Dictionary = OUTFITS[outfit]
	var m := Mesher.new(skel, STYLES[style], o, outfit == "knight")
	_torso(m, o)
	_head(m, o)
	for side in ["l", "r"]:
		_arm(m, o, side)
		_leg(m, o, side)
	_gear(m, o)
	return m.build()


static func _torso(m: Mesher, o: Dictionary) -> void:
	var pel := m.at("pelvis")
	var s1 := m.at("spine_01")
	var s2 := m.at("spine_02")
	var s3 := m.at("spine_03")
	var nk := m.at("neck_01")
	var f := Vector3(0, 0, 0.02)
	var c: Array = [Vector3(0, 0.87, pel.z + 0.01), pel + f, s1 + f, s2 + f, s3 + f, Vector3(0, 1.41, s3.z + 0.01), Vector3(0, 1.47, nk.z + 0.03), Vector3(0, 1.515, nk.z + 0.02)]
	var r: Array = [Vector2(0.14, 0.1), Vector2(0.165, 0.11), Vector2(0.155, 0.105), Vector2(0.16, 0.11), Vector2(0.18, 0.118), Vector2(0.19, 0.112), Vector2(0.165, 0.095), Vector2(0.07, 0.065)]
	for i in r.size() - 1:
		r[i] = m.body(r[i])
	var w: Array = [m.w([["pelvis", 1]]), m.w([["pelvis", 1]]), m.w([["spine_01", 1]]), m.w([["spine_02", 1]]), m.w([["spine_03", 1]]),
		m.w([["spine_03", 1]]), m.w([["spine_03", 0.7], ["neck_01", 0.3]]), m.w([["neck_01", 1]])]
	m.tube(["pants", "shirt", "shirt", "shirt", "shirt", "shirt", "shirt"], c, r, w, m.style.body, true, false)
	var hd := m.at("Head")
	var g: float = m.style.girth
	m.tube("skin", [nk + Vector3(0, -0.01, 0.01), nk.lerp(hd, 0.5) + Vector3(0, 0, 0.012), hd + Vector3(0, 0.03, 0.015)],
		[Vector2(0.055, 0.057) * g, Vector2(0.05, 0.052) * g, Vector2(0.05, 0.052) * g],
		[m.w([["neck_01", 1]]), m.w([["neck_01", 0.5], ["Head", 0.5]]), m.w([["Head", 1]])], m.style.limb, false, false)


## The head: an egg turned about the vertical, the jaw narrowed and the face flattened when the
## style asks for detail; eyes, nose, brows, beard and hair laid on its front.
static func _head(m: Mesher, o: Dictionary) -> void:
	var s: float = m.style.head
	var base := m.head_base()
	var head := m.w([["Head", 1]])
	var detail: bool = m.style.detail
	var shape := func(p: Vector3) -> Vector3:
		if not detail:
			return p
		var y := p.y / s
		if y < 0.09:
			p.x *= lerpf(0.74, 1.0, clampf(y / 0.09, 0.0, 1.0))
		if p.z > 0.06 * s:
			p.z = 0.06 * s + (p.z - 0.06 * s) * 0.55
		if y < 0.045 and p.z > 0.0:
			p.z += 0.012 * s
		return p
	m.lathe("skin", base, Vector3.UP, m.scaled([Vector2(0.04, 0.0), Vector2(0.072, 0.03), Vector2(0.086, 0.08), Vector2(0.09, 0.13),
		Vector2(0.084, 0.18), Vector2(0.064, 0.215), Vector2(0.034, 0.24), Vector2(0.0, 0.25)], s), m.style.round, head, Vector2(0.95, 1.12), Vector2(0.0, TAU), shape)
	var front := (0.084 if detail else 0.1)
	var at := func(x: float, y: float, z: float) -> Vector3:
		return base + Vector3(x, y, z) * s
	var faced: bool = o.get("helm", "") != "great"
	if faced:
		if detail:
			m.wedge("skin", at.call(0, 0.138, front - 0.004), at.call(0, 0.097, front + 0.032), at.call(-0.019, 0.092, front + 0.004), at.call(0.019, 0.092, front + 0.004), head)
			m.box("skin", at.call(0, 0.146, front + 0.002), Vector3(0.062, 0.009, 0.012) * s, head)       # brow ridge
		else:
			m.box("skin", at.call(0, 0.1, front + 0.005), Vector3(0.012, 0.024, 0.02) * s, head)       # nose
		for side in [-1.0, 1.0]:
			m.box("dark", at.call(side * 0.033, 0.124, front - 0.01), Vector3(0.013, 0.007, 0.006) * s, head)
			m.box("hair" if o.colours.has("hair") else "dark", at.call(side * 0.034, 0.157 if detail else 0.141, front - 0.002), Vector3(0.02, 0.006, 0.007) * s, head)
			if detail and o.get("helm", "") == "":
				m.box("skin", at.call(side * 0.088, 0.115, -0.005), Vector3(0.012, 0.026, 0.018) * s, head)   # ears
	if o.get("beard", false):
		var beard := m.scaled([Vector2(0.06, 0.0), Vector2(0.085, 0.04), Vector2(0.09, 0.09), Vector2(0.088, 0.1)], s)
		if detail:
			beard = m.scaled([Vector2(0.05, -0.025), Vector2(0.07, 0.0), Vector2(0.088, 0.035), Vector2(0.09, 0.06), Vector2(0.084, 0.072)], s)
		m.lathe("hair", base + Vector3(0, -0.02, 0.0) * s, Vector3.UP, beard, m.style.round, head, Vector2(0.98, 1.16), Vector2(PI * 0.5 - 1.3, PI * 0.5 + 1.3), shape)
		if detail:
			m.box("hair", at.call(0, 0.084, front + 0.014), Vector3(0.036, 0.008, 0.012) * s, head)     # moustache
	if o.get("hair", false):
		var hat := base + Vector3(0, 0.1, -0.005) * s
		m.lathe("hair", hat, Vector3.UP, m.scaled([Vector2(0.097, 0.0), Vector2(0.098, 0.06)], s),
			m.style.round, head, Vector2(0.98, 1.14), Vector2(PI * 0.5 + 0.9, PI * 0.5 + TAU - 0.9))
		m.lathe("hair", hat, Vector3.UP, m.scaled([Vector2(0.098, 0.06), Vector2(0.09, 0.1), Vector2(0.07, 0.135), Vector2(0.035, 0.155), Vector2(0.0, 0.16)], s),
			m.style.round, head, Vector2(0.98, 1.14))


static func _arm(m: Mesher, o: Dictionary, side: String) -> void:
	var sign := 1.0 if side == "l" else -1.0
	var ua := m.at("upperarm_" + side)
	var la := m.at("lowerarm_" + side)
	var hn := m.at("hand_" + side)
	var g: float = m.style.girth
	var c: Array = [ua + Vector3(-sign * 0.06, -0.005, 0.03), ua, ua.lerp(la, 0.5), la, la.lerp(hn, 0.5), hn]
	var r: Array = [Vector2(0.066, 0.066), Vector2(0.062, 0.062), Vector2(0.053, 0.055), Vector2(0.046, 0.048), Vector2(0.044, 0.046), Vector2(0.036, 0.038)]
	for i in r.size():
		r[i] *= g
	var w: Array = [m.w([["upperarm_" + side, 0.7], ["clavicle_" + side, 0.3]]), m.w([["upperarm_" + side, 1]]), m.w([["upperarm_" + side, 1]]),
		m.w([["upperarm_" + side, 0.5], ["lowerarm_" + side, 0.5]]), m.w([["lowerarm_" + side, 1]]), m.w([["lowerarm_" + side, 0.5], ["hand_" + side, 0.5]])]
	m.tube(["upper", "upper", "upper", "forearm", "forearm"], c, r, w, m.style.limb, false, false)
	var knuckles := m.at("middle_01_" + side)
	var hand := m.w([["hand_" + side, 1]])
	var k: float = m.style.hand
	m.box("hand", hn.lerp(knuckles, 0.8) + Vector3(sign * 0.02 * (k - 1.0), 0, 0), Vector3(0.055, 0.05, 0.046) * k, hand)
	m.box("hand", hn.lerp(knuckles, 0.55) + Vector3(0, -0.01, 0.05 * k), Vector3(0.022, 0.02, 0.018) * k, hand)   # thumb
	if not m.style.detail:
		return
	var lower := m.w([["lowerarm_" + side, 1]])
	if o.get("helm", "") == "great":
		m.lathe("metal", la + Vector3(0, 0.0, -0.035), Vector3(0, 0, -1), [Vector2(0.05, 0.0), Vector2(0.045, 0.018), Vector2(0.028, 0.03), Vector2(0.0, 0.035)],
			m.style.round, m.w([["upperarm_" + side, 0.5], ["lowerarm_" + side, 0.5]]))                     # couter
		m.lathe("metal", hn + Vector3(-sign * 0.045, 0, 0), Vector3(sign, 0, 0), [Vector2(0.045, 0.0), Vector2(0.062, 0.05)],
			m.style.round, m.w([["lowerarm_" + side, 0.3], ["hand_" + side, 0.7]]))                         # gauntlet cuff
	else:
		for t in [0.25, 0.7]:
			var at: Vector3 = la.lerp(hn, t)
			m.tube("belt", [at - Vector3(sign * 0.008, 0, 0), at + Vector3(sign * 0.008, 0, 0)], [Vector2(0.05, 0.052), Vector2(0.05, 0.052)],
				[lower, lower], m.style.limb, false, false)                                                    # bracer straps


static func _leg(m: Mesher, o: Dictionary, side: String) -> void:
	var th := m.at("thigh_" + side)
	var ca := m.at("calf_" + side)
	var ft := m.at("foot_" + side)
	var ball := m.at("ball_" + side)
	var g: float = m.style.girth
	var c: Array = [th + Vector3(0, 0.03, 0.012), th.lerp(ca, 0.45) + Vector3(0, 0, 0.01), ca + Vector3(0, 0, 0.008), ca.lerp(ft, 0.38) + Vector3(0, 0, -0.012), ft + Vector3(0, 0.035, 0.0)]
	var r: Array = [Vector2(0.09, 0.096), Vector2(0.074, 0.08), Vector2(0.056, 0.06), Vector2(0.058, 0.066), Vector2(0.042, 0.046)]
	for i in r.size():
		r[i] *= g
	var w: Array = [m.w([["thigh_" + side, 0.7], ["pelvis", 0.3]]), m.w([["thigh_" + side, 1]]), m.w([["thigh_" + side, 0.5], ["calf_" + side, 0.5]]),
		m.w([["calf_" + side, 1]]), m.w([["calf_" + side, 0.6], ["foot_" + side, 0.4]])]
	m.tube(["pants", "pants", "shins", "boots"], c, r, w, m.style.limb, false, false)
	var k: float = m.style.foot
	m.box("boots", Vector3(ft.x, 0.05 * k, ft.z + 0.01), Vector3(0.047, 0.05, 0.072) * k, m.w([["foot_" + side, 1]]))
	m.box("boots", Vector3(ft.x, 0.03 * k, ball.z + 0.035 * k), Vector3(0.045, 0.03, 0.05) * k, m.w([["ball_" + side, 0.7], ["foot_" + side, 0.3]]))
	if not m.style.detail:
		return
	if o.get("helm", "") == "great":
		m.lathe("metal", ca + Vector3(0, 0.0, 0.05), Vector3.BACK, [Vector2(0.06, 0.0), Vector2(0.056, 0.02), Vector2(0.036, 0.036), Vector2(0.0, 0.042)],
			m.style.round, m.w([["thigh_" + side, 0.5], ["calf_" + side, 0.5]]))                                  # poleyn
	else:
		var top: Vector3 = ca.lerp(ft, 0.38)
		m.tube("cuff", [top + Vector3(0, -0.01, -0.012), top + Vector3(0, 0.03, -0.012)], [Vector2(0.066, 0.074), Vector2(0.07, 0.078)],
			[m.w([["calf_" + side, 1]]), m.w([["calf_" + side, 1]])], m.style.limb, false, false)              # boot cuff


static func _gear(m: Mesher, o: Dictionary) -> void:
	var s: float = m.style.head
	var head := m.w([["Head", 1]])
	var pel := m.at("pelvis")
	var detail: bool = m.style.detail
	if o.has("skirt"):
		var sk: Dictionary = o.skirt
		var bottom: float = sk.to
		var flare: float = sk.flare
		var hips := func(p: Vector3, k: int, n: int) -> Array:
			var down := float(k) / float(n - 1)
			var left := clampf(0.5 + p.x / 0.14, 0.0, 1.0)
			return m.w([["pelvis", 1.0 - 0.95 * down], ["thigh_l", 0.95 * down * left], ["thigh_r", 0.95 * down * (1.0 - left)]])
		var ys := [1.03, 0.95, lerpf(0.95, bottom, 0.5), bottom]
		var cs: Array = []
		var rs: Array = []
		for i in ys.size():
			var t := float(i) / float(ys.size() - 1)
			cs.append(Vector3(0, ys[i], pel.z + 0.02 + t * 0.01))
			rs.append(m.body(Vector2(0.172, 0.118).lerp(Vector2(0.2 * flare, 0.14 * flare), t)))
		m.tube(sk.key, cs, rs, hips, m.style.body, false, false)
		if detail:
			var hem: Vector2 = rs[rs.size() - 1] * 1.015
			var hem_weights := func(p: Vector3, _k: int, _n: int) -> Array:
				return hips.call(p, 1, 2)
			m.tube("trim", [Vector3(0, bottom + 0.035, pel.z + 0.03), Vector3(0, bottom - 0.002, pel.z + 0.03)], [hem * 0.985, hem], hem_weights,
				m.style.body, false, false)
	if o.get("belt", false):
		var bw := m.body(Vector2(0.178, 0.124))
		m.tube("belt", [Vector3(0, 1.0, pel.z + 0.025), Vector3(0, 1.045, pel.z + 0.025)], [bw, bw],
			[m.w([["pelvis", 0.6], ["spine_01", 0.4]]), m.w([["pelvis", 0.4], ["spine_01", 0.6]])], m.style.body, false, false)
		if detail:
			m.box("buckle", Vector3(0, 1.022, pel.z + 0.025 + bw.y + 0.006), Vector3(0.022, 0.024, 0.006), m.w([["pelvis", 0.5], ["spine_01", 0.5]]))
			if o.has("patterns") and o.patterns.has("leather"):
				m.box("leather", Vector3(-bw.x * 0.85, 0.96, pel.z + 0.06), Vector3(0.03, 0.045, 0.035), m.w([["pelvis", 1]]))   # pouch
	if o.get("sash", false):
		var s3 := m.at("spine_03")
		var front: float = m.body(Vector2(0.0, 0.125)).y
		m.box("sash", Vector3(0.0, 1.25, s3.z + front), Vector3(0.03, 0.2, 0.012), m.w([["spine_02", 0.5], ["spine_03", 0.5]]), Basis(Vector3.BACK, 0.75))
		m.box("sash", Vector3(0.0, 1.25, s3.z - front + 0.02), Vector3(0.03, 0.2, 0.012), m.w([["spine_02", 0.5], ["spine_03", 0.5]]), Basis(Vector3.BACK, -0.75))
	if o.get("emblem", false):
		var s2 := m.at("spine_02")
		var front2: float = m.body(Vector2(0.0, 0.135)).y
		for face in [1.0, -1.0]:
			m.box("emblem", Vector3(0, 1.22, s2.z + face * front2 + (0.0 if face > 0 else 0.02)), Vector3(0.018, 0.11, 0.008), m.w([["spine_02", 0.5], ["spine_03", 0.5]]))
			m.box("emblem", Vector3(0, 1.26, s2.z + face * (front2 + 0.002) + (0.0 if face > 0 else 0.02)), Vector3(0.075, 0.018, 0.008), m.w([["spine_02", 0.3], ["spine_03", 0.7]]))
	var base := m.head_base()
	var at := func(x: float, y: float, z: float) -> Vector3:
		return base + Vector3(x, y, z) * s
	match o.get("helm", ""):
		"nasal":
			var rim := base + Vector3(0, 0.142, 0) * s
			m.lathe("metal", rim, Vector3.UP, m.scaled([Vector2(0.098, -0.005), Vector2(0.1, 0.035), Vector2(0.088, 0.085),
				Vector2(0.058, 0.125), Vector2(0.022, 0.15), Vector2(0.0, 0.158)], s), m.style.round, head, Vector2(0.98, 1.12))
			m.box("metal", at.call(0, 0.118, 0.124), Vector3(0.011, 0.042, 0.006) * s, head)
			if detail:
				m.lathe("metal", rim, Vector3.UP, m.scaled([Vector2(0.104, -0.008), Vector2(0.104, 0.014)], s), m.style.round, head, Vector2(0.98, 1.12))   # brow band
				m.box("metal", at.call(0, 0.258, 0.0), Vector3(0.008, 0.012, 0.095) * s, head)                                                       # ridge
				m.lathe("aventail", rim + Vector3(0, -0.004, -0.004) * s, Vector3.UP, m.scaled([Vector2(0.101, 0.0), Vector2(0.104, -0.05), Vector2(0.118, -0.1), Vector2(0.15, -0.135)], s),
					m.style.round, m.w([["Head", 0.6], ["neck_01", 0.4]]), Vector2(1.0, 1.12), Vector2(PI * 0.5 + 1.05, PI * 0.5 + TAU - 1.05))
		"great":
			m.lathe("metal", base + Vector3(0, -0.035, 0) * s, Vector3.UP, m.scaled([Vector2(0.104, 0.0), Vector2(0.11, 0.12), Vector2(0.11, 0.225),
				Vector2(0.094, 0.28), Vector2(0.0, 0.295)], s), m.style.round, head, Vector2(1.0, 1.1))
			m.box("dark", at.call(0, 0.125, 0.118), Vector3(0.08, 0.009, 0.012) * s, head)
			m.box("emblem", at.call(0, 0.07, 0.122), Vector3(0.01, 0.05, 0.006) * s, head)
			if detail:
				for y in [0.14, 0.11]:
					m.box("trim", at.call(0, y, 0.121), Vector3(0.085, 0.006, 0.006) * s, head)                    # brass bands above and below the slit
				m.box("trim", at.call(0, 0.185, 0.12), Vector3(0.01, 0.04, 0.006) * s, head)
				for i in 3:
					for j in 3:
						m.box("dark", at.call(0.03 + i * 0.016, 0.03 + j * 0.017, 0.118), Vector3(0.0045, 0.0045, 0.006) * s, head)   # breaths
				m.lathe("metal", base + Vector3(0, -0.035, 0) * s, Vector3.UP, m.scaled([Vector2(0.11, 0.0), Vector2(0.11, 0.018)], s), m.style.round, head, Vector2(1.0, 1.1))
				m.lathe("aventail", base + Vector3(0, -0.04, -0.005) * s, Vector3.UP, m.scaled([Vector2(0.105, 0.0), Vector2(0.115, -0.04), Vector2(0.15, -0.085)], s),
					m.style.round, m.w([["Head", 0.4], ["neck_01", 0.6]]), Vector2(1.0, 1.08))
	if o.get("hood", false):
		var hat := base + Vector3(0, -0.04, -0.01) * s
		m.lathe("hood", hat, Vector3.UP, m.scaled([Vector2(0.125, -0.03), Vector2(0.118, 0.05), Vector2(0.112, 0.13), Vector2(0.106, 0.205)], s),
			m.style.round, head, Vector2(1.0, 1.15), Vector2(PI * 0.5 + 0.85, PI * 0.5 + TAU - 0.85))
		m.lathe("hood", hat, Vector3.UP, m.scaled([Vector2(0.106, 0.205), Vector2(0.1, 0.245), Vector2(0.068, 0.285), Vector2(0.0, 0.305)], s),
			m.style.round, head, Vector2(1.0, 1.15))
		var nk := m.at("neck_01")
		m.lathe("hood", Vector3(0, 1.36, nk.z + 0.02), Vector3.UP, [Vector2(0.25, 0.0), Vector2(0.235, 0.06), Vector2(0.2, 0.11),
			Vector2(0.12, 0.16), Vector2(0.085, 0.19)], m.style.round, m.w([["spine_03", 0.7], ["neck_01", 0.3]]), Vector2(m.style.chest, 0.72))
	if o.get("fur", false):
		var nk2 := m.at("neck_01")
		m.lathe("fur", nk2 + Vector3(0, -0.11, 0.0), Vector3.UP, [Vector2(0.24, 0.0), Vector2(0.21, 0.05), Vector2(0.12, 0.1)],
			m.style.round, m.w([["spine_03", 0.8], ["neck_01", 0.2]]), Vector2(m.style.chest, 0.75))
	if detail and o.has("patterns") and o.patterns.get("shirt", "") == "quilt":
		var nk3 := m.at("neck_01")
		m.tube("shirt", [Vector3(0, 1.47, nk3.z + 0.025), Vector3(0, 1.545, nk3.z + 0.025)], [Vector2(0.088, 0.082), Vector2(0.078, 0.074)],
			[m.w([["spine_03", 0.6], ["neck_01", 0.4]]), m.w([["neck_01", 1]])], m.style.body, false, false)        # standing collar
	if o.get("pauldrons", false):
		for side in ["l", "r"]:
			var sign := 1.0 if side == "l" else -1.0
			var ua := m.at("upperarm_" + side)
			var g: float = m.style.girth
			m.lathe("metal", ua + Vector3(-sign * 0.02, 0.0, 0.01), Vector3(sign, 0.25, 0).normalized(), m.scaled([Vector2(0.095, -0.02), Vector2(0.09, 0.02),
				Vector2(0.065, 0.055), Vector2(0.0, 0.07)], g), m.style.round, m.w([["upperarm_" + side, 0.75], ["clavicle_" + side, 0.25]]))
			if detail:
				m.lathe("metal", ua + Vector3(-sign * 0.02, -0.03, 0.01), Vector3(sign, 0.25, 0).normalized(), m.scaled([Vector2(0.1, -0.01), Vector2(0.1, 0.006)], g),
					m.style.round, m.w([["upperarm_" + side, 0.75], ["clavicle_" + side, 0.25]]))            # rolled edge


class Mesher:
	const EDGE := "#edge"
	const EDGE_LIGHT := 0.3
	var skel: Skeleton3D
	var style: Dictionary
	var colours: Dictionary
	var patterns: Dictionary
	var armoured := false
	var tools := {}

	func _init(s: Skeleton3D, st: Dictionary, outfit: Dictionary, metal_body: bool) -> void:
		skel = s
		style = st
		colours = outfit.colours
		patterns = outfit.get("patterns", {})
		armoured = metal_body

	func at(bone: String) -> Vector3:
		return skel.get_bone_global_rest(skel.find_bone(bone)).origin

	## Where the head shell is turned from: below the Head bone, a little forward. A bigger head
	## (the chunky style) grows up and out from here, so it still sits on the neck.
	func head_base() -> Vector3:
		return at("Head") + Vector3(0, -0.015, 0.02)

	func body(r: Vector2) -> Vector2:
		var chest: float = style.chest
		return Vector2(r.x * chest, r.y * lerpf(1.0, chest, 0.6))

	func scaled(profile: Array, s: float) -> Array:
		var out := []
		for p in profile:
			out.append(p * s)
		return out

	## [[bone, weight], ...] -> [bones, weights], four slots, normalised.
	func w(pairs: Array) -> Array:
		var b := PackedInt32Array([0, 0, 0, 0])
		var f := PackedFloat32Array([0, 0, 0, 0])
		var total := 0.0
		for p in pairs:
			total += float(p[1])
		var slot := 0
		for p in pairs:
			if slot >= 4 or float(p[1]) <= 0.0:
				continue
			b[slot] = skel.find_bone(p[0])
			f[slot] = float(p[1]) / total
			slot += 1
		return [b, f]

	func tool(key: String) -> SurfaceTool:
		if not tools.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key] = st
		return tools[key]

	## One triangle, turned so its face looks away from 'inside'.
	func tri(key: String, p: Array, ws: Array, uvs: Array, inside: Vector3) -> void:
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
		if n.length_squared() < 1e-12:
			return
		var order := [0, 1, 2] if n.dot(p[0] - inside) >= 0.0 else [0, 2, 1]
		var st := tool(key)
		for i in order:
			st.set_smooth_group(-1 if style.flat else 0)
			st.set_uv(uvs[i])
			st.set_bones(ws[i][0])
			st.set_weights(ws[i][1])
			st.add_vertex(p[i])

	func frame(axis: Vector3, front := Vector3.BACK) -> Array:
		var a := axis.normalized()
		var u := front - a * front.dot(a)
		if u.length() < 0.001:
			u = Vector3.UP - a * a.y
		u = u.normalized()
		return [u, a.cross(u).normalized()]

	## A tube through 'centres' with elliptical rings (x across, y front to back). 'weights' is a
	## list (one per ring) or a callable (point, ring, rings) -> weights for each vertex.
	func tube(keys: Variant, centres: Array, radii: Array, weights: Variant, sides: int, cap_start: bool, cap_end: bool) -> void:
		var n := centres.size()
		var rings := []
		var along := [0.0]
		for k in n:
			var a: Vector3 = centres[mini(k + 1, n - 1)] - centres[maxi(k - 1, 0)]
			var fr := frame(a)
			var ring := []
			for j in sides:
				var t := TAU * (j + 0.5) / sides
				ring.append(centres[k] + fr[1] * cos(t) * radii[k].x + fr[0] * sin(t) * radii[k].y)
			rings.append(ring)
			if k > 0:
				along.append(along[k - 1] + centres[k].distance_to(centres[k - 1]))
		var wv := func(p: Vector3, k: int) -> Array:
			return weights.call(p, k, n) if weights is Callable else weights[k]
		for k in n - 1:
			var key: String = keys[k] if keys is Array else keys
			var inside: Vector3 = (centres[k] + centres[k + 1]) * 0.5
			for j in sides:
				var j2 := (j + 1) % sides
				var a: Vector3 = rings[k][j]
				var b: Vector3 = rings[k][j2]
				var c: Vector3 = rings[k + 1][j]
				var d: Vector3 = rings[k + 1][j2]
				var u0 := float(j) / sides
				var u1 := float(j + 1) / sides
				var v0: float = along[k] * 3.0
				var v1: float = along[k + 1] * 3.0
				tri(key, [a, b, c], [wv.call(a, k), wv.call(b, k), wv.call(c, k + 1)], [Vector2(u0, v0), Vector2(u1, v0), Vector2(u0, v1)], inside)
				tri(key, [b, d, c], [wv.call(b, k), wv.call(d, k + 1), wv.call(c, k + 1)], [Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)], inside)
		for end in [[cap_start, 0, 1], [cap_end, n - 1, n - 2]]:
			if not end[0]:
				continue
			var k: int = end[1]
			var centre: Vector3 = centres[k]
			var inward: Vector3 = (centres[end[2]] - centre).normalized() * 0.01
			var key2: String = keys[mini(k, n - 2)] if keys is Array else keys
			for j in sides:
				var a: Vector3 = rings[k][j]
				var b: Vector3 = rings[k][(j + 1) % sides]
				tri(key2, [centre, a, b], [wv.call(centre, k), wv.call(a, k), wv.call(b, k)], [Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0)], centre + inward)

	## A shell turned about 'axis' through the profile (radius, height); 'squash' scales the ring
	## across and front to back; 'arc' leaves an opening (a hood's face); 'shape' bends each point
	## in the shell's own axes (x across, y up the axis, z to the front) before it is placed.
	func lathe(key: String, base: Vector3, axis: Vector3, profile: Array, sides: int, weight: Array, squash := Vector2.ONE, arc := Vector2(0.0, TAU), shape: Callable = Callable()) -> void:
		var fr := frame(axis)
		var a := axis.normalized()
		var full := is_equal_approx(arc.y - arc.x, TAU)
		var count := sides if full else sides + 1
		var rings := []
		for pr in profile:
			var ring := []
			for j in count:
				var t := arc.x + (arc.y - arc.x) * float(j) / float(sides) + (PI / sides if full else 0.0)
				var local := Vector3(cos(t) * pr.x * squash.x, pr.y, sin(t) * pr.x * squash.y)
				if shape.is_valid():
					local = shape.call(local)
				ring.append(base + fr[1] * local.x + a * local.y + fr[0] * local.z)
			rings.append(ring)
		for i in profile.size() - 1:
			var inside: Vector3 = base + a * (profile[i].y + profile[i + 1].y) * 0.5
			for j in sides:
				var j2 := (j + 1) % count
				var p0: Vector3 = rings[i][j]
				var p1: Vector3 = rings[i][j2]
				var p2: Vector3 = rings[i + 1][j]
				var p3: Vector3 = rings[i + 1][j2]
				var uv := [Vector2(float(j) / sides, i * 0.3), Vector2(float(j + 1) / sides, i * 0.3), Vector2(float(j) / sides, (i + 1) * 0.3), Vector2(float(j + 1) / sides, (i + 1) * 0.3)]
				tri(key, [p0, p1, p2], [weight, weight, weight], [uv[0], uv[1], uv[2]], inside)
				tri(key, [p1, p3, p2], [weight, weight, weight], [uv[1], uv[3], uv[2]], inside)

	func box(key: String, centre: Vector3, half: Vector3, weight: Array, turn := Basis.IDENTITY) -> void:
		var corner := func(x: float, y: float, z: float) -> Vector3:
			return centre + turn * Vector3(x * half.x, y * half.y, z * half.z)
		var faces := [
			[Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(1, -1, 1)],
			[Vector3(-1, -1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1)],
			[Vector3(-1, 1, -1), Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1)],
			[Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1), Vector3(-1, -1, 1)],
			[Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)],
			[Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, -1, -1)],
		]
		for f in faces:
			var q := []
			for v in f:
				q.append(corner.call(v.x, v.y, v.z))
			var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
			tri(key, [q[0], q[1], q[2]], [weight, weight, weight], [uv[0], uv[1], uv[2]], centre)
			tri(key, [q[0], q[2], q[3]], [weight, weight, weight], [uv[0], uv[2], uv[3]], centre)

	## A nose-like wedge: a ridge from 'top' to 'tip' over two wings.
	func wedge(key: String, top: Vector3, tip: Vector3, left: Vector3, right: Vector3, weight: Array) -> void:
		var inside := (top + tip + left + right) * 0.25
		var ws := [weight, weight, weight]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]
		tri(key, [top, tip, left], ws, uv, inside)
		tri(key, [top, right, tip], ws, uv, inside)
		tri(key, [left, tip, right], ws, uv, inside)
		tri(key, [top, left, right], ws, uv, inside)

	## "<key>#edge" is the same stuff with its edge worn light (the bevels of a carved block).
	func material(full_key: String) -> StandardMaterial3D:
		var edge := full_key.ends_with(EDGE)
		var key := full_key.trim_suffix(EDGE)
		var m := StandardMaterial3D.new()
		m.albedo_color = colours.get(key, Color(1, 0, 1))
		if edge:
			m.albedo_color = m.albedo_color.lerp(Color(1, 0.97, 0.9), float(style.get("edge_light", EDGE_LIGHT)))
		m.roughness = 0.88
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if key in ALWAYS_METAL or (armoured and key in ARMOURED):
			m.metallic = 0.5
			m.roughness = 0.55
		if style.detail and patterns.has(key):
			var kind: String = patterns[key]
			m.albedo_texture = _pattern(kind)
			m.uv1_scale = PATTERN_SCALE[kind]
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		elif style.grain:
			m.albedo_texture = _grain(key)
			m.uv1_scale = Vector3(4, 4, 1)
		return m

	## Drawn surfaces: quilted diamonds, rows of mail rings, a cloth weave, mottled leather.
	func _pattern(kind: String) -> Texture2D:
		var size := 64
		var img := Image.create(size, size, true, Image.FORMAT_RGB8)
		var n := FastNoiseLite.new()
		n.seed = hash(kind)
		n.frequency = 0.08
		for y in size:
			for x in size:
				var v := 1.0
				match kind:
					"quilt":
						var d1 := float((x + y) % 16)
						var d2 := float((x - y + 64) % 16)
						var edge := minf(minf(d1, 16.0 - d1), minf(d2, 16.0 - d2))
						v = 0.68 if edge < 1.2 else lerpf(0.84, 1.0, clampf(edge / 5.0, 0.0, 1.0))
					"mail":
						var row := y / 8
						var cx := float((x + (4 if row % 2 == 1 else 0)) % 8) - 3.5
						var cy := float(y % 8) - 3.5
						var r := sqrt(cx * cx + cy * cy)
						v = 1.0 if r > 1.6 and r < 3.4 else 0.35
					"cloth":
						v = 0.9 + 0.08 * float((x + y) % 2) - 0.04 * float(y % 4 == 0)
					"leather":
						v = 0.8
				v *= lerpf(0.9, 1.05, n.get_noise_2d(x, y) * 0.5 + 0.5)
				img.set_pixel(x, y, Color(v, v, v))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)

	func _grain(key: String) -> Texture2D:
		var n := FastNoiseLite.new()
		n.seed = hash(key)
		n.frequency = 0.25
		var size := 32
		var img := Image.create(size, size, false, Image.FORMAT_RGB8)
		for y in size:
			for x in size:
				var v := lerpf(0.78, 1.0, n.get_noise_2d(x, y) * 0.5 + 0.5)
				img.set_pixel(x, y, Color(v, v, v))
		return ImageTexture.create_from_image(img)

	func build() -> MeshInstance3D:
		var mesh := ArrayMesh.new()
		for key in tools:
			var st: SurfaceTool = tools[key]
			st.generate_normals()
			st.set_material(material(key))
			st.commit(mesh)
		var skin := Skin.new()
		for i in skel.get_bone_count():
			skin.add_bind(i, skel.get_bone_global_rest(i).affine_inverse())
		var mi := MeshInstance3D.new()
		mi.name = "PolyBody"
		mi.mesh = mesh
		mi.skin = skin
		skel.add_child(mi)
		mi.skeleton = NodePath("..")
		return mi


## An outfit or style with changes laid over it: a "colours" entry merges colour by colour, every
## other key is replaced.
static func merged(base: Dictionary, changes: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for key in changes:
		if key == "colours" and out.has("colours"):
			var c: Dictionary = out.colours
			c.merge(changes.colours, true)
		else:
			out[key] = changes[key]
	return out
