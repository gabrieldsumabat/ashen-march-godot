class_name VillageBuilder
extends RefCounted
## Builds a map's static layout in blocks: ruined walls with door gaps, dirt roads, camps, the
## green, and a ring of forest. Everything is placed from MapDb, so the layout data and the 3D
## world can't drift apart.

const STONE := Color(0.46, 0.44, 0.41)
const TIMBER := Color(0.29, 0.21, 0.14)
const CHAR := Color(0.12, 0.1, 0.09)
const DIRT := Color(0.36, 0.28, 0.2)
const WALL := 0.45
const DOOR := 2.4
const HEIGHT := {"hall": 3.6, "church": 4.4, "cottage": 2.6, "barn": 3.0, "smithy": 2.7, "mill": 3.2, "undercroft": 1.7}
const STONE_KINDS := ["hall", "church", "smithy", "mill", "undercroft"]


static func build(scene: Node3D, map: Dictionary, rng: RandomNumberGenerator) -> void:
	var stone := MultiBlocks.new(STONE)
	var timber := MultiBlocks.new(TIMBER)
	var charred := MultiBlocks.new(CHAR)
	var road := MultiBlocks.new(DIRT)
	var solid := StaticBody3D.new()
	scene.add_child(solid)
	for b in map.get("buildings", []):
		_building(scene, b, rng, stone if b.kind in STONE_KINDS else timber, stone, charred, solid)
	var hub: Vector2 = map.anchors.hub
	for list_name in ["starts", "exits"]:
		for e in map.get(list_name, []):
			_road(scene, e.pos, hub, road, 2.6)
	for b in map.get("buildings", []):
		_road(scene, _door_point(b), hub, road, 1.4)
	for c in map.get("camps", []):
		_camp(scene, c.pos, timber, rng)
	_green(scene, hub, stone, timber, solid)
	_forest(scene, map, rng)
	_bounds(scene, float(map.half_size) + 3.0)
	for mb in [stone, timber, charred, road]:
		scene.add_child(mb.finish())


static func _building(scene: Node3D, b: Dictionary, rng: RandomNumberGenerator, wall_blocks: MultiBlocks, footing: MultiBlocks, charred: MultiBlocks, solid: StaticBody3D) -> void:
	var c: Vector2 = b.pos
	var half: Vector2 = b.size * 0.5
	var full: float = HEIGHT.get(b.kind, 2.6)
	var sides := {
		"north": [Vector2(c.x - half.x, c.y - half.y), Vector2(c.x + half.x, c.y - half.y)],
		"south": [Vector2(c.x - half.x, c.y + half.y), Vector2(c.x + half.x, c.y + half.y)],
		"west": [Vector2(c.x - half.x, c.y - half.y), Vector2(c.x - half.x, c.y + half.y)],
		"east": [Vector2(c.x + half.x, c.y - half.y), Vector2(c.x + half.x, c.y + half.y)],
	}
	for side in sides:
		var a: Vector2 = sides[side][0]
		var z: Vector2 = sides[side][1]
		var length := a.distance_to(z)
		var dir := (z - a) / length
		var door_from := (length - DOOR) * 0.5 if side == b.door else INF
		var run_start := 0.0
		var t := 0.0
		while t < length:
			var seg := minf(1.0, length - t)
			var mid := a + dir * (t + seg * 0.5)
			var in_door := t + seg > door_from and t < door_from + DOOR
			if in_door:
				if t > run_start:
					_collide(scene, solid, a + dir * run_start, a + dir * t, minf(full, 2.2))
				run_start = t + seg
			else:
				var h := full * (rng.randf_range(0.45, 1.0) if rng.randf() < 0.7 else 1.0)
				var ground := _top(scene, mid.x, mid.y)
				var size := Vector3(seg if absf(dir.x) > 0.5 else WALL, h, WALL if absf(dir.x) > 0.5 else seg)
				wall_blocks.add(Vector3(mid.x, ground + h * 0.5, mid.y), size)
				if wall_blocks != footing:
					footing.add(Vector3(mid.x, ground + 0.2, mid.y), size * Vector3(1.04, 0.0, 1.08) + Vector3(0, 0.4, 0))
			t += seg
		if length > run_start:
			_collide(scene, solid, a + dir * run_start, z, minf(full, 2.2))
	for i in rng.randi_range(1, 3):
		var p := c + Vector2(rng.randf_range(-half.x + 1, half.x - 1), rng.randf_range(-half.y + 1, half.y - 1))
		var ground := _top(scene, p.x, p.y)
		charred.add(Vector3(p.x, ground + 0.5, p.y), Vector3(0.25, 0.25, rng.randf_range(2.5, 4.5)), Vector3(rng.randf_range(-25, 25), rng.randf() * 180.0, 0))


static func _collide(scene: Node3D, solid: StaticBody3D, a: Vector2, z: Vector2, h: float) -> void:
	var mid := (a + z) * 0.5
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var along_x := absf(z.x - a.x) > absf(z.y - a.y)
	var length := a.distance_to(z)
	box.size = Vector3(length if along_x else WALL, h, WALL if along_x else length)
	cs.shape = box
	cs.position = Vector3(mid.x, _top(scene, mid.x, mid.y) + h * 0.5, mid.y)
	solid.add_child(cs)


static func _door_point(b: Dictionary) -> Vector2:
	var c: Vector2 = b.pos
	var half: Vector2 = b.size * 0.5
	match str(b.door):
		"north":
			return c + Vector2(0, -half.y - 1.5)
		"south":
			return c + Vector2(0, half.y + 1.5)
		"west":
			return c + Vector2(-half.x - 1.5, 0)
	return c + Vector2(half.x + 1.5, 0)


static func _road(scene: Node3D, from: Vector2, to: Vector2, blocks: MultiBlocks, width: float) -> void:
	var length := from.distance_to(to)
	var dir := (to - from) / maxf(length, 0.01)
	var yaw := rad_to_deg(atan2(dir.x, dir.y))
	var t := 0.0
	while t < length:
		var p := from + dir * t
		blocks.add(Vector3(p.x, _top(scene, p.x, p.y) + 0.02, p.y), Vector3(width, 0.06, 1.3), Vector3(0, yaw, 0))
		t += 1.0


static func _camp(scene: Node3D, at: Vector2, timber: MultiBlocks, rng: RandomNumberGenerator) -> void:
	for side in [-1.0, 1.0]:
		var tent := at + Vector2(side * 3.2, -2.0)
		var g := _top(scene, tent.x, tent.y)
		var col := Color(0.5, 0.45, 0.36)
		Mats.box(Vector3(1.9, 0.08, 2.6), col, Vector3(tent.x - 0.55, g + 0.75, tent.y), scene, Vector3(0, 0, 55))
		Mats.box(Vector3(1.9, 0.08, 2.6), col, Vector3(tent.x + 0.55, g + 0.75, tent.y), scene, Vector3(0, 0, -55))
	scene.call("_campfire", Vector3(at.x, 0, at.y))
	for i in 3:
		var p := at + Vector2(rng.randf_range(-3, 3), rng.randf_range(1.5, 3.0))
		timber.add(Vector3(p.x, _top(scene, p.x, p.y) + 0.2, p.y), Vector3(1.2, 0.4, 0.4), Vector3(0, rng.randf() * 180.0, 0))


static func _green(scene: Node3D, hub: Vector2, stone: MultiBlocks, timber: MultiBlocks, solid: StaticBody3D) -> void:
	var g := _top(scene, hub.x, hub.y)
	for i in 8:
		var a := TAU * i / 8.0
		stone.add(Vector3(hub.x + cos(a) * 1.0, g + 0.4, hub.y + sin(a) * 1.0), Vector3(0.7, 0.8, 0.5), Vector3(0, -rad_to_deg(a), 0))
	timber.add(Vector3(hub.x - 1.1, g + 1.2, hub.y), Vector3(0.15, 2.4, 0.15))
	timber.add(Vector3(hub.x + 1.1, g + 1.2, hub.y), Vector3(0.15, 2.4, 0.15))
	timber.add(Vector3(hub.x, g + 2.35, hub.y), Vector3(2.5, 0.15, 0.15))
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.3
	cyl.height = 1.6
	cs.shape = cyl
	cs.position = Vector3(hub.x, g + 0.8, hub.y)
	solid.add_child(cs)
	var gal := hub + Vector2(6, -4)
	var gg := _top(scene, gal.x, gal.y)
	timber.add(Vector3(gal.x, gg + 1.8, gal.y), Vector3(0.22, 3.6, 0.22))
	timber.add(Vector3(gal.x + 0.9, gg + 3.5, gal.y), Vector3(2.0, 0.2, 0.2))
	timber.add(Vector3(gal.x + 1.7, gg + 3.0, gal.y), Vector3(0.05, 0.9, 0.05))


static func _forest(scene: Node3D, map: Dictionary, rng: RandomNumberGenerator) -> void:
	var half: float = map.half_size
	var keep_clear := []
	for list_name in ["starts", "exits", "camps"]:
		for e in map.get(list_name, []):
			keep_clear.append(e.pos)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = scene.call("_pine_mesh")
	var spots: Array[Transform3D] = []
	var trunks := StaticBody3D.new()
	scene.add_child(trunks)
	for i in 1800:
		var x := rng.randf_range(-78.0, 78.0)
		var z := rng.randf_range(-78.0, 78.0)
		var r := Vector2(x, z).length()
		if r < 50.0 or (r < 60.0 and rng.randf() < 0.75):
			continue
		var p := Vector2(x, z)
		if keep_clear.any(func(k: Vector2) -> bool: return k.distance_to(p) < 9.0):
			continue
		if absf(x) < 3.5 or absf(z - 6.0) < 3.5:
			continue
		var s := rng.randf_range(0.8, 1.5)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.25), s))
		var t := Transform3D(b, Vector3(x, _top(scene, x, z) - 0.05, z))
		spots.append(t)
		if r < half + 6.0:
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.7 * s
			cyl.height = 4.0
			cs.shape = cyl
			cs.position = t.origin + Vector3(0, 2.0, 0)
			trunks.add_child(cs)
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	scene.add_child(mmi)


static func _bounds(scene: Node3D, edge: float) -> void:
	var body := StaticBody3D.new()
	scene.add_child(body)
	for side in [Vector3(edge, 0, 0), Vector3(-edge, 0, 0), Vector3(0, 0, edge), Vector3(0, 0, -edge)]:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.0, 40.0, edge * 2.0) if side.x != 0.0 else Vector3(edge * 2.0, 40.0, 1.0)
		cs.shape = box
		cs.position = side
		body.add_child(cs)


## Many boxes of one colour drawn as one MultiMesh.
class MultiBlocks:
	var colour: Color
	var transforms: Array[Transform3D] = []

	func _init(col: Color) -> void:
		colour = col

	func add(at: Vector3, size: Vector3, rot_deg := Vector3.ZERO) -> void:
		var b := Basis.from_euler(rot_deg * (PI / 180.0)) * Basis.from_scale(size)
		transforms.append(Transform3D(b, at))

	func finish() -> MultiMeshInstance3D:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var bm := BoxMesh.new()
		mm.mesh = bm
		mm.instance_count = transforms.size()
		for i in transforms.size():
			mm.set_instance_transform(i, transforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = Mats.flat(colour)
		return mmi


static func _top(scene: Node3D, x: float, z: float) -> float:
	return scene.call("block_top", x, z)
