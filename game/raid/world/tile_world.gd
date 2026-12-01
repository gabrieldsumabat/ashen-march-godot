class_name TileWorld
extends RefCounted
## Builds a raid map in 3D. A tile map is drawn as the browser version drew it: photographed
## ground blended tile by tile, walls of rubble or timber-framed daub, thatched roofs on whole
## houses and charred rafters on burnt ones, shuttered windows, doors thrown back or lying in
## the dirt, the mill pond, every prop and container, the forest, and far hills for a horizon.
## A village (a map with one: MapDb.village) keeps the ground, the water, the containers, the
## forest beyond its edge and the hills, but its buildings, trees, fences and props are the
## forged ones stood up where its plan has them (VillageDress), with their own true walls to
## stop a man and doors that open.

const EDGE_BAND := 26.0
const GROUND_HALF := 420.0
const WALL_COLLIDE_HEIGHT := 5.0
const SETTLE_BAND := Vector2(0.3, 1.2)   # a thing to search must be clear of whatever stands between these heights, m
const SETTLE_ROOM := 0.4                 # and have this much room round its middle, and from a wall

var scene: Node3D
var layout: TileLayout
var map: Dictionary
var rng: RandomNumberGenerator
var roofed := {}          # Vector2i -> the wall height of the whole building over it
var batch := MeshKit.Batch.new()
var solid: StaticBody3D
var flames: Array = []    # [Vector3, size]
var hills: MeshInstance3D
var T := TileLayout.TILE  # the layout's own tile, metres
var dress: VillageDress   # the forged village, if the map is one
var stood := {}            # a container's id -> {kind, at, held: what is drawn of it, block: what stops a man at it or null}
var village: VillagePlan  # and its plan


## The places a signpost may name: every part of the village with a name, and every way out.
func _named_places() -> Array:
	var named: Array = []
	for zone: Dictionary in village.zones:
		named.append({"name": zone.name, "at": zone.pos})
	for way: Dictionary in map.get("exits", []):
		if village.places.has(str(way.id)):
			named.append({"name": way.name, "at": village.places[str(way.id)]})
	return named


static func build(scene: Node3D, layout: TileLayout, map: Dictionary, rng: RandomNumberGenerator) -> TileWorld:
	var w := TileWorld.new()
	w.scene = scene
	w.layout = layout
	w.map = map
	w.rng = rng
	w.T = layout.tile
	w.solid = StaticBody3D.new()
	scene.add_child(w.solid)
	var village := MapDb.village(str(map.get("village", "")))
	w.village = village
	if village:
		w.roofed = layout.data.get("roofed", {})
		w._ground()
		w.dress = VillageDress.build(scene, village, true, true)
		w.dress.stand_signs(village, w._named_places())
		w._collide_deep_water()
		w._streams()
	else:
		w._mark_roofs()
		w._ground()
		w._walls()
		w._buildings()
		w._water()
	w._props()
	w._containers()
	var plants := Plants.new(scene, layout, rng)
	plants.forged = village != null
	var whole: Array = layout.data.get("env", {}).get("whole_trees_within", [])   # [x, z, metres]: beyond it a tile map's trees are the lighter ones
	if whole.size() == 3:
		plants.near = Vector2(whole[0], whole[1])
		plants.near_radius = whole[2]
	var trees: Array = layout.data.get("env", {}).get("trees", [])
	if trees.size() == 3:
		plants.weights = Vector3(trees[0], trees[1], trees[2])
	plants.grow(w._ruins(), EDGE_BAND)
	w._hills()
	w._bounds()
	w.batch.finish(scene)
	w._fires()
	return w


func _at(t: Vector2i, y := 0.0) -> Vector3:
	var p := layout.tile_centre(t)
	return Vector3(p.x, y, p.y)


func _is_whole(b: Dictionary) -> bool:
	return b.get("roof") == "thatch" or b.get("roof") == "slab"


func _ruins() -> Array:
	var out := []
	for b in map.buildings:
		if b.get("roof") == "rafters" or (b.walled and b.get("roof") == null):
			out.append(b)
	return out


func _mark_roofs() -> void:
	for b in map.buildings:
		if not _is_whole(b):
			continue
		var r: Rect2i = b.rect
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				roofed[Vector2i(x, y)] = float(b.wall_height)


# ------------------------------------------------------------------ ground

func _ground() -> void:
	var w := layout.width
	var h := layout.height
	var index := Image.create(w, h, false, Image.FORMAT_R8)
	var shade := Image.create(w, h, false, Image.FORMAT_RGB8)
	var layer := {TileLayout.GRASS: 0, TileLayout.DIRT: 1, TileLayout.WOOD: 5, TileLayout.STONE: 4, TileLayout.TREE: 6,
		TileLayout.WATER: 7, TileLayout.BUSH: 0, TileLayout.DEEP: 7, TileLayout.LOW_WALL: 0, TileLayout.MUD: 2,
		TileLayout.COBBLE: 3, TileLayout.DOOR: 4, TileLayout.REED: 2, TileLayout.ROCK: 1}
	for y in h:
		for x in w:
			var t := Vector2i(x, y)
			var k := layout.kind(t)
			var l: int = layer[k] if layer.has(k) else 1
			if k == TileLayout.STONE_WALL or k == TileLayout.TIMBER_WALL or k == TileLayout.DOOR:
				l = 1
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n := layout.kind(t + d)
					if n == TileLayout.WOOD or n == TileLayout.STONE or n == TileLayout.COBBLE:
						l = layer[n]
						break
			index.set_pixel(x, y, Color(l / 255.0, 0, 0))
			var c := Color(0.5, 0.5, 0.5)
			match k:
				TileLayout.TREE:
					c = Color(0.35, 0.34, 0.32)
				TileLayout.WATER:
					c = Color(0.43, 0.45, 0.43)
				TileLayout.DEEP:
					c = Color(0.22, 0.26, 0.27)
				TileLayout.STONE_WALL, TileLayout.TIMBER_WALL, TileLayout.DOOR:
					c = Color(0.27, 0.26, 0.24)
			if roofed.has(t):
				c *= 0.8
			shade.set_pixel(x, y, c)
	for f in layout.data.get("fires", []):
		var ft := Vector2(float(f.x), float(f.y))
		var glow := 6.0 / T   # a fire lights the ground six metres round, in tiles
		for y in range(int(ft.y - glow), int(ft.y + glow) + 1):
			for x in range(int(ft.x - glow), int(ft.x + glow) + 1):
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var k := clampf(1.0 - Vector2(x + 0.5, y + 0.5).distance_to(ft) / glow, 0.0, 1.0) * 0.34
				var c := shade.get_pixel(x, y)
				shade.set_pixel(x, y, Color(c.r + k * 0.5, c.g + k * 0.38, c.b + k * 0.2))
	_blur(shade)
	shade.resize(mini(w * 4, 2048), mini(h * 4, 2048), Image.INTERPOLATE_BILINEAR)
	var mat := WorldTex.ground_material(ImageTexture.create_from_image(index), ImageTexture.create_from_image(shade), Vector2(w, h))
	mat.set_shader_parameter("tile_size", T)
	if village and not village.streams.is_empty():   # the ground is cut away where a stream runs in its channel
		var hole := Image.create(w, h, false, Image.FORMAT_R8)
		for y in h:
			for x in w:
				if village.in_water(layout.tile_centre(Vector2i(x, y)), 0.35):
					hole.set_pixel(x, y, Color.WHITE)
		mat.set_shader_parameter("hole", ImageTexture.create_from_image(hole))
	var plane := PlaneMesh.new()
	plane.size = Vector2(GROUND_HALF * 2.0, GROUND_HALF * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(mi)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(GROUND_HALF * 2.0, 1.0, GROUND_HALF * 2.0)
	cs.shape = box
	cs.position = Vector3(0, -0.5, 0)
	solid.add_child(cs)


func _blur(img: Image) -> void:
	var src := img.duplicate() as Image
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var sum := Color(0, 0, 0)
			var n := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var px := x + dx
					var py := y + dy
					if px >= 0 and py >= 0 and px < w and py < h:
						sum += src.get_pixel(px, py)
						n += 1
			img.set_pixel(x, y, Color(sum.r / n, sum.g / n, sum.b / n))


# ------------------------------------------------------------------ walls

func _walls() -> void:
	var lists := {"rubble": [], "daub": [], "burnt": []}
	for y in layout.height:
		for x in layout.width:
			var t := Vector2i(x, y)
			var k := layout.kind(t)
			if k == TileLayout.STONE_WALL:
				lists.rubble.append([t, _wall_height(t, 3.9, 4.8), 2.5])
			elif k == TileLayout.TIMBER_WALL:
				lists["daub" if roofed.has(t) else "burnt"].append([t, _wall_height(t, 2.1, 3.4), 2.5])
	for b in map.buildings:
		if not _is_whole(b) or float(b.wall_height) < 2.9:
			continue
		var kind := "rubble" if b.wall_kind == TileLayout.STONE_WALL else "daub"
		for d in b.door_tiles:
			lists[kind].append([d, float(b.wall_height), 2.5, true])
	for kind in lists:
		_wall_multimesh(kind, lists[kind])
	_collide_solid_tiles()


func _wall_height(t: Vector2i, lo: float, hi: float) -> float:
	if layout.wall_heights.has(t):
		return layout.wall_heights[t]
	if roofed.has(t):
		return roofed[t]
	return rng.randf_range(lo, hi)


## Each entry: [tile, top, lintel_from, is_lintel]. A lintel spans from 2.5 m to the top over a door.
func _wall_multimesh(kind: String, entries: Array) -> void:
	if entries.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	mm.mesh = bm
	mm.instance_count = entries.size()
	for i in entries.size():
		var e: Array = entries[i]
		var top: float = e[1]
		var bottom: float = e[2] if e.size() > 3 else 0.0
		var p := _at(e[0], (top + bottom) * 0.5)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(T, top - bottom, T)), p))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = WorldTex.wall(kind)
	scene.add_child(mmi)


## A stream in its channel: banks falling from the ground to a bed of mud, and the water lying
## between them, below the level of the land.
func _streams() -> void:
	for stream: Dictionary in village.streams:
		var half := float(stream.width) / 2.0
		var across := [[-(half + 1.0), 0.04], [-(half + 0.2), -0.22], [-(half - 1.0), -0.95], [half - 1.0, -0.95], [half + 0.2, -0.22], [half + 1.0, 0.04]]
		var earth := StandardMaterial3D.new()
		earth.albedo_texture = load("res://assets/polyhaven/tex/brown_mud_diff.jpg")
		earth.albedo_color = Color(0.62, 0.58, 0.5)
		earth.roughness = 0.9
		earth.cull_mode = BaseMaterial3D.CULL_DISABLED
		earth.uv1_scale = Vector3(0.4, 0.4, 0.4)
		scene.add_child(_ribbon(stream.points, across, earth))
		var water := StandardMaterial3D.new()
		water.albedo_color = Color(0.035, 0.05, 0.04)
		water.roughness = 0.06
		water.metallic = 0.3
		water.metallic_specular = 0.9
		var surface := _ribbon(stream.points, [[-(half + 0.3), -0.32], [half + 0.3, -0.32]], water)
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scene.add_child(surface)


## A strip of ground along a line of points, shaped across by [how far to the side, how high]
## from one edge to the other.
func _ribbon(points: PackedVector2Array, across: Array, material: Material) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	var gone := 0.0
	for k in points.size():
		var along := (points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]).normalized()
		var side := Vector2(-along.y, along.x)
		if k > 0:
			gone += points[k].distance_to(points[k - 1])
		var row := []
		for step: Array in across:
			var at := points[k] + side * float(step[0])
			row.append([Vector3(at.x, float(step[1]), at.y), Vector2(float(step[0]), gone)])
		rows.append(row)
	for k in rows.size() - 1:
		for n in across.size() - 1:
			for corner: Array in [rows[k][n], rows[k + 1][n], rows[k + 1][n + 1], rows[k][n], rows[k + 1][n + 1], rows[k][n + 1]]:
				tool.set_uv(corner[1])
				tool.add_vertex(corner[0])
	tool.generate_normals()
	var made := MeshInstance3D.new()
	made.mesh = tool.commit()
	made.material_override = material
	return made


## A village's walls stop a man themselves; its deep water still needs something to.
func _collide_deep_water() -> void:
	for y in layout.height:
		var run_start := -1
		for x in layout.width + 1:
			var deep := x < layout.width and layout.kind(Vector2i(x, y)) == TileLayout.DEEP
			if deep and run_start < 0:
				run_start = x
			elif not deep and run_start >= 0:
				var a := _at(Vector2i(run_start, y))
				var b := _at(Vector2i(x - 1, y))
				var cs := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3((x - run_start) * T, WALL_COLLIDE_HEIGHT, T)
				cs.shape = box
				cs.position = Vector3((a.x + b.x) * 0.5, WALL_COLLIDE_HEIGHT * 0.5, a.z)
				solid.add_child(cs)
				run_start = -1


## Walls, deep water and the forest keep you out, as they keep out everyone who walks the map.
func _collide_solid_tiles() -> void:
	for y in layout.height:
		var run_start := -1
		for x in layout.width + 1:
			var blocked := x < layout.width and layout.solid(Vector2i(x, y))
			if blocked and run_start < 0:
				run_start = x
			elif not blocked and run_start >= 0:
				var a := _at(Vector2i(run_start, y))
				var b := _at(Vector2i(x - 1, y))
				var cs := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3((x - run_start) * T, WALL_COLLIDE_HEIGHT, T)
				cs.shape = box
				cs.position = Vector3((a.x + b.x) * 0.5, WALL_COLLIDE_HEIGHT * 0.5, a.z)
				solid.add_child(cs)
				run_start = -1


# ------------------------------------------------------------------ roofs, windows, doors

func _buildings() -> void:
	for b in map.buildings:
		if not b.walled:
			continue
		var r: Rect2i = b.rect
		var wood: bool = b.wall_kind == TileLayout.TIMBER_WALL
		var hw: float = b.wall_height
		var along_x := r.size.x >= r.size.y
		var length := float(r.size.x if along_x else r.size.y) * T + 0.9
		var span := float(r.size.y if along_x else r.size.x) * T + 0.5
		var rise := span * 0.42
		var sl := sqrt(pow(span / 2.0, 2.0) + rise * rise)
		var th := atan2(rise, span / 2.0)
		var ov := 0.5
		var centre := layout.to_world(Vector2(r.position) + Vector2(r.size) * 0.5)
		var roof: Variant = b.get("roof")
		var base := Transform3D(Basis(Vector3.UP, 0.0 if along_x else PI / 2.0), Vector3(centre.x, hw if roof != null else 2.2, centre.y))
		var dark := Props.wood(0x2a2018)
		var gable_mat := WorldTex.wall("daub") if wood else WorldTex.wall("well")
		if roof == "thatch":
			var thatch := WorldTex.surface("thatch")
			for sg in [-1.0, 1.0]:
				var slope := Transform3D(Basis(Vector3.RIGHT, sg * th), Vector3(0, rise / 2.0 - sin(th) * ov / 2.0, sg * (span / 4.0 + cos(th) * ov / 2.0)))
				batch.add_box(Vector3(length, 0.3, sl + ov), base * slope, thatch, 1.0)
			batch.add_box(Vector3(length + 0.1, 0.26, 0.7), base * Transform3D(Basis(), Vector3(0, rise + 0.08, 0)), thatch, 1.0)
			for sg in [-1.0, 1.0]:
				var gable := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(sg * (length / 2.0 - 0.75), 0, 0))
				batch.geo(gable_mat).prism(base * gable, span - 0.6, rise - 0.2, 0.3, Color.WHITE)
			batch.add_box(Vector3(length - 0.6, 0.16, 0.16), base * Transform3D(Basis(), Vector3(0, rise - 0.22, 0)), dark)
			var nb := maxi(1, roundi(length / 3.2))
			for i in nb:
				var x := -length / 2.0 + (i + 0.5) * length / nb
				batch.add_box(Vector3(0.18, 0.18, span - 0.5), base * Transform3D(Basis(), Vector3(x, 0.02, 0)), dark)
				batch.add_box(Vector3(0.14, rise - 0.3, 0.14), base * Transform3D(Basis(), Vector3(x, rise / 2.0 - 0.1, 0)), dark)
				for sg in [-1.0, 1.0]:
					batch.add_box(Vector3(0.12, 0.12, sl - 0.3), base * Transform3D(Basis(Vector3.RIGHT, sg * th), Vector3(x, rise / 2.0 - 0.14, sg * span / 4.0)), dark)
		elif roof == "slab":
			var flat_base := Transform3D(Basis(), Vector3(centre.x, hw, centre.y))
			batch.add_box(Vector3(r.size.x * T + 0.1, 0.4, r.size.y * T + 0.1), flat_base * Transform3D(Basis(), Vector3(0, 0.2, 0)), WorldTex.wall("slab"))
		elif roof == "rafters":
			var n := floori(length / 2.2)
			var charred := WorldTex.surface("charred")
			for i in n:
				if rng.randf() < 0.3:
					continue
				var x := -length / 2.0 + 1.0 + i * 2.2
				for sg in [-1.0, 1.0]:
					if rng.randf() < 0.25:
						continue
					batch.add_box(Vector3(0.15, 0.15, sl), base * Transform3D(Basis(Vector3.RIGHT, sg * th), Vector3(x, rise / 2.0, sg * span / 4.0)), charred)
		if _is_whole(b) and hw >= 2.6:
			_windows(b, wood)
		_doors(b)


func _windows(b: Dictionary, wood: bool) -> void:
	var r: Rect2i = b.rect
	var sides := []
	for x in range(r.position.x + 1, r.end.x - 1):
		sides.append([Vector2i(x, r.position.y), Vector2(0, -1)])
		sides.append([Vector2i(x, r.end.y - 1), Vector2(0, 1)])
	for y in range(r.position.y + 1, r.end.y - 1):
		sides.append([Vector2i(r.position.x, y), Vector2(-1, 0)])
		sides.append([Vector2i(r.end.x - 1, y), Vector2(1, 0)])
	var pane := Props.flat(0x070605)
	var frame := Props.wood(0x2e2218)
	var shutter := Props.wood(0x4a3822)
	var band := Props.iron()
	var sill := WorldTex.wall("well")
	for s in sides:
		var t: Vector2i = s[0]
		var n: Vector2 = s[1]
		var k := layout.kind(t)
		if (k != TileLayout.TIMBER_WALL and k != TileLayout.STONE_WALL) or rng.randf() > (0.5 if wood else 0.34):
			continue
		if t in b.door_tiles:
			continue
		for sgn in [1.0, -1.0]:
			var p := _at(t) + Vector3(n.x * sgn * 1.012, 0, n.y * sgn * 1.012)
			var o := Transform3D(Basis(Vector3.UP, atan2(n.x * sgn, n.y * sgn)), p)
			if wood:
				_piece(o, Vector3(0.74, 0.8, 0.03), pane, Vector3(0, 1.6, 0), 0.0)
				_piece(o, Vector3(0.86, 0.07, 0.07), frame, Vector3(0, 2.04, 0.02), 0.0)
				_piece(o, Vector3(0.9, 0.08, 0.1), frame, Vector3(0, 1.17, 0.03), 0.0)
				for side in [-1.0, 1.0]:
					_piece(o, Vector3(0.07, 0.86, 0.07), frame, Vector3(side * 0.4, 1.6, 0.02), 0.0)
				_piece(o, Vector3(0.04, 0.8, 0.04), frame, Vector3(0, 1.6, 0.02), 0.0)
				_piece(o, Vector3(0.74, 0.04, 0.04), frame, Vector3(0, 1.6, 0.02), 0.0)
				if sgn > 0.0:
					for side in [-1.0, 1.0]:
						var yaw: float = side * (0.35 + rng.randf() * 0.7)
						_piece(o, Vector3(0.36, 0.8, 0.035), shutter, Vector3(side * 0.6, 1.6, 0.06), yaw)
						for y in [1.36, 1.84]:
							_piece(o, Vector3(0.34, 0.04, 0.045), band, Vector3(side * 0.6, y, 0.07), yaw)
			else:
				_piece(o, Vector3(0.2, 1.0, 0.03), pane, Vector3(0, 1.75, 0), 0.0)
				if sgn > 0.0:
					_piece(o, Vector3(0.34, 0.08, 0.08), sill, Vector3(0, 1.2, 0.03), 0.0)
					_piece(o, Vector3(0.34, 0.08, 0.08), sill, Vector3(0, 2.3, 0.03), 0.0)


func _piece(o: Transform3D, size: Vector3, mat: Material, at: Vector3, yaw: float) -> void:
	batch.add_box(size, o * Transform3D(Basis(Vector3.UP, yaw), at), mat)


## A door thrown back against the wall where the house still stands, lying in the dirt where it does not.
func _doors(b: Dictionary) -> void:
	var leaf := Props.wood(0x3a2c1e)
	var band := Props.iron()
	var whole := _is_whole(b)
	for i in b.door_tiles.size():
		if rng.randf() < 0.25:
			continue
		var t: Vector2i = b.door_tiles[i]
		var outside: Vector2 = b.doors[i]
		var tile_p := layout.tile_centre(t)
		var away := (outside - tile_p).normalized()
		var o := Transform3D()
		if whole:
			var ox := signf(away.x)
			var oz := signf(away.y)
			var pos := _at(t) + Vector3(1.5 if oz != 0.0 else ox * 1.06, 0, 1.5 if ox != 0.0 else oz * 1.06)
			o = Transform3D(Basis(Vector3.UP, 0.0 if oz != 0.0 else PI / 2.0), pos)
		else:
			var lie := outside + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
			o = Transform3D(Basis(Vector3.UP, rng.randf() * 6.0) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(lie.x, 0.04, lie.y))
		batch.add_box(Vector3(0.94, 1.96, 0.07), o * Transform3D(Basis(), Vector3(0, 0.98, 0)), leaf)
		for y in [0.45, 1.5]:
			batch.add_box(Vector3(0.9, 0.08, 0.1), o * Transform3D(Basis(), Vector3(0, y, 0)), band)


# ------------------------------------------------------------------ water, props, fires

func _water() -> void:
	var g := MeshKit.Geo.new()
	for y in layout.height:
		for x in layout.width:
			var k := layout.kind(Vector2i(x, y))
			if k != TileLayout.WATER and k != TileLayout.DEEP:
				continue
			var p := _at(Vector2i(x, y), 0.05)
			var c := Color(0.4, 0.55, 0.6) if k == TileLayout.DEEP else Color.WHITE
			var r := T / 2.0
			var ids := [g.vertex(p + Vector3(-r, 0, -r), Vector3.UP, Vector2(0, 0), c), g.vertex(p + Vector3(r, 0, -r), Vector3.UP, Vector2(1, 0), c),
				g.vertex(p + Vector3(r, 0, r), Vector3.UP, Vector2(1, 1), c), g.vertex(p + Vector3(-r, 0, r), Vector3.UP, Vector2(0, 1), c)]
			g.quad(ids[0], ids[1], ids[2], ids[3])
	if g.verts.is_empty():
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.03, 0.045, 0.036)
	m.vertex_color_use_as_albedo = false
	m.roughness = 0.06
	m.metallic = 0.3
	m.metallic_specular = 0.9
	var mi := MeshInstance3D.new()
	mi.mesh = g.commit(false)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(mi)


func _props() -> void:
	for p in layout.data.get("props", []):
		var at := layout.to_world(Vector2(float(p.x), float(p.y)))
		var xf := Transform3D(Basis(Vector3.UP, float(p.rot)), Vector3(at.x, 0, at.y))
		Props.add(scene, str(p.type), xf, rng, flames)
		_block(str(p.type), at)
	for f in layout.data.get("fires", []):
		var at := layout.to_world(Vector2(float(f.x), float(f.y)))
		Props.add(scene, str(f.kind), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(at.x, 0, at.y)), rng, flames)
		_block(str(f.kind), at)


func _containers() -> void:
	for c in map.containers:
		var at: Vector2 = c.pos
		var held := Node3D.new()
		held.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(at.x, 0, at.y))
		scene.add_child(held)
		Props.add(held, str(c.kind), Transform3D.IDENTITY, rng, flames)
		stood[str(c.get("id", ""))] = {"kind": str(c.kind), "at": at, "held": held, "block": _block(str(c.kind), at)}


## Moves each thing to search off whatever really stands where the map put it (a table forged into
## a hall, a rock, a wall) and out of every doorway to the nearest clear place in the same building, or out of doors if it
## was out of doors (ContainerSpots). Call it once the world has stood for a physics frame.
## Returns id -> where it now stands, for those that moved.
func settle_containers() -> Dictionary:
	var space := scene.get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	var form := CylinderShape3D.new()
	form.height = SETTLE_BAND.y - SETTLE_BAND.x
	probe.shape = form
	var moved := {}
	var taken := []
	var ways := []
	if village:
		for b in village.buildings:
			ways.append_array(VillagePlan.ways_through(b))
	for id: String in stood:
		var thing: Dictionary = stood[id]
		form.radius = maxf(PropPieces.blocks(str(thing.kind)), SETTLE_ROOM)
		var home := _building_at(thing.at)
		var free := func(place: Vector2) -> bool:
			if _building_at(place, -SETTLE_ROOM if home >= 0 else SETTLE_ROOM) != home:
				return false
			if ContainerSpots.in_a_way(place, PropPieces.blocks(str(thing.kind)), ways):
				return false
			probe.transform = Transform3D(Basis(), Vector3(place.x, (SETTLE_BAND.x + SETTLE_BAND.y) / 2.0, place.y))
			for hit: Dictionary in space.intersect_shape(probe, 8):
				var body := hit.collider as StaticBody3D
				if body == null:
					continue
				if body != solid or solid.shape_owner_get_owner(solid.shape_find_owner(int(hit.shape))) != thing.block:
					return false
			return true
		var at: Vector2 = ContainerSpots.settle(thing.at, taken, free)
		taken.append(at)
		if at == thing.at:
			continue
		(thing.held as Node3D).position = Vector3(at.x, 0, at.y)
		if thing.block:
			(thing.block as CollisionShape3D).position = Vector3(at.x, 0.8, at.y)
		thing.at = at
		moved[id] = at
	return moved


## Which of the map's buildings a place is in (its place in the list), each building's walls pushed
## out by a margin; -1 out of doors.
func _building_at(place: Vector2, margin := 0.0) -> int:
	if village == null:
		return -1
	for i in village.buildings.size():
		if Geometry2D.is_point_in_polygon(place, VillagePlan.footprint(village.buildings[i], margin)):
			return i
	return -1


func _block(kind: String, at: Vector2) -> CollisionShape3D:
	if PropPieces.blocks(kind) <= 0.0:
		return null
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = PropPieces.blocks(kind)
	cyl.height = 1.6
	cs.shape = cyl
	cs.position = Vector3(at.x, 0.8, at.y)
	solid.add_child(cs)
	return cs


func _fires() -> void:
	for f in flames:
		var fire := Flame.new()
		scene.add_child(fire)
		fire.setup(f[0], f[1])


# ------------------------------------------------------------------ horizon and edges

## Two ridges of far hills beyond the trees, long-backed and low, coloured like the haze so they
## give a horizon.
func _hills() -> void:
	var g := MeshKit.Geo.new()
	var r0 := layout.half_size() + 140.0
	var seg := 360
	for ring in 2:
		var k := 0.97 if ring == 1 else 0.8
		for i in seg + 1:
			var a := TAU * i / seg
			var r := r0 + ring * 120.0
			var kk := 1.0 + ring * 0.8
			var top := 24.0 + 34.0 * kk * (0.5 + 0.5 * sin(a * 3.0 + kk * 9.0)) * (0.6 + 0.4 * sin(a * 7.0 + kk * 4.0)) + 5.0 * sin(a * 13.0 + kk) + 1.5 * sin(a * 29.0 + kk * 3.0)
			g.vertex(Vector3(cos(a) * r, -3.0, sin(a) * r), Vector3.UP, Vector2.ZERO, Color(k * 0.93, k * 0.96, k * 0.9))
			g.vertex(Vector3(cos(a) * (r + 60.0), top, sin(a) * (r + 60.0)), Vector3.UP, Vector2.ZERO, Color(k, k, k))
		var base := ring * (seg + 1) * 2
		for i in seg:
			var v0 := base + i * 2
			g.tri(v0, v0 + 1, v0 + 2)
			g.tri(v0 + 2, v0 + 1, v0 + 3)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.albedo_color = Color(0.5, 0.52, 0.52)
	hills = MeshInstance3D.new()
	hills.mesh = g.commit(false)
	hills.material_override = m
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(hills)


## The hills take the colour of the horizon, a shade darker.
func set_horizon(col: Color) -> void:
	if hills:
		(hills.material_override as StandardMaterial3D).albedo_color = col * 0.62


func _bounds() -> void:
	var edge := layout.half_size()
	for side in [Vector3(edge, 0, 0), Vector3(-edge, 0, 0), Vector3(0, 0, edge), Vector3(0, 0, -edge)]:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.0, 40.0, edge * 2.0) if side.x != 0.0 else Vector3(edge * 2.0, 40.0, 1.0)
		cs.shape = box
		cs.position = side + Vector3(0, 20, 0)
		solid.add_child(cs)
