class_name WorldGround
extends RefCounted
## The photographed ground of a map: one plane under it all, blended tile by tile from the layers
## of the tiles' kinds and shaded by what stands on them (trees, water, walls, a fire's light), and
## the solid floor that holds everyone up.

const GROUND_HALF := 420.0
const FLOOR_THICKNESS := 1.0
const DEFAULT_LAYER := 1
const WALL_LAYER_SOURCES := [TileLayout.WOOD, TileLayout.STONE, TileLayout.COBBLE]   # a wall takes the floor beside it
const LAYERS := {TileLayout.GRASS: 0, TileLayout.DIRT: 1, TileLayout.WOOD: 5, TileLayout.STONE: 4, TileLayout.TREE: 6,
	TileLayout.WATER: 7, TileLayout.BUSH: 0, TileLayout.DEEP: 7, TileLayout.LOW_WALL: 0, TileLayout.MUD: 2,
	TileLayout.COBBLE: 3, TileLayout.DOOR: 4, TileLayout.REED: 2, TileLayout.ROCK: 1, TileLayout.DITCH: 2}
const SHADE_PLAIN := Color(0.5, 0.5, 0.5)
const SHADE_TREE := Color(0.35, 0.34, 0.32)
const SHADE_WATER := Color(0.43, 0.45, 0.43)
const SHADE_DEEP := Color(0.22, 0.26, 0.27)
const SHADE_WALL := Color(0.27, 0.26, 0.24)
const ROOFED_DIM := 0.8
const FIRE_GLOW_METRES := 6.0     # a fire lights the ground this far round
const FIRE_GLOW_STRENGTH := 0.34
const FIRE_TINT := Vector3(0.5, 0.38, 0.2)
const SHADE_RESOLUTION := 4       # pixels of the shade map to a tile
const SHADE_MAX := 2048
const CHANNEL_MARGIN := 0.35      # metres: the ground is cut away this near a stream's water
const NEIGHBOURS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var world: TileWorld


func _init(owner_world: TileWorld) -> void:
	world = owner_world


func lay() -> void:
	var layout := world.layout
	var shade := _shade_image()
	_light_fires(shade)
	_blur(shade)
	var w := layout.width
	var h := layout.height
	shade.resize(mini(w * SHADE_RESOLUTION, SHADE_MAX), mini(h * SHADE_RESOLUTION, SHADE_MAX), Image.INTERPOLATE_BILINEAR)
	var mat := WorldTex.ground_material(ImageTexture.create_from_image(_index_image()), ImageTexture.create_from_image(shade), Vector2(w, h))
	mat.set_shader_parameter("tile_size", world.T)
	if world.village and not world.village.streams.is_empty():   # the ground is cut away where a stream runs in its channel
		mat.set_shader_parameter("hole", ImageTexture.create_from_image(_channel_image()))
	_add_plane(mat)
	_add_floor()


func _layer_of(t: Vector2i) -> int:
	var layout := world.layout
	var k := layout.kind(t)
	if k == TileLayout.STONE_WALL or k == TileLayout.TIMBER_WALL or k == TileLayout.DOOR:
		for d: Vector2i in NEIGHBOURS:
			var n := layout.kind(t + d)
			if WALL_LAYER_SOURCES.has(n):
				return LAYERS[n]
		return DEFAULT_LAYER
	return LAYERS[k] if LAYERS.has(k) else DEFAULT_LAYER


func _index_image() -> Image:
	var index := Image.create(world.layout.width, world.layout.height, false, Image.FORMAT_R8)
	for y in world.layout.height:
		for x in world.layout.width:
			index.set_pixel(x, y, Color(_layer_of(Vector2i(x, y)) / 255.0, 0, 0))
	return index


func _shade_of(k: int) -> Color:
	match k:
		TileLayout.TREE:
			return SHADE_TREE
		TileLayout.WATER:
			return SHADE_WATER
		TileLayout.DEEP, TileLayout.DITCH:
			return SHADE_DEEP
		TileLayout.STONE_WALL, TileLayout.TIMBER_WALL, TileLayout.DOOR:
			return SHADE_WALL
	return SHADE_PLAIN


func _shade_image() -> Image:
	var shade := Image.create(world.layout.width, world.layout.height, false, Image.FORMAT_RGB8)
	for y in world.layout.height:
		for x in world.layout.width:
			var t := Vector2i(x, y)
			var c := _shade_of(world.layout.kind(t))
			if world.roofed.has(t):
				c *= ROOFED_DIM
			shade.set_pixel(x, y, c)
	return shade


func _light_fires(shade: Image) -> void:
	var w := world.layout.width
	var h := world.layout.height
	for f in world.layout.data.get("fires", []):
		var ft := Vector2(float(f.x), float(f.y))
		var glow := FIRE_GLOW_METRES / world.T   # in tiles
		for y in range(int(ft.y - glow), int(ft.y + glow) + 1):
			for x in range(int(ft.x - glow), int(ft.x + glow) + 1):
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var k := clampf(1.0 - Vector2(x + 0.5, y + 0.5).distance_to(ft) / glow, 0.0, 1.0) * FIRE_GLOW_STRENGTH
				var c := shade.get_pixel(x, y)
				shade.set_pixel(x, y, Color(c.r + k * FIRE_TINT.x, c.g + k * FIRE_TINT.y, c.b + k * FIRE_TINT.z))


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


func _channel_image() -> Image:
	var hole := Image.create(world.layout.width, world.layout.height, false, Image.FORMAT_R8)
	var layout := world.layout
	for stream: Dictionary in world.village.streams:
		var points: PackedVector2Array = stream.points
		var reach := float(stream.width) / 2.0 + CHANNEL_MARGIN
		for k in points.size() - 1:
			var low := layout.to_tile(points[k].min(points[k + 1]) - Vector2.ONE * reach)
			var high := layout.to_tile(points[k].max(points[k + 1]) + Vector2.ONE * reach)
			for y in range(maxi(low.y, 0), mini(high.y, layout.height - 1) + 1):
				for x in range(maxi(low.x, 0), mini(high.x, layout.width - 1) + 1):
					var middle := layout.tile_centre(Vector2i(x, y))
					if middle.distance_to(Geometry2D.get_closest_point_to_segment(middle, points[k], points[k + 1])) < reach:
						hole.set_pixel(x, y, Color.WHITE)
	return hole


func _add_plane(mat: Material) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(GROUND_HALF * 2.0, GROUND_HALF * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.scene.add_child(mi)


func _add_floor() -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(GROUND_HALF * 2.0, FLOOR_THICKNESS, GROUND_HALF * 2.0)
	cs.shape = box
	cs.position = Vector3(0, -FLOOR_THICKNESS * 0.5, 0)
	world.solid.add_child(cs)
