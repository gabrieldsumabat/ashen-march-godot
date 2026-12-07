class_name WorldSolids
extends RefCounted
## What stops a man in a map: runs of boxes over the tiles that block (a village's deep water, or
## a tile map's walls and forest), the invisible walls at the map's edge, and the cylinder a prop
## stands in.

const WALL_HEIGHT := 5.0
const EDGE_WALL_HEIGHT := 40.0
const EDGE_WALL_THICKNESS := 1.0
const PROP_HEIGHT := 1.6

var world: TileWorld


func _init(owner_world: TileWorld) -> void:
	world = owner_world


## A village's walls stop a man themselves; its deep water and its ditches still need something to.
func collide_deep_water() -> void:
	_collide_runs(func(t: Vector2i) -> bool: return world.layout.kind(t) in [TileLayout.DEEP, TileLayout.DITCH])


## Walls, deep water and the forest keep you out, as they keep out everyone who walks the map.
func collide_solid_tiles() -> void:
	_collide_runs(func(t: Vector2i) -> bool: return world.layout.solid(t))


## One box over each unbroken run of blocked tiles along a row.
func _collide_runs(blocking: Callable) -> void:
	var layout := world.layout
	for y in layout.height:
		var run_start := -1
		for x in layout.width + 1:
			var blocked: bool = x < layout.width and blocking.call(Vector2i(x, y))
			if blocked and run_start < 0:
				run_start = x
			elif not blocked and run_start >= 0:
				var a := world.tile_at(Vector2i(run_start, y))
				var b := world.tile_at(Vector2i(x - 1, y))
				var cs := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3((x - run_start) * world.T, WALL_HEIGHT, world.T)
				cs.shape = box
				cs.position = Vector3((a.x + b.x) * 0.5, WALL_HEIGHT * 0.5, a.z)
				world.solid.add_child(cs)
				run_start = -1


## An unseen wall along each edge of the ground men walk (TileLayout.bounds).
func bounds() -> void:
	var ground := world.layout.bounds
	var middle := ground.get_center()
	for side: Array in [[Vector2(ground.end.x, middle.y), true], [Vector2(ground.position.x, middle.y), true], [Vector2(middle.x, ground.end.y), false], [Vector2(middle.x, ground.position.y), false]]:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(EDGE_WALL_THICKNESS, EDGE_WALL_HEIGHT, ground.size.y) if side[1] else Vector3(ground.size.x, EDGE_WALL_HEIGHT, EDGE_WALL_THICKNESS)
		cs.shape = box
		cs.position = Vector3(side[0].x, EDGE_WALL_HEIGHT * 0.5, side[0].y)
		world.solid.add_child(cs)


## The shape a prop stands in, or null for one a man may walk through.
func block(kind: String, at: Vector2) -> CollisionShape3D:
	if PropPieces.blocks(kind) <= 0.0:
		return null
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = PropPieces.blocks(kind)
	cyl.height = PROP_HEIGHT
	cs.shape = cyl
	cs.position = Vector3(at.x, PROP_HEIGHT * 0.5, at.y)
	world.solid.add_child(cs)
	return cs
