class_name VillageDress
extends RefCounted
## Stands a village (VillagePlan) up in a scene: every forged building where the plan has it and
## turned as the plan turns it, the trees, the scrub, the fences and what was set down by hand.
## The same for a raid and for the scene the village is judged in.

const SUNK := 0.1         # a building is sunk by this, so its floor is at the ground and a man walks in with no step
const OPEN_SHARE := 0.4   # of the doors of houses left standing, how many were left open

var doors: Array[Door] = []
var pieces: Node3D        # everything stood up, under one node


## solid: walls, trunks and props stop whoever walks into them. sunk: buildings are set down
## into the ground by SUNK (for a walker with no legs to climb a doorstep).
static func build(scene: Node3D, plan: VillagePlan, solid: bool, sunk: bool) -> VillageDress:
	var dress := VillageDress.new()
	dress.pieces = Node3D.new()
	dress.pieces.name = "Village"
	scene.add_child(dress.pieces)
	var chance := RandomNumberGenerator.new()
	chance.seed = plan.seed
	for b in plan.buildings:
		var made := ForgedPiece.make(str(b.piece), solid)
		made.position = Vector3(b.at.x, -SUNK if sunk else 0.0, b.at.y)
		made.rotation.y = float(b.turn)
		dress.pieces.add_child(made)
		for door in ForgedPiece.doors(made):   # a looted village: the burnt houses stand open, and many of the rest
			door.stand(bool(b.burnt) or chance.randf() < OPEN_SHARE)
			dress.doors.append(door)
	for thing: Dictionary in plan.trees() + plan.scrub() + plan.fence_lengths() + plan.props() + plan.bridges():
		dress._set_down(thing, solid)
	return dress


## A tree, a length of fence or a prop where the plan has it: a forged piece, or one of the
## photographed models.
func _set_down(thing: Dictionary, solid: bool) -> void:
	var made: Node3D
	if str(thing.get("piece", "")) != "":
		made = ForgedPiece.make(str(thing.piece), solid)
	else:
		made = (load("res://assets/polyhaven/models/%s/%s.gltf" % [thing.model, thing.model]) as PackedScene).instantiate()
		if solid and not str(thing.model).begins_with("shrub"):
			ForgedPiece.make_solid(made)
	made.position = Vector3(thing.at.x, 0, thing.at.y)
	made.rotation.y = float(thing.turn)
	made.scale = Vector3.ONE * float(thing.get("scale", 1.0))
	pieces.add_child(made)


## The shut door nearest a place within reach, or null.
func shut_door_by(place: Vector3, reach: float) -> Door:
	var nearest: Door = null
	var best := reach
	for door in doors:
		if door.swing.open:
			continue
		var d := door.middle().distance_to(place)
		if d < best:
			best = d
			nearest = door
	return nearest


## Corrects a grid drawn from the plan against what really stands here: wherever something that
## was forged (a table, a hearth, a cart) fills a tile at the height of a man's knees to his
## chest, the tile is made a thing to walk round. Doors and ways through are left as they are.
## Call it once the pieces have been in the scene for a physics frame.
func correct(layout: TileLayout, plan: VillagePlan) -> int:
	var space := pieces.get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(layout.tile * 0.7, 1.0, layout.tile * 0.7)
	probe.shape = box
	var changed := 0
	for b in plan.buildings:
		var corners := VillagePlan.footprint(b, 0.5)
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for c in corners:
			low = low.min(c)
			high = high.max(c)
		var from := layout.to_tile(low)
		var to := layout.to_tile(high)
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var t := Vector2i(x, y)
				if layout.solid(t) or layout.kind(t) == TileLayout.DOOR:
					continue
				var middle := layout.tile_centre(t)
				probe.transform = Transform3D(Basis(), Vector3(middle.x, 0.85, middle.y))
				for hit: Dictionary in space.intersect_shape(probe, 4):
					if hit.collider is StaticBody3D and pieces.is_ancestor_of(hit.collider):
						layout.put(t, TileLayout.LOW_WALL)
						changed += 1
						break
	return changed
