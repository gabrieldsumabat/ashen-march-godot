class_name WorldContainers
extends WorldPart
## The map's containers stood in the world, and later settled: moved off whatever really stands
## where the map put them (a table forged into a hall, a rock, a wall) and out of every doorway.

const SETTLE_BAND := Vector2(0.3, 1.2)   # a thing to search must be clear of whatever stands between these heights, m
const SETTLE_ROOM := 0.4                 # and have this much room round its middle, and from a wall
const PROBE_HITS := 8
const BLOCK_HEIGHT := 0.8


## A thing to search as it stands in the world.
class Stood:
	var kind: String
	var at: Vector2
	var held: Node3D                 # what is drawn of it
	var block: CollisionShape3D      # what stops a man at it, or null

var stood := {}   # a container's id -> Stood


func stand() -> void:
	for c in world.map.containers:
		var at: Vector2 = c.pos
		var held := Node3D.new()
		held.transform = Transform3D(Basis(Vector3.UP, world.rng.randf() * TAU), world.land.on_the_ground(at))
		world.scene.add_child(held)
		Props.add(held, str(c.kind), Transform3D.IDENTITY, world.rng, world.flames)
		var thing := Stood.new()
		thing.kind = str(c.kind)
		thing.at = at
		thing.held = held
		thing.block = world.solids.block(str(c.kind), at)
		stood[str(c.get("id", ""))] = thing


## Moves each thing to search to the nearest clear place in the same building, or out of doors if it
## was out of doors (ContainerSpots). Call it once the world has stood for a physics frame.
## Returns id -> where it now stands, for those that moved.
func settle() -> Dictionary:
	var space := world.scene.get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	var form := CylinderShape3D.new()
	form.height = SETTLE_BAND.y - SETTLE_BAND.x
	probe.shape = form
	probe.exclude = [world.floor_body.get_rid()]
	var moved := {}
	var taken := []
	var ways := _doorways()
	for id: String in stood:
		var thing: Stood = stood[id]
		form.radius = maxf(PropPieces.blocks(thing.kind), SETTLE_ROOM)
		var at: Vector2 = ContainerSpots.settle(thing.at, taken, _is_clear(thing, probe, space, ways))
		taken.append(at)
		if at == thing.at:
			continue
		thing.held.position = world.land.on_the_ground(at)
		if thing.block:
			thing.block.position = world.land.on_the_ground(at) + Vector3.UP * BLOCK_HEIGHT
		thing.at = at
		moved[id] = at
	return moved


func _doorways() -> Array:
	var ways := []
	if world.village:
		for b in world.village.buildings:
			ways.append_array(VillagePlan.ways_through(b))
	return ways


## Whether a place is one the thing may stand: in its own building (or out of doors as it was), not
## in a doorway, and clear of every solid but its own.
func _is_clear(thing: Stood, probe: PhysicsShapeQueryParameters3D, space: PhysicsDirectSpaceState3D, ways: Array) -> Callable:
	var home := _building_at(thing.at)
	return func(place: Vector2) -> bool:
		if _building_at(place, -SETTLE_ROOM if home >= 0 else SETTLE_ROOM) != home:
			return false
		if ContainerSpots.in_a_way(place, PropPieces.blocks(thing.kind), ways):
			return false
		probe.transform = Transform3D(Basis(), world.land.on_the_ground(place) + Vector3.UP * (SETTLE_BAND.x + SETTLE_BAND.y) / 2.0)
		for hit: Dictionary in space.intersect_shape(probe, PROBE_HITS):
			var body := hit.collider as StaticBody3D
			if body == null:
				continue
			if body != world.solid or world.solid.shape_owner_get_owner(world.solid.shape_find_owner(int(hit.shape))) != thing.block:
				return false
		return true


## Which of the map's buildings a place is in (its place in the list), each building's walls pushed
## out by a margin; -1 out of doors.
func _building_at(place: Vector2, margin := 0.0) -> int:
	if world.village == null:
		return -1
	for i in world.village.buildings.size():
		if Geometry2D.is_point_in_polygon(place, VillagePlan.footprint(world.village.buildings[i], margin)):
			return i
	return -1
