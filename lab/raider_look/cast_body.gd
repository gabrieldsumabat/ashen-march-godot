extends RefCounted
## The whole cast in the D10 look (heroic faceted low-poly, dark-fantasy colours): every fighter kind
## in each faction's colours, and the camp's traders. Each man is the faceted undersuit and head
## (lowpoly_body.gd) with pieces laid over it, chosen by his entry:
##   helm   great | open | kettle | coif_kettle | spike | hood | kerchief | tonsure | hair | ""
##   body   any of: plate (the heroic plate, refstyle_body.gd), leather, gambeson, rags, robe, tabard,
##          fur, apron, sash, bare_arms
##   weapon what Sword.new builds; clip the idle he stands in.

const PolyBody := preload("res://lab/raider_look/poly_body.gd")
const LowPoly := preload("res://lab/raider_look/lowpoly_body.gd")
const RefStyle := preload("res://lab/raider_look/refstyle_body.gd")
const Armour2 := preload("res://lab/raider_look/armour2.gd")
const GreatHelm := preload("res://lab/raider_look/great_helm.gd")
const STYLE := {"limb": 6, "body": 8, "round": 8, "flat": true, "grain": false, "detail": false,
	"girth": 1.0, "chest": 1.0, "head": 1.0, "hand": 1.0, "foot": 1.0}

const HOST := Color(0.49, 0.14, 0.125)      # the Duke's Host livery, FactionDb "7c2420"
const ORDER := Color(0.84, 0.86, 0.88)      # the Order of the White Hart, "d6dbe0"
const MAMLUK := Color(0.79, 0.64, 0.15)     # the Sultan's Mamluks, "c9a227"

const BASE := {"skin": Color(0.87, 0.68, 0.56), "beard": Color(0.36, 0.22, 0.12), "hair": Color(0.32, 0.2, 0.11),
	"dark": Color(0.05, 0.05, 0.06), "under": Color(0.2, 0.18, 0.17), "metal": Color(0.36, 0.37, 0.4),
	"metal_dark": Color(0.22, 0.22, 0.24), "trim": Color(0.55, 0.08, 0.08), "leather": Color(0.26, 0.17, 0.11),
	"glove": Color(0.16, 0.12, 0.1), "boot": Color(0.24, 0.16, 0.11), "buckle": Color(0.7, 0.6, 0.35),
	"cloth": Color(0.4, 0.33, 0.24), "strap": Color(0.32, 0.21, 0.13), "fur": Color(0.3, 0.24, 0.18),
	"robe": Color(0.3, 0.24, 0.18), "robe_light": Color(0.7, 0.63, 0.5), "mantle": Color(0.3, 0.2, 0.13),
	"livery": HOST, "mark": Color(0.85, 0.72, 0.35), "apron": Color(0.76, 0.7, 0.58), "turban": Color(0.85, 0.8, 0.68),
	"linen": Color(0.84, 0.79, 0.68), "fur_dark": Color(0.17, 0.13, 0.1), "hose": Color(0.24, 0.2, 0.16), "cloak": Color(0.3, 0.1, 0.09), "cloak_in": Color(0.16, 0.08, 0.07),
	"patch": Color(0.3, 0.25, 0.2), "bead_a": Color(0.75, 0.12, 0.1), "bead_b": Color(0.18, 0.32, 0.75), "bead_c": Color(0.92, 0.65, 0.2),
	"pack": Color(0.42, 0.28, 0.16), "blanket": Color(0.48, 0.42, 0.3), "pot": Color(0.5, 0.3, 0.18)}

## kind -> outfit. Factions vary them by colour (see FACTION).
const MEN := {
	"levy": {"name": "Levy", "helm": "kettle", "body": ["breeches", "quilted", "wraps", "kit"], "weapon": "spear", "clip": "mx/idle", "cloth_livery": true,
		"colours": {"under": Color(0.26, 0.22, 0.18)}, "beard": true, "bulk": 1.05},
	"thrall": {"name": "Thrall", "helm": "hair", "body": ["breeches", "rags", "sleeves", "patches", "fur_collar", "wraps", "kit"], "weapon": "axe", "clip": "mx/axe_idle",
		"colours": {"cloth": Color(0.52, 0.47, 0.38), "under": Color(0.22, 0.19, 0.16), "hair": Color(0.2, 0.15, 0.11), "beard": Color(0.2, 0.15, 0.11),
			"hose": Color(0.19, 0.15, 0.11), "fur": Color(0.44, 0.42, 0.38), "fur_dark": Color(0.26, 0.25, 0.23), "patch": Color(0.33, 0.26, 0.19), "strap": Color(0.36, 0.3, 0.22)}, "bulk": 0.95},
	"marauder": {"name": "Marauder", "helm": "hood", "body": ["leather", "fur"], "weapon": "axe", "clip": "mx/axe_idle",
		"colours": {"mantle": Color(0.22, 0.2, 0.18), "robe_light": Color(0.34, 0.28, 0.22)}, "bulk": 1.12, "hands": 1.2},
	"raider": {"name": "Raider", "helm": "open", "body": ["plate"], "weapon": "sword", "clip": "mx/idle", "plate": "raider",
		"bulk": 1.22, "hands": 1.3},
	"halberdier": {"name": "Halberdier", "helm": "coif_kettle", "body": ["gambeson", "leather", "tabard"], "weapon": "halberd", "clip": "mx/idle",
		"colours": {"cloth": Color(0.3, 0.28, 0.26)}, "bulk": 1.12, "hands": 1.2},
	"knight": {"name": "Knight", "helm": "great", "body": ["plate2", "cloak", "livery_skirt"], "weapon": "greatsword", "clip": "mx/idle", "plate": "knight", "legs": "metal", "head": 1.16,
		"bulk": 1.3, "hands": 1.42, "scale": 1.12},
}

## faction -> colour changes for its men.
const FACTION := {
	"host": {"livery": HOST, "trim": Color(0.55, 0.08, 0.08), "mark": Color(0.85, 0.72, 0.35)},
	"bandits": {"livery": Color(0.28, 0.25, 0.2), "trim": Color(0.45, 0.42, 0.38), "metal": Color(0.3, 0.22, 0.16), "metal_dark": Color(0.2, 0.14, 0.1)},
	"order": {"livery": ORDER, "trim": Color(0.62, 0.64, 0.68), "mark": Color(0.62, 0.08, 0.07), "metal": Color(0.55, 0.57, 0.6), "metal_dark": Color(0.36, 0.37, 0.4)},
	"mamluks": {"livery": MAMLUK, "trim": MAMLUK, "mark": Color(0.2, 0.3, 0.55), "cloth": Color(0.82, 0.76, 0.6), "turban": Color(0.92, 0.9, 0.84)},
}

const TRADERS := {
	"maud": {"name": "Maud, keeps the survivors", "helm": "kerchief", "body": ["robe", "apron"], "beard": false, "straps": false, "clip": "Idle_Rail", "robe_to": 0.1,
		"colours": {"robe": Color(0.42, 0.18, 0.14), "robe_light": Color(0.42, 0.18, 0.14), "mantle": Color(0.36, 0.16, 0.12), "hair": Color(0.7, 0.68, 0.64),
			"beard": Color(0.55, 0.53, 0.5), "under": Color(0.36, 0.16, 0.12)}, "bulk": 0.95},
	"ysolde": {"name": "Ysolde, pedlar", "helm": "kerchief", "body": ["robe", "shawl", "sash", "beads", "braid", "pack"], "beard": false, "straps": false,
		"clip": "Idle_Lantern", "robe_to": 0.2,
		"colours": {"robe": Color(0.13, 0.3, 0.3), "robe_light": Color(0.42, 0.3, 0.13), "mantle": Color(0.36, 0.11, 0.1), "linen": Color(0.3, 0.09, 0.1), "pack": Color(0.28, 0.19, 0.11),
			"hair": Color(0.5, 0.22, 0.1), "beard": Color(0.32, 0.14, 0.07), "livery": Color(0.62, 0.14, 0.1), "under": Color(0.25, 0.14, 0.1),
			"strap": Color(0.36, 0.24, 0.14), "fur": Color(0.36, 0.11, 0.1), "fur_dark": Color(0.26, 0.08, 0.07)}, "bulk": 0.94},
	"osric": {"name": "Osric, the smith", "helm": "hair", "body": ["gambeson", "apron", "bare_arms"], "weapon": "hammer", "clip": "Idle_Rail",
		"colours": {"cloth": Color(0.3, 0.26, 0.22), "apron": Color(0.3, 0.2, 0.13), "hair": Color(0.15, 0.12, 0.1), "beard": Color(0.22, 0.15, 0.1)},
		"bulk": 1.3, "hands": 1.35, "scale": 1.04},
	"anselm": {"name": "Brother Anselm, infirmarer", "helm": "tonsure", "body": ["robe", "sash"], "straps": false, "clip": "Idle_Rail", "robe_to": 0.08,
		"colours": {"robe": Color(0.18, 0.15, 0.13), "robe_light": Color(0.18, 0.15, 0.13), "mantle": Color(0.24, 0.2, 0.16), "hair": Color(0.5, 0.45, 0.4),
			"beard": Color(0.5, 0.45, 0.4), "under": Color(0.18, 0.15, 0.13), "strap": Color(0.62, 0.55, 0.4)}},
	"brand": {"name": "Sergeant Brand, quartermaster", "helm": "hair", "body": ["gambeson", "leather"], "weapon": "sword", "clip": "mx/idle",
		"colours": {"cloth": Color(0.3, 0.32, 0.28), "hair": Color(0.62, 0.6, 0.56), "beard": Color(0.62, 0.6, 0.56)}, "bulk": 1.15, "hands": 1.2},
}


## The outfit for a kind in a faction, or a trader: the entry with colours merged in.
static func outfit(kind: String, faction := "host") -> Dictionary:
	var entry: Dictionary = (TRADERS[kind] if TRADERS.has(kind) else MEN[kind]).duplicate(true)
	var colours: Dictionary = BASE.duplicate()
	if not TRADERS.has(kind):
		colours.merge(FACTION.get(faction, {}), true)
	colours.merge(entry.get("colours", {}), true)
	if entry.get("plate", "") != "":
		var plate: Dictionary = RefStyle.OUTFITS["plate:" + str(entry.plate)].colours.duplicate()
		plate.merge(FACTION.get(faction, {}), true)
		if faction == "host":
			plate.merge({"under": Color(0.09, 0.09, 0.1), "metal": Color(0.3, 0.31, 0.34), "metal_dark": Color(0.19, 0.19, 0.21)} if entry.plate == "knight"
				else {"under": Color(0.12, 0.1, 0.09), "metal": Color(0.3, 0.22, 0.16), "metal_dark": Color(0.2, 0.14, 0.1), "leather": Color(0.18, 0.12, 0.08)}, true)
		for key in plate:
			colours[key] = plate[key]
		if entry.plate == "raider" and faction != "host":
			colours["trim"] = FACTION.get(faction, {}).get("trim", colours.trim)
	if entry.get("cloth_livery", false):
		colours["cloth"] = (colours.livery as Color).lerp(Color(0.36, 0.3, 0.23), 0.5)   # a padded coat in his side's colour, faded
	if kind == "knight":
		colours["cloak"] = (colours.livery as Color).darkened(0.25)
		colours["cloak_in"] = (colours.livery as Color).darkened(0.6)
		if faction == "order":
			entry["body"] = ["plate2", "tabard", "cloak"]    # the White Hart keep their white tabard and cross
	entry["colours"] = colours
	if faction == "mamluks" and str(entry.get("helm", "")) in ["kettle", "coif_kettle", "open"]:
		entry["helm"] = "spike"    # the Sultan's men: a spiked helm wound with a turban
	return entry


static func dress(skel: Skeleton3D, o: Dictionary) -> MeshInstance3D:
	var m = PolyBody.Mesher.new(skel, STYLE, o, false)
	LowPoly._under(m, o)
	var helm := str(o.get("helm", ""))
	var face := o.duplicate()
	face["helm"] = helm if helm in ["great", "open"] else ""
	face["own_helm"] = helm == "great"
	LowPoly._head(m, face)
	var body: Array = o.get("body", [])
	for part in body:
		match part:
			"plate":
				RefStyle._plate(m, o)
			"leather":
				var lo := o.duplicate()
				lo["breastplate"] = "leather"
				lo["pauldrons"] = "leather"
				lo["vambraces"] = "leather"
				LowPoly._torso_kit(m, lo)
				for side in ["l", "r"]:
					LowPoly._arm_kit(m, lo, side)
					LowPoly._leg_kit(m, lo, side)
			"gambeson":
				_gambeson(m, o)
			"rags":
				_rags(m)
			"robe":
				var ro := o.duplicate()
				ro["helm"] = "hood" if helm == "hood" else "none"
				RefStyle._cloth(m, ro)
			"tabard":
				_tabard(m, o)
			"fur":
				_fur(m)
			"apron":
				_apron(m)
			"sash":
				_sash(m)
			"bare_arms":
				_bare_arms(m)
			"plate2":
				var po := o.duplicate()
				po["plate_key"] = "leather" if str(o.get("plate", "")) == "raider" else "metal"
				Armour2.plate(m, po)
			"quilted":
				Armour2.quilted(m, o)
			"cloak":
				Armour2.cloak(m, o, 0.62)
			"fur_collar":
				Armour2.fur_collar(m, o)
			"wraps":
				Armour2.wraps(m, o)
			"kit":
				Armour2.belt_kit(m, o)
			"livery_skirt":
				Armour2.livery_skirt(m, o)
			"sleeves":
				_sleeves(m)
			"breeches":
				_breeches(m, o)
			"patches":
				_patches(m)
			"shawl":
				_shawl(m)
			"beads":
				_beads(m)
			"braid":
				_braid(m)
			"pack":
				_pack(m)
	_helm(m, helm, o)
	if helm == "great":
		GreatHelm.build(m, m.at("Head") + Vector3(0, -0.015, 0.02), float(o.get("head", 1.0)), str(o.get("great", "flat")))
	return m.build()


## Long cloth sleeves over the arms, loose and rolled at the wrist.
static func _sleeves(m) -> void:
	for side in ["l", "r"]:
		var ua: Vector3 = m.at("upperarm_" + side)
		var la: Vector3 = m.at("lowerarm_" + side)
		var hn: Vector3 = m.at("hand_" + side)
		var sign := 1.0 if side == "l" else -1.0
		m.tube("cloth", [ua + Vector3(-sign * 0.05, 0, 0.02), ua.lerp(la, 0.5), la], [Vector2(0.07, 0.07), Vector2(0.066, 0.066), Vector2(0.058, 0.06)],
			[m.w([["upperarm_" + side, 0.7], ["clavicle_" + side, 0.3]]), m.w([["upperarm_" + side, 1]]), m.w([["upperarm_" + side, 0.5], ["lowerarm_" + side, 0.5]])], 7, false, false)
		m.tube("cloth", [la, la.lerp(hn, 0.8)], [Vector2(0.056, 0.058), Vector2(0.054, 0.056)], [m.w([["upperarm_" + side, 0.5], ["lowerarm_" + side, 0.5]]), m.w([["lowerarm_" + side, 1]])], 7, false, false)
		m.tube("patch", [la.lerp(hn, 0.72), la.lerp(hn, 0.86)], [Vector2(0.06, 0.062), Vector2(0.06, 0.062)], [m.w([["lowerarm_" + side, 1]]), m.w([["lowerarm_" + side, 1]])], 7, false, false)


## Patches sewn on the rags, and a rope belt with a sack.
static func _patches(m) -> void:
	var s2: Vector3 = m.at("spine_02")
	var s3: Vector3 = m.at("spine_03")
	m.box("patch", Vector3(0.07, 1.27, s3.z + 0.143), Vector3(0.045, 0.05, 0.006), m.w([["spine_03", 1]]), Basis(Vector3.BACK, 0.2))
	m.box("patch", Vector3(-0.09, 1.14, s2.z + 0.128), Vector3(0.04, 0.035, 0.006), m.w([["spine_02", 1]]), Basis(Vector3.BACK, -0.3))
	m.box("patch", Vector3(-0.05, 1.3, s3.z - 0.118), Vector3(0.05, 0.045, 0.006), m.w([["spine_03", 1]]), Basis(Vector3.BACK, 0.1))


## A wool shawl over the shoulders and back, its ends hanging in front, fringed.
static func _shawl(m) -> void:
	var nk: Vector3 = m.at("neck_01")
	var w: Array = m.w([["spine_03", 0.85], ["neck_01", 0.15]])
	var fringe := func(p: Vector3, i: int) -> Vector3:
		if i == 2:
			p.y -= 0.03 * (0.5 + 0.5 * sin(atan2(p.z, p.x) * 14.0))
		return p
	Armour2.shell(m, "mantle", Vector3(0, 1.5, nk.z + 0.01), Vector3.DOWN, [Vector2(0.12, 0.0), Vector2(0.24, 0.08), Vector2(0.27, 0.24)], 12, [w, w, w],
		Vector2(1.0, 0.8), Vector2(0.0, TAU), fringe)
	for sx in [-1.0, 1.0]:
		m.box("mantle", Vector3(sx * 0.07, 1.12, m.at("spine_02").z + 0.15), Vector3(0.04, 0.12, 0.008), m.w([["spine_02", 0.5], ["spine_03", 0.5]]), Basis(Vector3.BACK, sx * 0.12))


## Strings of coloured beads round the neck.
static func _beads(m) -> void:
	var s3: Vector3 = m.at("spine_03")
	var w: Array = m.w([["spine_03", 1]])
	var keys := ["bead_a", "bead_b", "bead_c"]
	for row in 2:
		for i in 9:
			var a := lerpf(-1.1, 1.1, float(i) / 8.0)
			var r := 0.1 + row * 0.03
			var at := Vector3(sin(a) * r, 1.43 - row * 0.05 - (1.0 - cos(a)) * 0.05, s3.z + 0.07 + cos(a) * (0.09 + row * 0.02))
			m.box(keys[(i + row) % 3], at, Vector3(0.011, 0.011, 0.011), w)


## A thick braid from under the headscarf, forward over the right shoulder onto the chest, tied
## off at the end; a fringe of hair at the scarf's edge.
static func _braid(m) -> void:
	var hd: Vector3 = m.at("Head")
	var s3: Vector3 = m.at("spine_03")
	var from := hd + Vector3(-0.085, 0.07, 0.0)
	var mid := Vector3(-0.13, 1.47, s3.z + 0.09)
	var to := Vector3(-0.1, 1.28, s3.z + 0.165)
	var n := 7
	for i in n:
		var t := float(i) / (n - 1)
		var at: Vector3 = from.lerp(mid, t * 2.0) if t < 0.5 else mid.lerp(to, (t - 0.5) * 2.0)
		var hold: Array = m.w([["Head", 1.0 - t * 1.6]]) if t < 0.5 else m.w([["neck_01", 0.3], ["spine_03", 0.7]])
		if t >= 0.3 and t < 0.5:
			hold = m.w([["Head", 0.4], ["neck_01", 0.6]])
		m.box("hair", at, Vector3(0.026 - t * 0.006, 0.026, 0.024 - t * 0.005), hold, Basis(Vector3.UP, i * 0.7) * Basis(Vector3.BACK, 0.4))
	m.box("livery", to + Vector3(0, -0.03, 0.004), Vector3(0.02, 0.01, 0.02), m.w([["spine_03", 1]]))      # its tie
	m.box("hair", hd + Vector3(0, 0.13, 0.112), Vector3(0.072, 0.012, 0.012), m.w([["Head", 1]]))           # fringe


## A pedlar's pack on the back: a frame with a box of wares, a rolled blanket on top, pots tied on,
## and its straps over the shoulders.
static func _pack(m) -> void:
	var s2: Vector3 = m.at("spine_02")
	var s3: Vector3 = m.at("spine_03")
	var back: Array = m.w([["spine_02", 0.4], ["spine_03", 0.6]])
	var at := Vector3(0, 1.2, s2.z - 0.25)
	m.box("pack", at, Vector3(0.17, 0.2, 0.1), back)
	m.box("strap", at + Vector3(0, 0.1, -0.102), Vector3(0.17, 0.016, 0.004), back)
	m.box("strap", at + Vector3(0, -0.05, -0.102), Vector3(0.17, 0.016, 0.004), back)
	m.tube("blanket", [at + Vector3(-0.2, 0.26, 0.0), at + Vector3(0.2, 0.26, 0.0)], [Vector2(0.065, 0.065), Vector2(0.065, 0.065)], [back, back], 7, true, true)
	m.tube("pot", [at + Vector3(0.19, -0.02, -0.04), at + Vector3(0.19, -0.16, -0.04)], [Vector2(0.05, 0.05), Vector2(0.06, 0.06)], [back, back], 7, true, true)
	m.tube("pot", [at + Vector3(-0.2, 0.06, -0.03), at + Vector3(-0.2, -0.04, -0.03)], [Vector2(0.035, 0.035), Vector2(0.045, 0.045)], [back, back], 7, true, true)
	for sx in [-1.0, 1.0]:
		m.box("strap", Vector3(sx * 0.09, 1.3, s3.z + 0.135), Vector3(0.016, 0.14, 0.006), m.w([["spine_03", 1]]))
		m.box("strap", Vector3(sx * 0.11, 1.44, s3.z - 0.02), Vector3(0.018, 0.008, 0.11), m.w([["spine_03", 1]]))


static func _head_base(m) -> Vector3:
	return m.at("Head") + Vector3(0, -0.015, 0.02)


static func _helm(m, helm: String, o: Dictionary) -> void:
	var base := _head_base(m)
	var head: Array = m.w([["Head", 1]])
	match helm:
		"kettle", "coif_kettle":
			if helm == "coif_kettle":
				m.lathe("metal_dark", base + Vector3(0, -0.05, -0.005), Vector3.UP, [Vector2(0.14, -0.06), Vector2(0.115, 0.0), Vector2(0.108, 0.1), Vector2(0.1, 0.17)],
					8, m.w([["Head", 0.6], ["neck_01", 0.4]]), Vector2(1.0, 1.12), Vector2(PI * 0.5 + 0.95, PI * 0.5 + TAU - 0.95))      # mail coif
			var rim := base + Vector3(0, 0.15, 0)
			m.lathe("metal", rim, Vector3.UP, [Vector2(0.104, -0.01), Vector2(0.106, 0.04), Vector2(0.09, 0.09), Vector2(0.05, 0.125), Vector2(0.0, 0.135)], 8, head, Vector2(1.0, 1.1))
			m.lathe("metal", rim, Vector3.UP, [Vector2(0.17, -0.045), Vector2(0.104, 0.0)], 8, head, Vector2(1.0, 1.08))                         # brim
			m.lathe("trim", rim, Vector3.UP, [Vector2(0.107, 0.0), Vector2(0.107, 0.022)], 8, head, Vector2(1.0, 1.1))
		"spike":
			var rim2 := base + Vector3(0, 0.15, 0)
			m.lathe("metal", rim2, Vector3.UP, [Vector2(0.102, -0.01), Vector2(0.1, 0.05), Vector2(0.07, 0.12), Vector2(0.025, 0.19), Vector2(0.0, 0.24)], 8, head, Vector2(1.0, 1.1))
			m.lathe("turban", rim2 + Vector3(0, -0.01, 0), Vector3.UP, [Vector2(0.11, -0.02), Vector2(0.122, 0.015), Vector2(0.118, 0.045), Vector2(0.1, 0.06)], 8, head, Vector2(1.0, 1.1))
			m.lathe("metal_dark", base + Vector3(0, 0.13, -0.005), Vector3.UP, [Vector2(0.105, 0.0), Vector2(0.11, -0.06), Vector2(0.135, -0.12)],
				8, m.w([["Head", 0.6], ["neck_01", 0.4]]), Vector2(1.0, 1.1), Vector2(PI * 0.5 + 1.1, PI * 0.5 + TAU - 1.1))              # mail at the back
		"hood":
			RefStyle._hood(m, o)
		"kerchief":
			m.lathe("linen", base + Vector3(0, 0.1, -0.006), Vector3.UP, [Vector2(0.097, 0.0), Vector2(0.1, 0.06), Vector2(0.088, 0.11), Vector2(0.05, 0.145), Vector2(0.0, 0.155)],
				8, head, Vector2(1.0, 1.12))
			m.lathe("linen", base + Vector3(0, 0.03, -0.01), Vector3.UP, [Vector2(0.098, 0.0), Vector2(0.1, 0.09)], 8, head, Vector2(1.0, 1.12), Vector2(PI * 0.5 + 1.2, PI * 0.5 + TAU - 1.2))
			m.box("hair", base + Vector3(0, 0.12, 0.09), Vector3(0.07, 0.01, 0.012), head)
		"tonsure":
			m.lathe("hair", base + Vector3(0, 0.15, 0.0), Vector3.UP, [Vector2(0.094, 0.0), Vector2(0.095, 0.05)], 8, head, Vector2(0.98, 1.14))
		"hair":
			m.lathe("hair", base + Vector3(0, 0.17, -0.004), Vector3.UP, [Vector2(0.096, 0.0), Vector2(0.088, 0.045), Vector2(0.06, 0.075), Vector2(0.0, 0.088)], 8, head, Vector2(0.99, 1.14))
			m.lathe("hair", base + Vector3(0, 0.06, -0.008), Vector3.UP, [Vector2(0.097, 0.0), Vector2(0.097, 0.115)], 8, head, Vector2(0.99, 1.14), Vector2(PI * 0.5 + 1.0, PI * 0.5 + TAU - 1.0))


## A thick quilted coat: a fat tube over the torso with stitched bands, and a short skirt.
static func _gambeson(m, o: Dictionary) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s1: Vector3 = m.at("spine_01")
	var s2: Vector3 = m.at("spine_02")
	var s3: Vector3 = m.at("spine_03")
	var k: float = 1.0 + (float(o.get("bulk", 1.0)) - 1.0) * 0.55
	var f := Vector3(0, 0, 0.022)
	m.tube("cloth", [Vector3(0, 0.97, pel.z + 0.025), s1 + f, s2 + f, s3 + f, Vector3(0, 1.43, s3.z + 0.012), Vector3(0, 1.5, s3.z + 0.02)],
		[Vector2(0.185, 0.13) * k, Vector2(0.175, 0.122) * k, Vector2(0.178, 0.125) * k, Vector2(0.195, 0.13) * k, Vector2(0.196, 0.12) * k, Vector2(0.1, 0.085)],
		[m.w([["pelvis", 1]]), m.w([["spine_01", 1]]), m.w([["spine_02", 1]]), m.w([["spine_03", 1]]), m.w([["spine_03", 1]]), m.w([["spine_03", 0.6], ["neck_01", 0.4]])], 8, false, false)
	for y in [1.13, 1.23, 1.33]:
		var w: Array = m.w([["spine_02", 1]]) if y < 1.2 else m.w([["spine_03", 1]])
		var r: Vector2 = Vector2(0.18, 0.126) * k * (1.02 + (y - 1.13) * 0.15)
		m.tube("strap", [Vector3(0, y - 0.006, s2.z + 0.022), Vector3(0, y + 0.006, s2.z + 0.022)], [r, r], [w, w], 8, false, false)     # stitched bands
	var hips := func(p: Vector3, i: int, n: int) -> Array:
		var down := float(i) / float(n - 1)
		var left := clampf(0.5 + p.x / 0.14, 0.0, 1.0)
		return m.w([["pelvis", 1.0 - 0.8 * down], ["thigh_l", 0.8 * down * left], ["thigh_r", 0.8 * down * (1.0 - left)]])
	m.tube("cloth", [Vector3(0, 0.99, pel.z + 0.028), Vector3(0, 0.86, pel.z + 0.032), Vector3(0, 0.74, pel.z + 0.036)],
		[Vector2(0.19, 0.135) * k, Vector2(0.205, 0.148) * k, Vector2(0.215, 0.158) * k], hips, 8, false, false)
	var belt: Array = m.w([["pelvis", 0.6], ["spine_01", 0.4]])
	m.tube("leather", [Vector3(0, 1.02, pel.z + 0.026), Vector3(0, 0.99, pel.z + 0.026)], [Vector2(0.192, 0.136) * k, Vector2(0.192, 0.136) * k], [belt, belt], 8, false, false)
	m.box("buckle", Vector3(0, 1.005, pel.z + 0.026 + 0.14 * k), Vector3(0.022, 0.02, 0.006), belt)


## A torn short tunic with a rope belt and a ragged hem.
static func _rags(m) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s2: Vector3 = m.at("spine_02")
	var s3: Vector3 = m.at("spine_03")
	var f := Vector3(0, 0, 0.022)
	m.tube("cloth", [Vector3(0, 0.98, pel.z + 0.025), s2 + f, s3 + f, Vector3(0, 1.43, s3.z + 0.012)],
		[Vector2(0.17, 0.12), Vector2(0.162, 0.113), Vector2(0.18, 0.12), Vector2(0.17, 0.105)],
		[m.w([["pelvis", 1]]), m.w([["spine_02", 1]]), m.w([["spine_03", 1]]), m.w([["spine_03", 1]])], 7, false, false)
	var hips := func(p: Vector3, i: int, n: int) -> Array:
		var down := float(i) / float(n - 1)
		var left := clampf(0.5 + p.x / 0.14, 0.0, 1.0)
		return m.w([["pelvis", 1.0 - 0.8 * down], ["thigh_l", 0.8 * down * left], ["thigh_r", 0.8 * down * (1.0 - left)]])
	m.tube("cloth", [Vector3(0, 0.99, pel.z + 0.028), Vector3(0, 0.84, pel.z + 0.034)], [Vector2(0.178, 0.126), Vector2(0.2, 0.15)], hips, 7, false, false)
	for i in 7:
		var a := TAU * i / 7.0
		m.wedge("cloth", Vector3(sin(a) * 0.19, 0.845, pel.z + 0.034 + cos(a) * 0.14), Vector3(sin(a + 0.25) * 0.2, 0.78, pel.z + 0.034 + cos(a + 0.25) * 0.15),
			Vector3(sin(a - 0.2) * 0.2, 0.845, pel.z + 0.034 + cos(a - 0.2) * 0.15), Vector3(sin(a + 0.45) * 0.2, 0.845, pel.z + 0.034 + cos(a + 0.45) * 0.15),
			m.w([["pelvis", 0.3], ["thigh_l" if sin(a) > 0 else "thigh_r", 0.7]]))                                                               # torn hem
	var belt: Array = m.w([["pelvis", 1]])
	m.tube("strap", [Vector3(0, 1.0, pel.z + 0.026), Vector3(0, 0.985, pel.z + 0.026)], [Vector2(0.18, 0.128), Vector2(0.18, 0.128)], [belt, belt], 7, false, false)


## A tabard in the faction's livery over whatever is under it, front and back, with its mark.
static func _tabard(m, o: Dictionary) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s3: Vector3 = m.at("spine_03")
	var k: float = 1.0 + (float(o.get("bulk", 1.0)) - 1.0) * 0.55
	var chest: Array = m.w([["spine_03", 1]])
	var hang_l: Array = m.w([["pelvis", 0.45], ["thigh_l", 0.55]])
	var hang_r: Array = m.w([["pelvis", 0.45], ["thigh_r", 0.55]])
	for face in [1.0, -1.0]:
		var z_chest: float = s3.z + 0.015 + face * (0.145 * k + 0.008)
		var z_waist: float = pel.z + 0.03 + face * (0.15 * k + 0.012)
		m.box("livery", Vector3(0, 1.26, z_chest), Vector3(0.155 * k, 0.17, 0.008), chest, Basis(Vector3.RIGHT, -face * 0.05))
		m.box("livery", Vector3(0, 1.03, z_waist - face * 0.004), Vector3(0.145 * k, 0.07, 0.008), m.w([["spine_01", 0.5], ["pelvis", 0.5]]))
		for side in [["l", 1.0, hang_l], ["r", -1.0, hang_r]]:
			m.box("livery", Vector3(side[1] * 0.075 * k, 0.83, z_waist + face * 0.006), Vector3(0.07 * k, 0.14, 0.008), side[2], Basis(Vector3.RIGHT, -face * 0.06))
		if face > 0:
			var cross_centre := Vector3(0, 1.25, z_chest + 0.009)
			_mark(m, cross_centre, chest, o)


## The faction's mark on the chest: a cross for the Order, a band (fess) for the Host, a star for
## the Mamluks; none for bandits.
static func _mark(m, at: Vector3, hold: Array, o: Dictionary) -> void:
	var livery: Color = m.colours.get("livery", HOST)
	if livery.is_equal_approx(ORDER):
		m.box("mark", at, Vector3(0.018, 0.1, 0.004), hold)
		m.box("mark", at + Vector3(0, 0.03, 0), Vector3(0.07, 0.018, 0.004), hold)
	elif livery.is_equal_approx(HOST):
		m.box("mark", at, Vector3(0.14, 0.026, 0.004), hold)
	elif livery.is_equal_approx(MAMLUK):
		for a in [0.0, PI / 4.0]:
			m.box("mark", at, Vector3(0.045, 0.045, 0.004), hold, Basis(Vector3.BACK, a))


## A shaggy fur mantle over the shoulders, its hem cut into tufts.
static func _fur(m) -> void:
	var nk: Vector3 = m.at("neck_01")
	var tufts := func(p: Vector3) -> Vector3:
		if p.y < 0.02:
			p.y -= 0.035 * (0.5 + 0.5 * sin(atan2(p.z, p.x) * 9.0))
		return p
	m.lathe("fur", Vector3(0, 1.37, nk.z + 0.02), Vector3.UP, [Vector2(0.27, 0.0), Vector2(0.255, 0.06), Vector2(0.2, 0.12), Vector2(0.115, 0.17)],
		9, m.w([["spine_03", 0.8], ["neck_01", 0.2]]), Vector2(1.0, 0.78), Vector2(0.0, TAU), tufts)


static func _apron(m) -> void:
	var pel: Vector3 = m.at("pelvis")
	var s3: Vector3 = m.at("spine_03")
	m.box("apron", Vector3(0, 1.22, s3.z + 0.155), Vector3(0.12, 0.13, 0.008), m.w([["spine_03", 1]]), Basis(Vector3.RIGHT, -0.05))
	m.box("apron", Vector3(0, 0.82, pel.z + 0.19), Vector3(0.17, 0.2, 0.008), m.w([["pelvis", 0.5], ["thigh_l", 0.25], ["thigh_r", 0.25]]), Basis(Vector3.RIGHT, -0.08))


static func _sash(m) -> void:
	var pel: Vector3 = m.at("pelvis")
	var belt: Array = m.w([["pelvis", 0.6], ["spine_01", 0.4]])
	m.tube("livery", [Vector3(0, 1.06, pel.z + 0.028), Vector3(0, 1.0, pel.z + 0.028)], [Vector2(0.2, 0.145), Vector2(0.2, 0.145)], [belt, belt], 8, false, false)
	m.box("livery", Vector3(0.12, 0.9, pel.z + 0.17), Vector3(0.03, 0.1, 0.008), m.w([["pelvis", 0.6], ["thigh_l", 0.4]]), Basis(Vector3.BACK, 0.15))


## Bare forearms: skin over the undersuit from the elbow to the wrist.
static func _bare_arms(m) -> void:
	for side in ["l", "r"]:
		var la: Vector3 = m.at("lowerarm_" + side)
		var hn: Vector3 = m.at("hand_" + side)
		var w: Array = m.w([["lowerarm_" + side, 1]])
		m.tube("skin", [la.lerp(hn, 0.05), la.lerp(hn, 0.92)], [Vector2(0.05, 0.052), Vector2(0.041, 0.043)], [w, w], 6, false, false)


## Loose wool breeches over the thighs, gathered below the knee: no bare undersuit legs.
static func _breeches(m, o: Dictionary) -> void:
	var k := float(o.get("bulk", 1.0))
	for side in ["l", "r"]:
		var th: Vector3 = m.at("thigh_" + side)
		var ca: Vector3 = m.at("calf_" + side)
		m.tube("hose", [th + Vector3(0, 0.03, 0.012), th.lerp(ca, 0.5) + Vector3(0, 0, 0.012), ca + Vector3(0, -0.04, 0.008)],
			[Vector2(0.097, 0.103) * k, Vector2(0.085, 0.09) * k, Vector2(0.066, 0.07) * k],
			[m.w([["thigh_" + side, 0.7], ["pelvis", 0.3]]), m.w([["thigh_" + side, 1]]), m.w([["thigh_" + side, 0.4], ["calf_" + side, 0.6]])], 7, false, false)
		m.tube("strap", [ca + Vector3(0, -0.035, 0.008), ca + Vector3(0, -0.058, 0.008)], [Vector2(0.068, 0.072) * k, Vector2(0.066, 0.07) * k],
			[m.w([["calf_" + side, 1]]), m.w([["calf_" + side, 1]])], 7, false, false)                 # garter
