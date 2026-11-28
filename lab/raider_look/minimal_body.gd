extends RefCounted
## Minimal diorama soldiers: faceless round heads, plain bodies, a cape and a simple helm in strong
## side colours; read by silhouette and colour, not by detail. Built on our skeleton with the
## shared mesher.

const PolyBody := preload("res://lab/raider_look/poly_body.gd")
const STYLE := {"limb": 6, "body": 8, "round": 10, "flat": false, "grain": false, "detail": false,
	"girth": 1.08, "chest": 1.05, "head": 1.18, "hand": 1.2, "foot": 1.1}

const OUTFITS := {
	"raider": {"colours": {"body": Color(0.33, 0.29, 0.26), "legs": Color(0.2, 0.18, 0.17), "cape": Color(0.66, 0.13, 0.1),
		"metal": Color(0.46, 0.48, 0.52), "skin": Color(0.92, 0.76, 0.62), "mark": Color(0.66, 0.13, 0.1)}, "helm": "cap"},
	"knight": {"colours": {"body": Color(0.9, 0.88, 0.82), "legs": Color(0.32, 0.32, 0.35), "cape": Color(0.16, 0.26, 0.56),
		"metal": Color(0.72, 0.74, 0.78), "skin": Color(0.92, 0.76, 0.62), "mark": Color(0.7, 0.12, 0.1)}, "helm": "pot", "cross": true},
}


static func dress(skel: Skeleton3D, outfit: String) -> MeshInstance3D:
	var o: Dictionary = OUTFITS[outfit]
	var m = PolyBody.Mesher.new(skel, STYLE, o, false)
	var pel: Vector3 = m.at("pelvis")
	var s1: Vector3 = m.at("spine_01")
	var s3: Vector3 = m.at("spine_03")
	var nk: Vector3 = m.at("neck_01")
	var hd: Vector3 = m.at("Head")
	var bones := ["pelvis", "spine_01", "spine_03", "spine_03", "neck_01"]
	var hold := func(p: Vector3, k: int, _n: int) -> Array:
		if k <= 1:
			var left := clampf(0.5 + p.x / 0.14, 0.0, 1.0)
			var down := 1.0 - float(k)
			return m.w([["pelvis", 1.0 - 0.7 * down], ["thigh_l", 0.7 * down * left], ["thigh_r", 0.7 * down * (1.0 - left)]])
		return m.w([[bones[k - 2], 1]])
	m.tube("body", [Vector3(0, 0.72, pel.z + 0.02), Vector3(0, 0.9, pel.z + 0.02), pel + Vector3(0, 0, 0.02), s1 + Vector3(0, 0, 0.02), s3 + Vector3(0, 0, 0.02), Vector3(0, 1.47, nk.z + 0.03), Vector3(0, 1.52, nk.z + 0.02)],
		[Vector2(0.22, 0.16), Vector2(0.19, 0.14), Vector2(0.17, 0.12), Vector2(0.165, 0.115), Vector2(0.185, 0.12), Vector2(0.16, 0.1), Vector2(0.07, 0.065)],
		hold, 8, true, false)
	if o.get("cross", false):
		m.box("mark", Vector3(0, 1.26, s3.z + 0.14), Vector3(0.02, 0.09, 0.006), m.w([["spine_03", 1]]))
		m.box("mark", Vector3(0, 1.29, s3.z + 0.141), Vector3(0.065, 0.02, 0.006), m.w([["spine_03", 1]]))
	var base := hd + Vector3(0, -0.02, 0.015)
	var head: Array = m.w([["Head", 1]])
	m.lathe("skin", base, Vector3.UP, m.scaled([Vector2(0.05, 0.0), Vector2(0.085, 0.04), Vector2(0.098, 0.11), Vector2(0.09, 0.18), Vector2(0.055, 0.23), Vector2(0.0, 0.25)], 1.18), 10, head)
	match o.helm:
		"cap":
			m.lathe("metal", base + Vector3(0, 0.15, 0), Vector3.UP, [Vector2(0.122, 0.0), Vector2(0.12, 0.05), Vector2(0.09, 0.11), Vector2(0.0, 0.145)], 10, head)
		"pot":
			m.lathe("metal", base + Vector3(0, -0.01, 0), Vector3.UP, [Vector2(0.128, 0.0), Vector2(0.13, 0.27), Vector2(0.0, 0.29)], 10, head)
			m.box("legs", base + Vector3(0, 0.16, 0.13), Vector3(0.09, 0.012, 0.01), head)
	m.lathe("cape", Vector3(0, 1.5, s3.z - 0.02), Vector3.DOWN, [Vector2(0.17, 0.0), Vector2(0.24, 0.18), Vector2(0.28, 0.55), Vector2(0.3, 0.8)], 10,
		m.w([["spine_03", 0.6], ["spine_01", 0.4]]), Vector2(1.0, 1.0), Vector2(PI * 1.5 - 1.3, PI * 1.5 + 1.3))
	for side in ["l", "r"]:
		var ua: Vector3 = m.at("upperarm_" + side)
		var la: Vector3 = m.at("lowerarm_" + side)
		var hn: Vector3 = m.at("hand_" + side)
		m.tube("body", [ua, la, hn], [Vector2(0.06, 0.06), Vector2(0.05, 0.05), Vector2(0.042, 0.042)],
			[m.w([["upperarm_" + side, 1]]), m.w([["upperarm_" + side, 0.5], ["lowerarm_" + side, 0.5]]), m.w([["lowerarm_" + side, 1]])], 6, false, false)
		var d: Vector3 = (m.at("middle_01_" + side) - hn).normalized()
		m.lathe("skin", hn + d * 0.02, d, [Vector2(0.04, 0.0), Vector2(0.055, 0.04), Vector2(0.0, 0.1)], 8, m.w([["hand_" + side, 1]]))
		var th: Vector3 = m.at("thigh_" + side)
		var ca: Vector3 = m.at("calf_" + side)
		var ft: Vector3 = m.at("foot_" + side)
		m.tube("legs", [th, ca, ft + Vector3(0, 0.04, 0)], [Vector2(0.075, 0.08), Vector2(0.055, 0.058), Vector2(0.045, 0.048)],
			[m.w([["thigh_" + side, 1]]), m.w([["thigh_" + side, 0.5], ["calf_" + side, 0.5]]), m.w([["calf_" + side, 1]])], 6, false, false)
		m.box("legs", Vector3(ft.x, 0.04, ft.z + 0.04), Vector3(0.05, 0.04, 0.09), m.w([["foot_" + side, 1]]))
	return m.build()
