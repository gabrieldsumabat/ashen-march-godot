class_name TileWorld
extends RefCounted
## Builds a raid map in 3D: the photographed ground blended tile by tile, the containers, the
## forest beyond the edge and far hills for a horizon. A village (MapDb.village) also has water,
## and its buildings, trees, fences and props are the forged ones stood up where its plan has them
## (VillageDress), with their own true walls and doors that open. The combat test's clearing
## (ClearingGrid) has only ground and trees, kept out of by its solid tiles. The work is split
## into parts that each hold a back-reference to this: WorldGround, WorldStreams, WorldSolids,
## WorldContainers and WorldHorizon.

const EDGE_BAND := 26.0

var scene: Node3D
var layout: TileLayout
var map: Dictionary
var rng: RandomNumberGenerator
var roofed := {}          # Vector2i -> the wall height of the whole building over it
var solid: StaticBody3D
var floor_body: StaticBody3D   # the ground itself, apart from what stands on it
var land := Relief.new()  # the lie of the land: flat, unless the village's plan has hills and pits
var flames: Array = []    # [Vector3, size]
var T := TileLayout.TILE  # the layout's own tile, metres
var dress: VillageDress   # the forged village, if the map is one
var village: VillagePlan  # and its plan
var solids: WorldSolids
var without: Array = []
var containers: WorldContainers
var horizon: WorldHorizon


## without: the sides that have left the map (HolyWar): what was theirs does not stand.
static func build(scene: Node3D, layout: TileLayout, map: Dictionary, rng: RandomNumberGenerator, without: Array = []) -> TileWorld:
	var w := TileWorld.new()
	w.without = without
	w.scene = scene
	w.layout = layout
	w.map = map
	w.rng = rng
	w.T = layout.tile
	w.solid = StaticBody3D.new()
	scene.add_child(w.solid)
	w.floor_body = StaticBody3D.new()
	scene.add_child(w.floor_body)
	var village := MapDb.village(str(map.get("village", "")))
	w.village = village
	if village:
		w.land = village.relief
	w.roofed = layout.data.get("roofed", {})
	w.solids = WorldSolids.new(w)
	w.containers = WorldContainers.new(w)
	w.horizon = WorldHorizon.new(w)
	WorldGround.new(w).lay()
	LongWork.breathe()
	if village:
		w.dress = VillageDress.build(scene, village, true, true, without)
		w.dress.ground_bodies = [w.floor_body.get_rid()]
		w.dress.stand_signs(village, w._named_places())
		w.solids.collide_deep_water()
		WorldStreams.new(w).lay()
	else:
		w.solids.collide_solid_tiles()
	w._props()
	w.containers.stand()
	LongWork.breathe()
	w._grow_plants()
	LongWork.breathe()
	w.horizon.raise()
	w.solids.bounds()
	w._fires()
	return w


func settle_containers() -> Dictionary:
	return containers.settle()


func set_horizon(col: Color) -> void:
	horizon.tint(col)


## Where a tile's middle is, at a height over the flat.
func tile_at(t: Vector2i, y := 0.0) -> Vector3:
	var p := layout.tile_centre(t)
	return Vector3(p.x, y, p.y)


## The places a signpost may name: every part of the village with a name, and every way out.
func _named_places() -> Array:
	var named: Array = []
	for zone: Dictionary in village.zones:
		named.append({"name": zone.name, "at": zone.pos})
	for way: Dictionary in map.get("exits", []):
		if village.places.has(str(way.id)):
			named.append({"name": way.name, "at": village.places[str(way.id)]})
	return named


func _ruins() -> Array:
	var out := []
	for b in map.buildings:
		if b.get("roof") == "rafters" or (b.walled and b.get("roof") == null):
			out.append(b)
	return out


func _grow_plants() -> void:
	var plants := Plants.new(scene, layout, rng)
	plants.land = land
	plants.forged = village != null
	var whole: Array = layout.data.get("env", {}).get("whole_trees_within", [])   # [x, z, metres]: beyond it a tile map's trees are the lighter ones
	if whole.size() == 3:
		plants.near = Vector2(whole[0], whole[1])
		plants.near_radius = whole[2]
	var trees: Array = layout.data.get("env", {}).get("trees", [])
	if trees.size() == 3:
		plants.weights = Vector3(trees[0], trees[1], trees[2])
	plants.grow(_ruins(), EDGE_BAND)


func _props() -> void:
	for p in layout.data.get("props", []):
		var at := layout.to_world(Vector2(float(p.x), float(p.y)))
		var xf := Transform3D(Basis(Vector3.UP, float(p.rot)), land.on_the_ground(at))
		Props.add(scene, str(p.type), xf, rng, flames)
		solids.block(str(p.type), at)
	for f in layout.data.get("fires", []):
		if str(f.get("of", "")) in without:
			continue
		var at := layout.to_world(Vector2(float(f.x), float(f.y)))
		Props.add(scene, str(f.kind), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), land.on_the_ground(at)), rng, flames)
		solids.block(str(f.kind), at)


func _fires() -> void:
	for f in flames:
		var fire := Flame.new()
		scene.add_child(fire)
		fire.setup(f[0], f[1])
