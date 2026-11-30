class_name Plants
extends RefCounted
## Trees, bushes, ferns, grass and loose stones, as the browser version grew them: every tree
## tile gets a fir, an oak or a dead tree; bushes are clumps of leaf cards; ferns grow under the
## trees and grass clumps and tufts in the open. All drawn as MultiMeshes in chunks, each shown
## only as near as it needs to be.

const CHUNK := 48.0
const TREE_RANGE := 180.0

var parent: Node3D
var layout: TileLayout
var rng: RandomNumberGenerator
var weights := Vector3(0.45, 0.4, 0.15)    # fir, oak, dead
var step := 1              # how many tiles to a 2 m square: the plants are sown by the square, whatever the tile
var forged := false        # the map's own trees are forged and stand already: only the forest beyond the edge is grown


func _init(p: Node3D, l: TileLayout, r: RandomNumberGenerator) -> void:
	parent = p
	layout = l
	rng = r
	step = maxi(1, roundi(TileLayout.TILE / l.tile))


func grow(ruins: Array, edge_band: float) -> void:
	_trees(ruins, edge_band)
	_bushes()
	_ferns()
	_grass()
	_stones()


# ------------------------------------------------------------------ shapes

func _fir(tall: bool) -> Array[ArrayMesh]:
	var trunk := MeshKit.Geo.new()
	var leaf := MeshKit.Geo.new()
	var ht := 10.5 if tall else 8.0
	var n := 8 if tall else 6
	trunk.tube(Transform3D.IDENTITY, 0.2 + rng.randf() * 0.07, 0.05, ht, 7, 2.0, ht / 2.0, Color.WHITE, Color.WHITE)
	for i in 7:
		_stick(trunk, 0.5 + rng.randf() * 0.8, 0.03, 0.01, Vector3(0, 0.9 + rng.randf() * 1.9, 0), 1.2 + rng.randf() * 0.3, rng.randf() * TAU, 5)
	for i in n:
		var tt := float(i) / (n - 1)
		var y0 := lerpf(2.5, ht - 1.6, tt)
		var rr := lerpf(2.0, 0.5, pow(tt, 0.85)) * (0.88 + rng.randf() * 0.24)
		var hh := lerpf(2.0, 1.3, tt)
		var jitter := PackedFloat32Array()
		var lift := PackedFloat32Array()
		for j in 11:
			jitter.append(0.78 + rng.randf() * 0.4)
			lift.append((rng.randf() - 0.6) * 0.5)
		var dk := lerpf(0.74, 1.0, tt)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * 6.0), Vector3(0, y0, 0))
		leaf.tube(xf, rr, rr * 0.06, hh, 11, maxf(1.0, roundf(rr * 1.5)), 1.0, Color(dk, dk, dk), Color(0.62 * dk, 0.62 * dk, 0.62 * dk), jitter, lift)
	leaf.tube(Transform3D(Basis(), Vector3(0, ht - 0.85, 0)), 0.3, 0.0, 1.3, 7, 1.0, 1.0, Color(0.95, 0.95, 0.95), Color(0.95, 0.95, 0.95))
	return [trunk.commit(), leaf.commit(false)]


func _oak(tall: bool) -> Array[ArrayMesh]:
	var trunk := MeshKit.Geo.new()
	var leaf := MeshKit.Geo.new()
	var th := 4.4 if tall else 3.3
	trunk.tube(Transform3D.IDENTITY, 0.3 + rng.randf() * 0.08, 0.13, th, 7, 2.0, th / 2.0, Color.WHITE, Color.WHITE)
	for i in 4:
		_stick(trunk, 2.0 + rng.randf(), 0.11, 0.04, Vector3(0, th - 0.7 + rng.randf() * 0.4, 0), 0.55 + rng.randf() * 0.45, i * PI / 2 + rng.randf(), 6)
	if tall:
		leaf.crown(rng, 34, Vector3(0, th + 2.3, 0), Vector3(1.7, 2.4, 1.7), 2.1, 0.92)
		leaf.crown(rng, 10, Vector3(0.5, th + 0.6, 0.3), Vector3(1.3, 0.8, 1.3), 1.8, 0.74)
	else:
		leaf.crown(rng, 36, Vector3(0, th + 1.5, 0), Vector3(2.6, 1.5, 2.6), 2.3, 0.92)
		for i in 3:
			var a := i * 2.1 + rng.randf()
			leaf.crown(rng, 9, Vector3(cos(a) * 1.9, th + 0.5 + rng.randf() * 0.6, sin(a) * 1.9), Vector3(1.2, 0.9, 1.2), 1.9, 0.78)
	return [trunk.commit(), leaf.commit(false)]


func _dead() -> Array[ArrayMesh]:
	var trunk := MeshKit.Geo.new()
	var ht := 4.6 + rng.randf() * 1.6
	trunk.tube(Transform3D.IDENTITY, 0.24, 0.05, ht, 6, 2.0, ht / 2.0, Color.WHITE, Color.WHITE)
	for i in 7:
		var y := 1.8 + rng.randf() * (ht - 2.2)
		var yaw := rng.randf() * TAU
		var tilt := 0.5 + rng.randf() * 0.7
		var length := 1.0 + rng.randf() * 1.6
		_stick(trunk, length, 0.07, 0.02, Vector3(0, y, 0), tilt, yaw, 5)
		var ex := -sin(tilt) * length * 0.6
		var ey := cos(tilt) * length * 0.6
		_stick(trunk, length * 0.6, 0.03, 0.008, Vector3(ex * cos(yaw), y + ey, -ex * sin(yaw)), tilt + (rng.randf() - 0.5) * 1.2, yaw + (rng.randf() - 0.5) * 1.4, 4)
	return [trunk.commit()]


## A branch: a thin tube tipped over by tilt and turned by yaw, from base.
func _stick(g: MeshKit.Geo, length: float, r0: float, r1: float, base: Vector3, tilt: float, yaw: float, segs: int) -> void:
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), tilt)
	g.tube(Transform3D(basis, base), r0, r1, length, segs, 1.0, length / 2.0, Color.WHITE, Color.WHITE)


# ------------------------------------------------------------------ placing

func _trees(ruins: Array, edge_band: float) -> void:
	var kinds := [_fir(true), _fir(false), _oak(false), _oak(true), _dead()]
	var trunks: Array = [[], [], [], [], []]
	var leaves: Array = [[], [], [], [], []]
	var spots: Array[Vector2] = []
	for y in layout.height:
		for x in layout.width:
			if not forged and layout.kind(Vector2i(x, y)) == TileLayout.TREE:
				spots.append(layout.tile_centre(Vector2i(x, y)))
	var half := layout.half_size()
	var outer := int(pow(2.0 * (half + edge_band), 2.0) / 9.0)
	for i in outer:
		var p := Vector2(rng.randf_range(-half - edge_band, half + edge_band), rng.randf_range(-half - edge_band, half + edge_band))
		if absf(p.x) > half or absf(p.y) > half:
			spots.append(p)
	for p in spots:
		var tile := layout.to_tile(p)
		var dead := weights.z
		for b in ruins:
			var r: Rect2i = b.rect
			if tile.x > r.position.x - 5 and tile.x < r.end.x + 5 and tile.y > r.position.y - 5 and tile.y < r.end.y + 5:
				dead += 0.4
				break
		var k := 4
		if rng.randf() >= dead:
			if rng.randf() < weights.x / (weights.x + weights.y):
				k = 0 if rng.randf() < 0.6 else 1
			else:
				k = 2 if rng.randf() < 0.6 else 3
		var s := 0.8 + rng.randf() * 0.5
		var at := p + Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35))
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(at.x, 0, at.y))
		var bark := Color(0.5, 0.46, 0.42) if k == 4 else Color(0.9 + rng.randf() * 0.3, 0.9 + rng.randf() * 0.3, 0.9 + rng.randf() * 0.3)
		trunks[k].append([xf, bark])
		if k < 4:
			var autumn := k >= 2 and rng.randf() < 0.3
			var v := 0.62 + rng.randf() * 0.36
			var col := Color(v * 1.3, v * 1.02, v * 0.5) if autumn else (Color(v * 1.1, v * 1.2, v * 1.15) if k < 2 else Color(v * 0.95, v, v * 0.75))
			leaves[k].append([xf, col])
	var bark_mat := WorldTex.surface("bark")
	for k in kinds.size():
		_scatter(kinds[k][0], bark_mat, trunks[k], CHUNK, true, TREE_RANGE)
		if kinds[k].size() > 1:
			_scatter(kinds[k][1], WorldTex.foliage("fir" if k < 2 else "leaf"), leaves[k], CHUNK, true, TREE_RANGE)


func _bushes() -> void:
	var g := MeshKit.Geo.new()
	g.crown(rng, 13, Vector3(0, 0.62, 0), Vector3(0.78, 0.5, 0.78), 1.2, 0.92)
	var mesh := g.commit(false)
	var list := []
	for y in range(0, layout.height, step):
		for x in range(0, layout.width, step):
			if layout.kind(Vector2i(x, y)) != TileLayout.BUSH:
				continue
			var p := layout.tile_centre(Vector2i(x, y))
			var s := 0.9 + rng.randf() * 0.5
			var v := 0.6 + rng.randf() * 0.3
			var brown := rng.randf() < 0.3
			var xf := Transform3D(Basis(Vector3.UP, rng.randf() * 6.0).scaled(Vector3(s, s * (0.8 + rng.randf() * 0.4), s)), Vector3(p.x, 0, p.y))
			list.append([xf, Color(v * 1.3, v, v * 0.5) if brown else Color(v, v, v * 0.75)])
	_scatter(mesh, WorldTex.foliage("bush"), list, CHUNK, true, 0.0)


func _ferns() -> void:
	var meshes := WorldTex.model_meshes("fern_02")
	var light := ["fern_02_a", "fern_02_d"]
	var lists := {}
	for name in meshes:
		lists[name] = []
	for y in range(0, layout.height, step):
		for x in range(0, layout.width, step):
			if layout.kind(Vector2i(x, y)) != TileLayout.TREE or rng.randf() >= 0.8:
				continue
			var p := layout.tile_centre(Vector2i(x, y))
			for k in (2 if rng.randf() < 0.5 else 1):
				var s := 1.4 + rng.randf() * 1.2
				var v := 0.42 + rng.randf() * 0.26
				var name: String = light[rng.randi() % 2]
				var at := p + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
				var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * (0.8 + rng.randf() * 0.4), s)), Vector3(at.x, 0, at.y))
				lists[name].append([xf, Color(v, v * 1.05, v * 0.78)])
	for name in lists:
		if not lists[name].is_empty():
			_scatter(meshes[name], WorldTex.foliage("fern"), lists[name], 16.0, false, 34.0)


func _grass() -> void:
	var clumps := WorldTex.model_meshes("grass_medium_02")
	var light := ["grass_medium_02_a", "grass_medium_02_c", "grass_medium_02_e"]
	var clump_lists := {}
	for name in light:
		clump_lists[name] = []
	var tufts := []
	var weeds := []
	for y in range(2 * step, layout.height - 2 * step, step):
		for x in range(2 * step, layout.width - 2 * step, step):
			var k := layout.kind(Vector2i(x, y))
			var corner := layout.tile_centre(Vector2i(x, y)) - Vector2.ONE
			if k == TileLayout.GRASS:
				for i in (2 if rng.randf() < 0.6 else 1):
					var s := 2.0 + rng.randf() * 1.6
					var v := 0.36 + rng.randf() * 0.2
					var at := corner + Vector2(rng.randf() * 2.0, rng.randf() * 2.0)
					if layout.kind_at(at) != k:
						continue   # the square is sown from one tile of it: not onto a road or a floor that cuts across
					clump_lists[light[rng.randi() % 3]].append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * (0.8 + rng.randf() * 0.5), s)), Vector3(at.x, 0, at.y)), Color(v * 0.82, v, v * 0.6)])
				for i in 6:
					if rng.randf() < 0.22:
						continue
					var g := 0.05 + rng.randf() * 0.05
					var dry := rng.randf() < 0.12
					var s := 0.55 + rng.randf() * 0.75
					var at := corner + Vector2(rng.randf() * 2.0, rng.randf() * 2.0)
					if layout.kind_at(at) != k:
						continue
					var col := Color(g * 1.35, g * 1.15, g * 0.5) if dry else Color(g * 0.8, g * 1.0, g * 0.32)
					tufts.append([Transform3D(Basis(Vector3.UP, rng.randf() * 6.0).scaled(Vector3(s, s * (0.6 + rng.randf() * 0.9), s)), Vector3(at.x, 0, at.y)), col * 4.0])
			elif k == TileLayout.MUD or k == TileLayout.DIRT:
				if rng.randf() < (0.5 if k == TileLayout.MUD else 0.16):
					var g := 0.09 + rng.randf() * 0.08
					var s := 0.5 + rng.randf() * 0.5
					var at := corner + Vector2(rng.randf() * 2.0, rng.randf() * 2.0)
					if layout.kind_at(at) != k:
						continue
					weeds.append([Transform3D(Basis(Vector3.UP, rng.randf() * 6.0).scaled(Vector3(s, s, s)), Vector3(at.x, 0, at.y)), Color(g * 0.95, g * 0.9, g * 0.4) * 4.0])
	for name in clump_lists:
		_scatter(clumps[name], WorldTex.foliage("grass_clump"), clump_lists[name], 16.0, false, 28.0)
	_scatter(_tuft(10, 0.012, 0.44, 0.24), WorldTex.grass(0.24, 50.0), tufts, 16.0, false, 52.0)
	_scatter(_tuft(5, 0.012, 0.5, 0.24), WorldTex.grass(0.24, 50.0), weeds, 16.0, false, 52.0)


## A tuft of n bent blades.
func _tuft(n: int, width: float, height: float, lean: float) -> ArrayMesh:
	var g := MeshKit.Geo.new()
	for b in n:
		var a := b * 2.4 + rng.randf() * 0.8
		var ca := cos(a)
		var sa := sin(a)
		var hh := height * (0.55 + rng.randf() * 0.65)
		var l := lean * (0.4 + rng.randf())
		var w2 := width * (0.7 + rng.randf() * 0.6)
		var o := Vector3(ca * rng.randf() * 0.1, 0, sa * rng.randf() * 0.1)
		var side := Vector3(-sa * w2, 0, ca * w2)
		var nrm := Vector3(ca * 0.3, 1, sa * 0.3).normalized()
		var dark := Color(0.34, 0.34, 0.34)
		var mid := Color(0.68, 0.68, 0.68)
		var v0 := g.vertex(o - side, nrm, Vector2.ZERO, dark)
		var v1 := g.vertex(o + side, nrm, Vector2.ZERO, dark)
		var v2 := g.vertex(o + Vector3(ca * l * 0.35, hh * 0.55, sa * l * 0.35) - side * 0.7, nrm, Vector2.ZERO, mid)
		var v3 := g.vertex(o + Vector3(ca * l * 0.35, hh * 0.55, sa * l * 0.35) + side * 0.7, nrm, Vector2.ZERO, mid)
		var v4 := g.vertex(o + Vector3(ca * l, hh, sa * l), nrm, Vector2.ZERO, Color.WHITE)
		g.tri(v0, v1, v2)
		g.tri(v1, v3, v2)
		g.tri(v2, v3, v4)
	return g.commit(false)


func _stones() -> void:
	var g := MeshKit.Geo.new()
	g.ball(Transform3D(Basis.from_scale(Vector3(1, 0.72, 1)), Vector3(0, 0.15, 0)), 1.0, Color.WHITE)
	var mesh := g.commit()
	var list := []
	var w := float(layout.width)
	for i in 2600:
		var t := Vector2(2 + rng.randf() * (w - 4), 2 + rng.randf() * (layout.height - 4))
		var k := layout.kind(Vector2i(int(t.x), int(t.y)))
		if k != TileLayout.GRASS and k != TileLayout.DIRT and k != TileLayout.MUD:
			continue
		var p := layout.to_world(t)
		var s := 0.05 + rng.randf() * rng.randf() * 0.28
		var v := 0.75 + rng.randf() * 0.4
		list.append([Transform3D(Basis(Vector3.UP, rng.randf() * 6.0).scaled(Vector3(s * (1 + rng.randf()), s, s)), Vector3(p.x, -0.05, p.y)), Color(v, v * 0.96, v * 0.9)])
	_scatter(mesh, WorldTex.surface("rock"), list, 24.0, true, 70.0)


## Instances grouped into square chunks, each a MultiMesh shown out to range (0: always).
func _scatter(mesh: Mesh, material: Material, list: Array, chunk: float, shadows: bool, range_end: float) -> void:
	var by := {}
	for e in list:
		var xf: Transform3D = e[0]
		var key := Vector2i(floori(xf.origin.x / chunk), floori(xf.origin.z / chunk))
		if not by.has(key):
			by[key] = []
		by[key].append(e)
	for key: Vector2i in by:
		var arr: Array = by[key]
		var centre := Vector3((key.x + 0.5) * chunk, 0, (key.y + 0.5) * chunk)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = arr.size()
		for i in arr.size():
			var xf: Transform3D = arr[i][0]
			mm.set_instance_transform(i, Transform3D(xf.basis, xf.origin - centre))
			mm.set_instance_color(i, arr[i][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.position = centre
		mmi.material_override = material
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if range_end > 0.0:
			mmi.visibility_range_end = range_end + chunk * 0.71
		parent.add_child(mmi)
