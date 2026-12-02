class_name TileWorld
extends RefCounted
## Builds a raid map in 3D: the photographed ground blended tile by tile, the containers, the
## forest beyond the edge and far hills for a horizon. A village (MapDb.village) also has water,
## and its buildings, trees, fences and props are the forged ones stood up where its plan has them
## (VillageDress), with their own true walls and doors that open. The combat test's clearing
## (ClearingGrid) has only ground and trees, kept out of by its solid tiles.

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
	w.roofed = layout.data.get("roofed", {})
	w._ground()
	if village:
		w.dress = VillageDress.build(scene, village, true, true)
		w.dress.stand_signs(village, w._named_places())
		w._collide_deep_water()
		w._streams()
	else:
		w._collide_solid_tiles()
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
	w._fires()
	return w


func _at(t: Vector2i, y := 0.0) -> Vector3:
	var p := layout.tile_centre(t)
	return Vector3(p.x, y, p.y)


func _ruins() -> Array:
	var out := []
	for b in map.buildings:
		if b.get("roof") == "rafters" or (b.walled and b.get("roof") == null):
			out.append(b)
	return out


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


# ------------------------------------------------------------------ props, fires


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
