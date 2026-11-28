extends RefCounted
## "Carved blocks": the block people taken further, after the user's reference picture. Every
## piece is a bevelled block held rigidly by one bone (nothing bends, so nothing can tear): a big
## head carved with a face, stepped helmets, fists with fingers, stacked shoulder plates, a sash
## with a buckle, a skirt of mail made of little blocks. One mesh per man, as in poly_body.gd.

const PolyBody := preload("res://lab/raider_look/poly_body.gd")
const STYLE := {"limb": 6, "body": 8, "round": 8, "flat": true, "grain": false, "detail": true,
	"girth": 1.0, "chest": 1.0, "head": 1.0, "hand": 1.0, "foot": 1.0}

const OUTFITS := {
	"raider": {
		"colours": {"skin": Color(0.88, 0.69, 0.58), "shirt": Color(0.86, 0.81, 0.69), "sleeve": Color(0.86, 0.81, 0.69),
			"forearm": Color(0.88, 0.69, 0.58), "hand": Color(0.88, 0.69, 0.58), "legs": Color(0.34, 0.29, 0.26),
			"boots": Color(0.4, 0.27, 0.18), "sole": Color(0.2, 0.18, 0.18), "cuff": Color(0.47, 0.52, 0.6),
			"metal": Color(0.47, 0.52, 0.6), "rivet": Color(0.22, 0.24, 0.29), "hair": Color(0.93, 0.77, 0.38),
			"eye_white": Color(0.96, 0.95, 0.9), "iris": Color(0.36, 0.2, 0.1), "dark": Color(0.1, 0.06, 0.05),
			"belt": Color(0.14, 0.28, 0.62), "sash": Color(0.14, 0.28, 0.62), "buckle": Color(0.64, 0.49, 0.25)},
		"helm": "nasal", "sash": true, "mail_skirt": true, "moustache": true, "pauldrons": true,
	},
	"knight": {
		"colours": {"skin": Color(0.88, 0.69, 0.58), "shirt": Color(0.6, 0.1, 0.08), "sleeve": Color(0.4, 0.42, 0.47),
			"forearm": Color(0.4, 0.42, 0.47), "hand": Color(0.66, 0.7, 0.78), "legs": Color(0.4, 0.42, 0.47),
			"boots": Color(0.66, 0.7, 0.78), "sole": Color(0.2, 0.18, 0.18), "cuff": Color(0.66, 0.7, 0.78),
			"metal": Color(0.66, 0.7, 0.78), "rivet": Color(0.25, 0.27, 0.32), "dark": Color(0.05, 0.05, 0.06),
			"belt": Color(0.22, 0.15, 0.1), "buckle": Color(0.82, 0.66, 0.26), "emblem": Color(0.85, 0.7, 0.28),
			"trim": Color(0.82, 0.66, 0.26)},
		"patterns": {"sleeve": "mail", "legs": "mail"},
		"helm": "great", "surcoat": true, "pauldrons": true, "plates": true,
	},
}

const UV_SCALE := 1.5
static var bevel_scale := 1.0   # 0 makes plain cubes (the voxel look)
const NO_EDGE := ["dark", "eye_white", "iris", "rivet"]   # too small or too dark to wear light at the edges
const OUTLINE := """
shader_type spatial;
render_mode cull_front, unshaded;
uniform vec4 colour : source_color = vec4(0.07, 0.05, 0.05, 1.0);
uniform float width = 0.0055;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = colour.rgb; }
"""


## 'outline' draws a thin dark line round every piece (the mesh again, pushed out, back faces only).
## 'changes' overrides the outfit (colours merge; "head" and "hands" size them), 'style_changes' the
## style ("edge_light": how much the bevels wear light).
static func dress(skel: Skeleton3D, outfit: String, outline := false, changes := {}, style_changes := {}) -> MeshInstance3D:
	var o: Dictionary = PolyBody.merged(OUTFITS[outfit], changes)
	var m = PolyBody.Mesher.new(skel, PolyBody.merged(STYLE, style_changes), o, outfit == "knight")
	_body(m, o)
	for side in ["l", "r"]:
		_arm(m, o, side)
		_leg(m, o, side)
	_head(m, o)
	_helm(m, o)
	_gear(m, o)
	var mi: MeshInstance3D = m.build()
	if outline:
		var sh := Shader.new()
		sh.code = OUTLINE
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mi.material_overlay = mat
	return mi


## A block with its edges and corners cut off, held by one bone (or by given weights).
static func block(m, key: String, centre: Vector3, half: Vector3, hold: Variant, bevel := 0.012, turn := Basis.IDENTITY) -> void:
	var weight: Array = m.w([[hold, 1]]) if hold is String else hold
	var b := minf(bevel * bevel_scale, minf(half.x, minf(half.y, half.z)) * 0.8)
	var pt := func(s: Vector3i, full: int) -> Vector3:
		var v := Vector3(s.x * (half.x - b), s.y * (half.y - b), s.z * (half.z - b))
		v[full] = float(s[full]) * half[full]
		return v
	var edge_key := key if key in NO_EDGE else key + "#edge"
	# each face is mapped flat across its own two axes, so a texture lies square on it
	var put := func(locals: Array, on: String, facing: int) -> void:
		var ps := []
		var uvs := []
		var ws := []
		for l in locals:
			ps.append(centre + turn * l)
			var uv := Vector2(l.x + l.z, l.y)
			match facing:
				0:
					uv = Vector2(l.z, l.y)
				1:
					uv = Vector2(l.x, l.z)
				2:
					uv = Vector2(l.x, l.y)
			uvs.append(uv * UV_SCALE * 10.0)
			ws.append(weight)
		m.tri(on, ps, ws, uvs, centre)
	for axis in 3:
		for s in [-1, 1]:
			var q := []
			for ab in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var sv := Vector3i.ZERO
				sv[axis] = s
				sv[(axis + 1) % 3] = ab[0]
				sv[(axis + 2) % 3] = ab[1]
				q.append(pt.call(sv, axis))
			put.call([q[0], q[1], q[2]], key, axis)
			put.call([q[0], q[2], q[3]], key, axis)
	for i in 3:
		var j := (i + 1) % 3
		var k := (i + 2) % 3
		for si in [-1, 1]:
			for sj in [-1, 1]:
				var a := Vector3i.ZERO
				a[i] = si
				a[j] = sj
				a[k] = -1
				var c := a
				c[k] = 1
				put.call([pt.call(a, i), pt.call(c, i), pt.call(c, j)], edge_key, -1)
				put.call([pt.call(a, i), pt.call(c, j), pt.call(a, j)], edge_key, -1)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				var sv := Vector3i(sx, sy, sz)
				put.call([pt.call(sv, 0), pt.call(sv, 1), pt.call(sv, 2)], edge_key, -1)


static func _body(m, o: Dictionary) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s1: Vector3 = m.at("spine_01")
	var s3: Vector3 = m.at("spine_03")
	var nk: Vector3 = m.at("neck_01")
	block(m, "legs", Vector3(0, 0.95, pel.z + 0.01), Vector3(0.15, 0.08, 0.105), "pelvis")
	block(m, "shirt", Vector3(0, 1.1, s1.z + 0.02), Vector3(0.162, 0.085, 0.112), "spine_01", 0.018)
	block(m, "shirt", Vector3(0, 1.3, s3.z + 0.015), Vector3(0.2, 0.15, 0.13), "spine_03", 0.03)
	block(m, "skin", nk + Vector3(0, 0.03, 0.015), Vector3(0.06, 0.05, 0.06), "neck_01")


static func _arm(m, o: Dictionary, side: String) -> void:
	var sign := 1.0 if side == "l" else -1.0
	var ua: Vector3 = m.at("upperarm_" + side)
	var la: Vector3 = m.at("lowerarm_" + side)
	var hn: Vector3 = m.at("hand_" + side)
	var d: Vector3 = (m.at("middle_01_" + side) - hn).normalized()
	block(m, "sleeve", ua.lerp(la, 0.5) + Vector3(0, 0, 0.005), Vector3(0.135, 0.075, 0.078), "upperarm_" + side, 0.018)
	block(m, "forearm", la.lerp(hn, 0.5), Vector3(0.125, 0.07, 0.072), "lowerarm_" + side, 0.018)
	var hand: String = "hand_" + side
	var k: float = o.get("hands", 1.0)
	block(m, "hand", hn + d * 0.075 * k, Vector3(0.075, 0.075, 0.068) * k, hand, 0.018 * k)                     # palm
	for i in 4:
		block(m, "hand", hn + (d * 0.16 + Vector3(0, -0.012, -0.048 + i * 0.032)) * k, Vector3(0.022, 0.058, 0.0145) * k, hand, 0.006 * k)   # fingers
	block(m, "hand", hn + (d * 0.085 + Vector3(0, 0.03, 0.075)) * k, Vector3(0.045, 0.026, 0.02) * k, hand, 0.008 * k)                      # thumb
	if o.get("plates", false):
		block(m, "metal", la + Vector3(0, 0.0, -0.075), Vector3(0.05, 0.05, 0.022), "lowerarm_" + side, 0.012)               # couter
		block(m, "metal", hn - d * 0.015, Vector3(0.03, 0.085, 0.085), hand, 0.012)                                           # gauntlet cuff


static func _leg(m, o: Dictionary, side: String) -> void:
	var th: Vector3 = m.at("thigh_" + side)
	var ca: Vector3 = m.at("calf_" + side)
	var ft: Vector3 = m.at("foot_" + side)
	block(m, "legs", th.lerp(ca, 0.5) + Vector3(0, 0, 0.01), Vector3(0.09, 0.215, 0.097), "thigh_" + side, 0.018)
	block(m, "legs", ca.lerp(ft, 0.45), Vector3(0.08, 0.2, 0.087), "calf_" + side, 0.018)
	block(m, "cuff", ft + Vector3(0, 0.135, -0.005), Vector3(0.092, 0.032, 0.098), "calf_" + side, 0.012)
	block(m, "boots", Vector3(ft.x, 0.07, ft.z + 0.05), Vector3(0.092, 0.06, 0.145), "foot_" + side, 0.02)
	block(m, "sole", Vector3(ft.x, 0.014, ft.z + 0.05), Vector3(0.097, 0.014, 0.15), "foot_" + side, 0.006)
	if o.get("plates", false):
		block(m, "metal", ca + Vector3(0, 0.0, 0.1), Vector3(0.07, 0.065, 0.025), "calf_" + side, 0.012)                      # poleyn


## The head: a big block with the face carved on its front (eyes with a glint, brows, nose,
## moustache, mouth).
static func _head(m, o: Dictionary) -> void:
	var s: float = o.get("head", 1.0)
	var hc: Vector3 = head_centre(m, s)
	block(m, "skin", hc, Vector3(0.15, 0.16, 0.145) * s, "Head", 0.03 * s)
	if o.get("helm", "") == "great":
		return
	var f := 0.145
	for sd in [-1.0, 1.0]:
		hblock(m, hc, s, "dark", Vector3(sd * 0.055, 0.0, f - 0.001), Vector3(0.042, 0.037, 0.006), 0.003)        # socket rim
		hblock(m, hc, s, "eye_white", Vector3(sd * 0.055, -0.002, f + 0.003), Vector3(0.034, 0.029, 0.006), 0.004)
		hblock(m, hc, s, "iris", Vector3(sd * 0.05, -0.005, f + 0.009), Vector3(0.02, 0.023, 0.004), 0.003)
		hblock(m, hc, s, "eye_white", Vector3(sd * 0.044, 0.007, f + 0.014), Vector3(0.006, 0.006, 0.002), 0.001)
		hblock(m, hc, s, "hair", Vector3(sd * 0.057, 0.05, f + 0.008), Vector3(0.05, 0.015, 0.012), 0.004)
		hblock(m, hc, s, "skin", Vector3(sd * 0.153, -0.01, -0.01), Vector3(0.012, 0.03, 0.025), 0.004)
	hblock(m, hc, s, "skin", Vector3(0, -0.035, f + 0.018), Vector3(0.027, 0.048, 0.022), 0.008)
	hblock(m, hc, s, "dark", Vector3(0, -0.125, f + 0.002), Vector3(0.05, 0.016, 0.005), 0.003)                 # mouth
	hblock(m, hc, s, "eye_white", Vector3(0, -0.119, f + 0.005), Vector3(0.04, 0.006, 0.004), 0.002)            # teeth
	if o.get("moustache", false):
		hblock(m, hc, s, "hair", Vector3(0, -0.087, f + 0.008), Vector3(0.082, 0.016, 0.01), 0.005)
		for sd in [-1.0, 1.0]:
			hblock(m, hc, s, "hair", Vector3(sd * 0.076, -0.118, f + 0.008), Vector3(0.016, 0.03, 0.01), 0.005)


static func head_centre(m, s := 1.0) -> Vector3:
	return m.at("Head") + Vector3(0, 0.135, 0.025) * s


## Stepped helmets made of slabs: the nasal helm leaves the face open; the great helm closes it.
static func _helm(m, o: Dictionary) -> void:
	var s: float = o.get("head", 1.0)
	var hc: Vector3 = head_centre(m, s)
	match o.get("helm", ""):
		"nasal":
			hblock(m, hc, s, "metal", Vector3(0, 0.13, -0.005), Vector3(0.168, 0.05, 0.163), 0.014)        # crown
			hblock(m, hc, s, "metal", Vector3(0, 0.19, -0.01), Vector3(0.145, 0.02, 0.14), 0.01)           # second step
			hblock(m, hc, s, "metal", Vector3(0, 0.205, -0.005), Vector3(0.028, 0.018, 0.168), 0.008)      # ridge
			hblock(m, hc, s, "metal", Vector3(0, 0.072, 0.152), Vector3(0.168, 0.024, 0.02), 0.01)         # brow band
			for sd in [-1.0, 1.0]:
				hblock(m, hc, s, "metal", Vector3(sd * 0.163, -0.01, -0.012), Vector3(0.022, 0.135, 0.152), 0.01)   # cheek guards
			hblock(m, hc, s, "metal", Vector3(0, -0.01, -0.158), Vector3(0.168, 0.135, 0.022), 0.01)       # back plate
			hblock(m, hc, s, "metal", Vector3(0, 0.01, 0.17), Vector3(0.022, 0.062, 0.014), 0.008)          # nasal
			for i in 6:
				hblock(m, hc, s, "rivet", Vector3(-0.15 + i * 0.06, 0.072, 0.174), Vector3(0.008, 0.008, 0.004), 0.002)
			for i in 7:
				hblock(m, hc, s, "rivet", Vector3(0.186, -0.13 + i * 0.04, -0.15), Vector3(0.004, 0.009, 0.009), 0.002)   # the riveted back edge
		"great":
			hblock(m, hc, s, "metal", Vector3(0, 0.02, 0.0), Vector3(0.172, 0.19, 0.168), 0.02)
			hblock(m, hc, s, "metal", Vector3(0, 0.218, -0.005), Vector3(0.15, 0.02, 0.148), 0.01)
			hblock(m, hc, s, "dark", Vector3(0, 0.035, 0.169), Vector3(0.135, 0.015, 0.004), 0.003)        # eye slit
			for y in [0.064, 0.006]:
				hblock(m, hc, s, "trim", Vector3(0, y, 0.171), Vector3(0.15, 0.009, 0.005), 0.003)
			hblock(m, hc, s, "trim", Vector3(0, -0.07, 0.171), Vector3(0.02, 0.07, 0.005), 0.004)
			hblock(m, hc, s, "trim", Vector3(0, 0.13, 0.171), Vector3(0.02, 0.058, 0.005), 0.004)
			for i in 3:
				for j in 4:
					hblock(m, hc, s, "dark", Vector3(0.06 + i * 0.026, -0.03 - j * 0.028, 0.17), Vector3(0.006, 0.006, 0.003), 0.001)   # breaths
			for i in 9:
				hblock(m, hc, s, "rivet", Vector3(-0.16 + i * 0.04, -0.15, 0.172), Vector3(0.007, 0.007, 0.004), 0.002)


static func _gear(m, o: Dictionary) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s3: Vector3 = m.at("spine_03")
	var chest_front := s3.z + 0.015 + 0.13
	block(m, "belt", Vector3(0, 1.025, pel.z + 0.02), Vector3(0.172, 0.03, 0.122), "pelvis", 0.008)
	block(m, "buckle", Vector3(0, 1.025, pel.z + 0.147), Vector3(0.03, 0.034, 0.008), "pelvis", 0.004)
	if o.get("sash", false):
		for face in [1.0, -1.0]:
			var turn := Basis(Vector3.BACK, 0.62 * face)
			var z: float = s3.z + 0.015 + face * 0.132
			block(m, "sash", Vector3(0, 1.27, z), Vector3(0.036, 0.24, 0.01), "spine_03", 0.005, turn)
			if face > 0:
				for bar in [[Vector3(0, 0.038, 0), Vector3(0.045, 0.009, 0.007)], [Vector3(0, -0.038, 0), Vector3(0.045, 0.009, 0.007)],
						[Vector3(0.038, 0, 0), Vector3(0.009, 0.045, 0.007)], [Vector3(-0.038, 0, 0), Vector3(0.009, 0.045, 0.007)]]:
					block(m, "buckle", Vector3(0, 1.27, z + 0.008) + turn * bar[0], bar[1], "spine_03", 0.003, turn)
	if o.get("mail_skirt", false):
		var rows := [0.955, 0.907, 0.859, 0.811]
		var count := 24
		for r in rows.size():
			var flare := 1.0 + 0.05 * r
			for i in count:
				var a: float = TAU * (float(i) + (0.5 if r % 2 == 1 else 0.0)) / float(count)
				var turn := Basis(Vector3.UP, a)
				var at: Vector3 = Vector3(sin(a) * 0.212 * flare, rows[r], pel.z + 0.02 + cos(a) * 0.16 * flare)
				block(m, "metal", at, Vector3(0.024, 0.023, 0.012), "pelvis", 0.005, turn)
				block(m, "dark", at + turn * Vector3(0, 0, 0.011), Vector3(0.009, 0.009, 0.002), "pelvis", 0.001, turn)
	if o.get("surcoat", false):
		block(m, "shirt", Vector3(0, 1.3, s3.z + 0.015), Vector3(0.205, 0.152, 0.134), "spine_03", 0.03)
		var hang: Array = m.w([["pelvis", 0.5], ["thigh_l", 0.25], ["thigh_r", 0.25]])
		for face in [1.0, -1.0]:
			block(m, "shirt", Vector3(0, 0.8, pel.z + 0.02 + face * 0.122), Vector3(0.16, 0.21, 0.016), hang, 0.008)
			block(m, "trim", Vector3(0, 0.6, pel.z + 0.02 + face * 0.124), Vector3(0.162, 0.012, 0.017), hang, 0.004)
		block(m, "emblem", Vector3(0, 1.3, chest_front + 0.006), Vector3(0.02, 0.1, 0.006), "spine_03", 0.004)
		block(m, "emblem", Vector3(0, 1.33, chest_front + 0.007), Vector3(0.075, 0.02, 0.006), "spine_03", 0.004)
	if o.get("pauldrons", false):
		for side in ["l", "r"]:
			var sign := 1.0 if side == "l" else -1.0
			var ua: Vector3 = m.at("upperarm_" + side)
			block(m, "metal", ua + Vector3(sign * 0.01, 0.088, 0.0), Vector3(0.105, 0.03, 0.105), "upperarm_" + side, 0.012)
			block(m, "metal", ua + Vector3(sign * 0.06, 0.035, 0.0), Vector3(0.075, 0.048, 0.1), "upperarm_" + side, 0.012)
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				block(m, "rivet", ua + Vector3(sign * 0.01 + c.x * 0.08, 0.12, c.y * 0.08), Vector3(0.008, 0.004, 0.008), "upperarm_" + side, 0.002)


## A chunky block sword laid out like the game's (grip at the origin, blade up its local +Y), so
## it hangs in the hand at the same angle.
static func sword() -> Node3D:
	var root := Node3D.new()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.7, 0.72, 0.76)
	steel.metallic = 0.45
	steel.roughness = 0.5
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.42, 0.44, 0.5)
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.45, 0.33, 0.26)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.72, 0.58, 0.3)
	brass.metallic = 0.4
	for part in [[Vector3(0.045, 0.62, 0.026), Vector3(0, 0.43, 0), steel], [Vector3(0.012, 0.56, 0.028), Vector3(0, 0.42, 0), dark],
			[Vector3(0.032, 0.05, 0.022), Vector3(0, 0.765, 0), steel], [Vector3(0.018, 0.04, 0.018), Vector3(0, 0.805, 0), steel],
			[Vector3(0.17, 0.034, 0.05), Vector3(0, 0.1, 0), brass], [Vector3(0.042, 0.15, 0.042), Vector3(0, 0.01, 0), leather],
			[Vector3(0.06, 0.05, 0.06), Vector3(0, -0.085, 0), brass]]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mi.mesh = box
		mi.position = part[1]
		mi.material_override = part[2]
		root.add_child(mi)
	return root


## A block on the head, placed and sized with the head (a smaller head scales its face and helm).
static func hblock(m, hc: Vector3, s: float, key: String, at: Vector3, half: Vector3, bevel: float) -> void:
	block(m, key, hc + at * s, half * s, "Head", bevel * s)
