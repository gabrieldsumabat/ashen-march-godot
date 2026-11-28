extends RefCounted
## Second pass on the D10 kit, after "avoid too much empty or smooth space on the model": every
## large surface is broken up the way real kit is built. Layered plate (a breastplate over a
## separate lower plate, a gorget, three-lame shoulders, waist lames over a mail hem), riveted
## brigandine, quilted gambesons with ribbed channels, fur-collared cloaks, leg wraps and belt kit.

const PolyBody := preload("res://lab/raider_look/poly_body.gd")
const LowPoly := preload("res://lab/raider_look/lowpoly_body.gd")
const RefStyle := preload("res://lab/raider_look/refstyle_body.gd")

const BACK := Vector3(0, 0, 1)


## A shell turned about 'axis' like Mesher.lathe, but with weights per ring, so a cloak can hang
## from the shoulders and follow the hips lower down. 'shape' bends each ring's points (local x
## across, y along the axis, z front) before they are placed.
static func shell(m, key: String, base: Vector3, axis: Vector3, profile: Array, sides: int, weights: Array,
		squash := Vector2.ONE, arc := Vector2(0.0, TAU), shape: Callable = Callable()) -> void:
	var fr: Array = m.frame(axis)
	var a := axis.normalized()
	var full := is_equal_approx(arc.y - arc.x, TAU)
	var count := sides if full else sides + 1
	var rings := []
	for i in profile.size():
		var pr: Vector2 = profile[i]
		var ring := []
		for j in count:
			var t: float = arc.x + (arc.y - arc.x) * float(j) / float(sides) + (PI / sides if full else 0.0)
			var local := Vector3(cos(t) * pr.x * squash.x, pr.y, sin(t) * pr.x * squash.y)
			if shape.is_valid():
				local = shape.call(local, i)
			ring.append(base + fr[1] * local.x + a * local.y + fr[0] * local.z)
		rings.append(ring)
	for i in profile.size() - 1:
		var inside: Vector3 = base + a * (profile[i].y + profile[i + 1].y) * 0.5
		for j in sides:
			var j2 := (j + 1) % count
			var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]
			m.tri(key, [rings[i][j], rings[i][j2], rings[i + 1][j]], [weights[i], weights[i], weights[i + 1]], uv, inside)
			m.tri(key, [rings[i][j2], rings[i + 1][j2], rings[i + 1][j]], [weights[i], weights[i + 1], weights[i + 1]], uv, inside)


## A tube whose sides alternate in and out: quilted channels. Rings are (centre, radii, weight).
static func fluted(m, key: String, rings: Array, sides: int, depth: float) -> void:
	var pts := []
	for k in rings.size():
		var c: Vector3 = rings[k][0]
		var r: Vector2 = rings[k][1]
		var ring := []
		for j in sides:
			var t := TAU * (j + 0.5) / sides
			var f := 1.0 + (depth if j % 2 == 0 else -depth)
			ring.append(c + Vector3(cos(t) * r.x * f, 0, sin(t) * r.y * f))
		pts.append(ring)
	for k in rings.size() - 1:
		var inside: Vector3 = (rings[k][0] + rings[k + 1][0]) * 0.5
		for j in sides:
			var j2 := (j + 1) % sides
			var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]
			m.tri(key, [pts[k][j], pts[k][j2], pts[k + 1][j]], [rings[k][2], rings[k][2], rings[k + 1][2]], uv, inside)
			m.tri(key, [pts[k][j2], pts[k + 1][j2], pts[k + 1][j]], [rings[k][2], rings[k + 1][2], rings[k + 1][2]], uv, inside)


static func _tk(o: Dictionary) -> float:
	return 1.0 + (float(o.get("bulk", 1.0)) - 1.0) * 0.55


static func _hips(m, down: float, x: float) -> Array:
	var left := clampf(0.5 + x / 0.14, 0.0, 1.0)
	return m.w([["pelvis", 1.0 - 0.8 * down], ["thigh_l", 0.8 * down * left], ["thigh_r", 0.8 * down * (1.0 - left)]])


# --- plate ---------------------------------------------------------------------------------------

## Layered plate: a ridged breastplate, a lower plate over it with a pointed top, a two-ring gorget,
## three waist lames, a mail hem below them, tassets, three-lame shoulders, couters, gauntlets
## and the leg plates. 'skin' is the plate's key (metal, or leather for a brigandine, which also
## gets rows of rivets).
static func plate(m, o: Dictionary) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s3: Vector3 = m.at("spine_03")
	var nk: Vector3 = m.at("neck_01")
	var tk := _tk(o)
	var skin := str(o.get("plate_key", "metal"))
	var brig := skin == "leather"
	var centre := Vector3(0, 0, s3.z + 0.02)
	var keel := func(p: Vector3) -> Vector3:
		if p.z > 0.0:
			p.z += 0.032 * (1.0 - clampf(absf(p.x) / (0.2 * tk), 0.0, 1.0))
		return p
	var chest: Array = m.w([["spine_02", 0.25], ["spine_03", 0.75]])
	var breast := [Vector2(0.19, 0.0), Vector2(0.205, 0.08), Vector2(0.212, 0.15), Vector2(0.19, 0.22), Vector2(0.118, 0.27)]
	m.lathe(skin, centre + Vector3(0, 1.2, 0), Vector3.UP, breast.map(func(p): return Vector2(p.x * tk, p.y)), 8, chest, Vector2(1.0, 0.72), Vector2(0.0, TAU), keel)
	var pointed := func(p: Vector3) -> Vector3:
		if p.y > 0.12 and p.z > 0.0:
			p.y += 0.07 * (1.0 - clampf(absf(p.x) / (0.2 * tk), 0.0, 1.0))
		if p.z > 0.0:
			p.z += 0.02 * (1.0 - clampf(absf(p.x) / (0.2 * tk), 0.0, 1.0))
		return p
	var lower := [Vector2(0.186, 0.0), Vector2(0.192, 0.07), Vector2(0.204, 0.14), Vector2(0.212, 0.19)]
	m.lathe("metal_dark" if not brig else skin, centre + Vector3(0, 1.02, 0), Vector3.UP, lower.map(func(p): return Vector2(p.x * tk, p.y)), 8,
		m.w([["spine_01", 0.6], ["spine_02", 0.4]]), Vector2(1.0, 0.74), Vector2(0.0, TAU), pointed)       # the lower plate, its point up the front
	for g in 2:
		var y: float = 1.45 + g * 0.04
		m.lathe("metal", Vector3(0, y, nk.z + 0.02), Vector3.UP, [Vector2((0.135 - g * 0.02) * tk, 0.0), Vector2((0.12 - g * 0.02) * tk, 0.045)], 8,
			m.w([["spine_03", 0.7 - g * 0.3], ["neck_01", 0.3 + g * 0.3]]), Vector2(1.0, 0.85))                  # gorget
	var rivet := func(y: float, x: float, r: float, base_y: float, weight: Array) -> void:
		var t: float = acos(clampf(x / (r * tk), -1.0, 1.0))
		var z := centre.z + sin(t) * r * tk * 0.74 + 0.02 * (1.0 - clampf(absf(x) / (0.2 * tk), 0.0, 1.0)) + 0.004
		m.box("buckle", Vector3(x, y, z), Vector3(0.007, 0.007, 0.005), weight)
	for x in [-0.1, -0.05, 0.0, 0.05, 0.1]:
		rivet.call(1.04 + 0.16 + 0.06 * (1.0 - absf(x) / 0.2), x, 0.21, 1.02, m.w([["spine_02", 1]]))       # along the lower plate's top edge
	if brig:
		for row in [1.27, 1.33, 1.39]:
			for x in [-0.15, -0.1, -0.05, 0.0, 0.05, 0.1, 0.15]:
				rivet.call(row, x, 0.21, 1.2, chest)
	for i in 3:
		var y: float = 1.0 - i * 0.045
		var r: float = (0.198 + i * 0.006) * tk
		var w: Array = m.w([["spine_01", 0.4], ["pelvis", 0.6]]) if i == 0 else m.w([["pelvis", 1]])
		m.tube("metal" if i % 2 == 0 or brig else "metal_dark", [Vector3(0, y + 0.024, pel.z + 0.025), Vector3(0, y - 0.022, pel.z + 0.025)],
			[Vector2(r - 0.008, (r - 0.008) * 0.72), Vector2(r, r * 0.72)], [w, w], 8, false, false)           # waist lames
	mail_hem(m, o, 0.9, 0.76)
	for side in ["l", "r"]:
		var sign := 1.0 if side == "l" else -1.0
		for j in 2:
			m.box(skin if j == 0 else "trim", Vector3(sign * 0.1 * tk, 0.86 - j * 0.065, pel.z + 0.155 * tk + j * 0.006), Vector3(0.085 * tk, 0.034, 0.012),
				m.w([["thigh_" + side, 0.55], ["pelvis", 0.45]]), Basis(Vector3.RIGHT, -0.12) * Basis(Vector3.BACK, sign * 0.12))   # tassets
		shoulder(m, o, side, skin)
		RefStyle._gauntlet(m, side, float(o.get("bulk", 1.0)), float(o.get("hands", 1.0)))
		LowPoly._leg_kit(m, o, side)
		if str(o.get("legs", "")) == "metal":
			knee_lames(m, side, float(o.get("bulk", 1.0)))
	var belt: Array = m.w([["pelvis", 1]])
	m.tube("leather", [Vector3(0, 0.975, pel.z + 0.025), Vector3(0, 0.945, pel.z + 0.025)], [Vector2(0.212, 0.155) * tk, Vector2(0.212, 0.155) * tk], [belt, belt], 8, false, false)
	m.box("buckle", Vector3(0, 0.96, pel.z + 0.025 + 0.16 * tk), Vector3(0.03, 0.022, 0.008), belt)


## Three overlapping lames over the shoulder, the top one lined in the trim colour and, for the
## knight, a raised guard standing up by the neck; a couter at the elbow.
static func shoulder(m, o: Dictionary, side: String, skin: String) -> void:
	var sign := 1.0 if side == "l" else -1.0
	var ua: Vector3 = m.at("upperarm_" + side)
	var la: Vector3 = m.at("lowerarm_" + side)
	var k := float(o.get("bulk", 1.0))
	var hold: Array = m.w([["upperarm_" + side, 0.8], ["clavicle_" + side, 0.2]])
	var axis := Vector3(sign, 0.62, 0.0).normalized()
	var at := ua + Vector3(-sign * 0.02, 0.03, 0.0)
	m.lathe(skin, at, axis, [Vector2(0.16, -0.045), Vector2(0.152, 0.03), Vector2(0.11, 0.09), Vector2(0.0, 0.115)].map(func(p): return p * k), 7, hold, Vector2(1.0, 1.1))
	m.lathe("trim", at - axis * 0.012, axis, [Vector2(0.15, -0.045), Vector2(0.142, 0.022)].map(func(p): return p * k), 7, hold, Vector2(1.0, 1.1))
	for i in 3:
		var c: Vector3 = ua.lerp(la, 0.12 + i * 0.13) + Vector3(sign * 0.012, 0.012 - i * 0.004, 0)
		var r: float = (0.088 - i * 0.008) * k
		m.lathe(skin if i % 2 == 0 else "metal_dark", c, Vector3(sign, 0.25, 0).normalized(), [Vector2(r, -0.03), Vector2(r * 0.96, 0.018), Vector2(r * 0.7, 0.04)], 7,
			m.w([["upperarm_" + side, 1]]), Vector2(1.0, 1.05), Vector2(-0.1 * sign + PI * 0.5 - 1.9, PI * 0.5 + 1.9 - 0.1 * sign))   # lames, open underneath
	if str(o.get("helm", "")) == "great":
		m.box(skin, ua + Vector3(sign * 0.0, 0.19 * k, 0.0), Vector3(0.012, 0.045, 0.09) * k, hold, Basis(Vector3.BACK, sign * 0.25))   # the guard by the neck
	m.lathe(skin, la + Vector3(0, 0.0, -0.042), Vector3(0, 0, -1), [Vector2(0.058, 0.0), Vector2(0.05, 0.024), Vector2(0.0, 0.05)].map(func(p): return p * k), 5,
		m.w([["upperarm_" + side, 0.5], ["lowerarm_" + side, 0.5]]))
	m.lathe("metal_dark", la + Vector3(0, 0.0, -0.05 * k), Vector3(0, 0, -1), [Vector2(0.03, 0.0), Vector2(0.0, 0.02)].map(func(p): return p * k), 5,
		m.w([["upperarm_" + side, 0.5], ["lowerarm_" + side, 0.5]]))                                             # the couter's boss


static func knee_lames(m, side: String, k: float) -> void:
	var th: Vector3 = m.at("thigh_" + side)
	var ca: Vector3 = m.at("calf_" + side)
	var ft: Vector3 = m.at("foot_" + side)
	for t in [0.82, 0.9]:
		var c: Vector3 = th.lerp(ca, t) + Vector3(0, 0, 0.012)
		var w: Array = m.w([["thigh_" + side, 1]])
		m.tube("metal_dark", [c + Vector3(0, 0.012, 0), c - Vector3(0, 0.012, 0)], [Vector2(0.066, 0.072) * k, Vector2(0.07, 0.076) * k], [w, w], 6, false, false)
	for t in [0.1, 0.18]:
		var c: Vector3 = ca.lerp(ft, t)
		var w2: Array = m.w([["calf_" + side, 1]])
		m.tube("metal_dark", [c + Vector3(0, 0.012, 0), c - Vector3(0, 0.012, 0)], [Vector2(0.064, 0.072) * k, Vector2(0.066, 0.074) * k], [w2, w2], 6, false, false)
	m.box("metal", ca.lerp(ft, 0.5) + Vector3(0, 0, 0.068 * k), Vector3(0.008, 0.14, 0.008) * k, m.w([["calf_" + side, 1]]))   # the greave's ridge


## A band of mail from 'top' down to 'bottom', hanging with the hips, its hem cut in points.
static func mail_hem(m, o: Dictionary, top: float, bottom: float) -> void:
	var pel: Vector3 = m.at("pelvis")
	var tk := _tk(o)
	var rings := []
	var weights := []
	var steps := 3
	for i in steps:
		var t := float(i) / (steps - 1)
		rings.append(Vector2(lerpf(0.202, 0.22, t) * tk, lerpf(top, bottom, t) - 0.0))
		weights.append(_hips(m, t, 0.0))
	var hem := func(p: Vector3, i: int) -> Vector3:
		if i == steps - 1:
			p.y -= 0.025 * (0.5 + 0.5 * sin(atan2(p.z, p.x) * 12.0))
		return p
	var profile := []
	for r in rings:
		profile.append(Vector2(r.x, r.y - top))
	shell(m, "metal_dark", Vector3(0, top, pel.z + 0.028), Vector3.UP, profile, 12, weights, Vector2(1.0, 0.74), Vector2(0.0, TAU), hem)


# --- cloth ---------------------------------------------------------------------------------------

## A quilted coat: ribbed channels round the body and the skirt, stitched bands across, and quilted
## sleeves to the elbow.
static func quilted(m, o: Dictionary, sleeves := true, skirt_to := 0.74) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s1: Vector3 = m.at("spine_01")
	var s2: Vector3 = m.at("spine_02")
	var s3: Vector3 = m.at("spine_03")
	var k := _tk(o)
	var f := 0.022
	fluted(m, "cloth", [[Vector3(0, 0.97, pel.z + 0.025), Vector2(0.186, 0.13) * k, m.w([["pelvis", 1]])],
		[Vector3(0, s1.y, s1.z + f), Vector2(0.176, 0.123) * k, m.w([["spine_01", 1]])],
		[Vector3(0, s2.y, s2.z + f), Vector2(0.18, 0.126) * k, m.w([["spine_02", 1]])],
		[Vector3(0, s3.y, s3.z + f), Vector2(0.197, 0.131) * k, m.w([["spine_03", 1]])],
		[Vector3(0, 1.43, s3.z + 0.012), Vector2(0.198, 0.121) * k, m.w([["spine_03", 1]])],
		[Vector3(0, 1.5, s3.z + 0.02), Vector2(0.105, 0.088), m.w([["spine_03", 0.6], ["neck_01", 0.4]])]], 18, 0.035)
	var stitch: Array = []
	for y in [1.12, 1.22, 1.32]:
		var w: Array = m.w([["spine_02", 1]]) if y < 1.2 else m.w([["spine_03", 1]])
		var r: Vector2 = Vector2(0.183, 0.128) * k * (1.03 + (y - 1.12) * 0.15)
		m.tube("strap", [Vector3(0, y - 0.005, s2.z + 0.022), Vector3(0, y + 0.005, s2.z + 0.022)], [r, r], [w, w], 9, false, false)
	var skirt := []
	for i in 3:
		var t := float(i) / 2.0
		skirt.append([Vector3(0, lerpf(0.99, skirt_to, t), pel.z + 0.028 + t * 0.008), Vector2(lerpf(0.192, 0.218, t), lerpf(0.137, 0.16, t)) * k, _hips(m, t, 0.0)])
	fluted(m, "cloth", skirt, 18, 0.04)
	m.tube("strap", [Vector3(0, skirt_to + 0.012, pel.z + 0.036), Vector3(0, skirt_to - 0.004, pel.z + 0.036)],
		[Vector2(0.22, 0.162) * k, Vector2(0.222, 0.164) * k], [_hips(m, 0.9, 0.0), _hips(m, 1.0, 0.0)], 9, false, false)     # hem
	if sleeves:
		for side in ["l", "r"]:
			var sign := 1.0 if side == "l" else -1.0
			var ua: Vector3 = m.at("upperarm_" + side)
			var la: Vector3 = m.at("lowerarm_" + side)
			var bk := float(o.get("bulk", 1.0))
			for i in 3:
				var a: Vector3 = ua.lerp(la, 0.05 + i * 0.3)
				var b: Vector3 = ua.lerp(la, 0.32 + i * 0.3)
				var w: Array = m.w([["upperarm_" + side, 1.0 - 0.4 * float(i == 2)], ["lowerarm_" + side, 0.4 * float(i == 2)]])
				m.tube("cloth", [a, b], [Vector2(0.074, 0.074) * bk * (1.0 - i * 0.06), Vector2(0.07, 0.07) * bk * (1.0 - i * 0.06)], [w, w], 7, false, false)   # quilted puffs


## A cloak hanging from the shoulders down the back to the knees, lined, its hem ragged, under a
## thick tufted fur collar.
static func cloak(m, o: Dictionary, length := 0.6) -> void:
	var nk: Vector3 = m.at("neck_01")
	var k := _tk(o)
	var base := Vector3(0, 1.5, nk.z + 0.0)
	var profile := [Vector2(0.13, 0.0), Vector2(0.27, 0.1), Vector2(0.29, 0.3), Vector2(0.31, 0.55), Vector2(0.33, 0.8)]
	var weights := [m.w([["spine_03", 1]]), m.w([["spine_03", 1]]), m.w([["spine_02", 1]]), m.w([["spine_01", 0.5], ["pelvis", 0.5]]), m.w([["pelvis", 1]])]
	var last := profile.size() - 1
	profile[last] = Vector2(profile[last].x, length + 0.2)
	profile[last - 1] = Vector2(profile[last - 1].x, (length + 0.2) * 0.68)
	var ragged := func(p: Vector3, i: int) -> Vector3:
		if i == last:
			p.y += 0.05 * (0.5 + 0.5 * sin(atan2(p.z, p.x) * 7.0))
		return p
	shell(m, "cloak", base, Vector3.DOWN, profile.map(func(p): return Vector2(p.x * k, p.y)), 10, weights, Vector2(1.0, 0.8), Vector2(PI - 0.35, TAU + 0.35), ragged)
	shell(m, "cloak_in", base + Vector3(0, 0, -0.008), Vector3.DOWN, profile.map(func(p): return Vector2(p.x * k - 0.012, p.y)), 10, weights, Vector2(1.0, 0.8), Vector2(PI - 0.3, TAU + 0.3), ragged)
	fur_collar(m, o)


## A thick ring of fur round the shoulders, its edge in tufts.
static func fur_collar(m, o: Dictionary) -> void:
	var nk: Vector3 = m.at("neck_01")
	var k := _tk(o)
	# hugs the shoulders: just wider than the chest, rising steeply to the neck, tufted at the edge
	var tufts := func(p: Vector3, i: int) -> Vector3:
		if i == 0:
			p.y -= 0.04 * (0.5 + 0.5 * sin(atan2(p.z, p.x) * 13.0))
		if i == 1:
			p += Vector3(p.x, 0, p.z).normalized() * 0.012 * sin(atan2(p.z, p.x) * 9.0)
		return p
	var w: Array = m.w([["spine_03", 0.8], ["neck_01", 0.2]])
	var r := 0.235 * k
	shell(m, "fur", Vector3(0, 1.385, nk.z + 0.012), Vector3.UP, [Vector2(r, 0.0), Vector2(r * 0.93, 0.05), Vector2(r * 0.7, 0.1), Vector2(0.105, 0.14)], 13, [w, w, w, w],
		Vector2(1.0, 0.72), Vector2(0.0, TAU), tufts)
	shell(m, "fur_dark", Vector3(0, 1.39, nk.z + 0.012), Vector3.UP, [Vector2(r * 1.02, 0.0), Vector2(r * 0.99, 0.03)], 13, [w, w], Vector2(1.0, 0.74), Vector2(0.0, TAU), tufts)


## Cloth wrapped round the shins in bands.
static func wraps(m, o: Dictionary) -> void:
	var k := float(o.get("bulk", 1.0))
	for side in ["l", "r"]:
		var ca: Vector3 = m.at("calf_" + side)
		var ft: Vector3 = m.at("foot_" + side)
		var w: Array = m.w([["calf_" + side, 1]])
		for i in 5:
			var c: Vector3 = ca.lerp(ft, 0.12 + i * 0.13) + Vector3(0, 0, -0.004)
			var tilt := 0.18 if i % 2 == 0 else -0.18
			var r: Vector2 = Vector2(0.06, 0.066) * k * (1.0 - i * 0.03)
			m.tube("strap", [c + Vector3(0, 0.014 + tilt * 0.03, 0), c + Vector3(0, -0.014 - tilt * 0.03, 0)], [r, r * 1.02], [w, w], 6, false, false)


## A pouch on the right hip and a dagger on the left.
static func belt_kit(m, o: Dictionary) -> void:
	var pel: Vector3 = m.at("pelvis")
	var k := _tk(o)
	var hip: Array = m.w([["pelvis", 1]])
	m.box("leather", Vector3(-0.15 * k, 0.93, pel.z + 0.1 * k), Vector3(0.04, 0.05, 0.03), hip, Basis(Vector3.UP, -0.5))
	m.box("strap", Vector3(-0.15 * k, 0.975, pel.z + 0.105 * k), Vector3(0.042, 0.014, 0.033), hip, Basis(Vector3.UP, -0.5))
	m.box("buckle", Vector3(-0.15 * k + 0.012, 0.955, pel.z + 0.135 * k), Vector3(0.008, 0.008, 0.004), hip, Basis(Vector3.UP, -0.5))
	var turn := Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.25)
	m.box("leather", Vector3(0.17 * k, 0.86, pel.z + 0.09 * k), Vector3(0.018, 0.1, 0.012), hip, turn)          # sheath
	m.box("metal", Vector3(0.17 * k - 0.026, 0.97, pel.z + 0.09 * k), Vector3(0.035, 0.008, 0.01), hip, turn)  # guard
	m.box("strap", Vector3(0.17 * k - 0.033, 1.0, pel.z + 0.09 * k), Vector3(0.01, 0.03, 0.01), hip, turn)     # grip


## The livery below the plate: a split skirt front and back with a trimmed hem, the mark on the front.
static func livery_skirt(m, o: Dictionary) -> void:
	var pel: Vector3 = m.at("pelvis")
	var k := _tk(o)
	for face in [1.0, -1.0]:
		for side in [["l", 1.0], ["r", -1.0]]:
			var w: Array = m.w([["pelvis", 0.45], ["thigh_" + str(side[0]), 0.55]])
			var at := Vector3(float(side[1]) * 0.078 * k, 0.78, pel.z + 0.03 + face * (0.168 * k + 0.012))
			m.box("livery", at, Vector3(0.074 * k, 0.12, 0.008), w, Basis(Vector3.RIGHT, -face * 0.07))
			m.box("trim", at + Vector3(0, -0.118, face * 0.004), Vector3(0.076 * k, 0.012, 0.009), w, Basis(Vector3.RIGHT, -face * 0.07))
