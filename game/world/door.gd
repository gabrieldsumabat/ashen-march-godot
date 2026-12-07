class_name Door
extends Node3D
## A door or a gate leaf hung in a forged building: it opens and shuts when used (DoorSwing), and
## stops whoever walks into it. ForgedPiece puts this on each hung part.

var swing: DoorSwing
var shut_turn := 0.0   # the turn it was hung at, shut
var block: AnimatableBody3D

const TRY_TURN := 0.5   # radians a leaf is tried each way to see which takes it from whoever opens it


## Makes a hung part of a forged piece a door: reads its swing from its name and gives it a
## block the size of its leaf.
func hang() -> void:
	swing = DoorSwing.new(DoorSwing.opens_by_name(name))
	shut_turn = rotation.y
	var reach := AABB()
	var first := true
	for leaf: Node in find_children("*", "MeshInstance3D", true, false):
		var box := (leaf as MeshInstance3D).transform * (leaf as MeshInstance3D).get_aabb()
		reach = box if first else reach.merge(box)
		first = false
	block = AnimatableBody3D.new()
	block.sync_to_physics = false   # it is carried by the door it hangs on, not moved by its own motion
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = reach.size.max(Vector3(0.06, 0.06, 0.06))
	shape.shape = solid
	shape.position = reach.get_center()
	block.add_child(shape)
	add_child(block)
	set_process(false)


## from: where whoever uses it stands; a shut door opens away from him. Vector3.INF: nobody in
## particular, and it opens the way it was hung.
func use(from := Vector3.INF) -> void:
	swing.use(_away_from(from) if from != Vector3.INF else 0.0)
	set_process(true)


## The way the leaf turns to swing away from a place: tried a little each way, the turn that takes
## the leaf further from it.
func _away_from(place: Vector3) -> float:
	var stands := rotation.y
	rotation.y = shut_turn + TRY_TURN
	var left := middle().distance_squared_to(place)
	rotation.y = shut_turn - TRY_TURN
	var right := middle().distance_squared_to(place)
	rotation.y = stands
	return 1.0 if left > right else -1.0


## Found open or shut, without the swinging.
func stand(open: bool) -> void:
	swing.stand(open)
	rotation.y = shut_turn + swing.turn


func _process(delta: float) -> void:
	rotation.y = shut_turn + swing.step(delta)
	if not swing.moving():
		set_process(false)


## The middle of the leaf, where a hand would go to it.
func middle() -> Vector3:
	return block.get_child(0).global_position if block else global_position


## The two ends of the leaf on the ground, where it now stands.
func leaf_ends() -> Array[Vector2]:
	var shape := block.get_child(0) as CollisionShape3D
	var size := (shape.shape as BoxShape3D).size
	var stands := shape.global_transform
	var along := stands.basis.x * size.x / 2.0 if size.x >= size.z else stands.basis.z * size.z / 2.0
	return [Vector2(stands.origin.x - along.x, stands.origin.z - along.z), Vector2(stands.origin.x + along.x, stands.origin.z + along.z)]


## The door a thing that was hit belongs to (its block was hit), or null.
static func of(hit: Object) -> Door:
	return (hit as Node).get_parent() as Door if hit is AnimatableBody3D else null
