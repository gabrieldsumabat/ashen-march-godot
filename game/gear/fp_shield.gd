class_name FPShield
extends Node3D
## Your shield in first person: low at the bottom left of the view, tipped back so your fist on its
## grip shows (the grip is at its middle), brought up across the view when you
## guard (its rim just under your eyes, so you see over it), punched out in a parry, knocked back
## by a blow. The left hand holds its grip (FPArms.left_grip). A child of the camera.

const LOW_POS := Vector3(-0.52, -0.34, -0.62)
const LOW_ROT := Vector3(-0.85, 0.6, 0.3)
const RAISED_X := -0.3
const RAISED_Z := -0.66
const RAISED_ROT := Vector3(0.1, 0.38, 0.06)   # turned a little toward the middle of the view
const EYE_GAP := 0.13                          # its rim this far under the eyes: you see a man to the waist over it

var model: ShieldModel
var grip: Node3D
var _punch := 0.0
var _knock := 0.0


func _init(item: Item) -> void:
	model = ShieldModel.for_item(item)
	model.rotation.y = PI   # its face looks away from you: you see its back and its grip
	add_child(model)
	grip = Node3D.new()
	# the handle runs across the back, held so the forearm comes in from the left edge of the view as
	# the right one does from the right: an arm from your shoulder, not one hanging in the air
	grip.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(0, 0, -ShieldModel.THICK * 0.5 - 0.03))
	model.add_child(grip)


## guard: 0 lowered .. 1 raised (eased).
func pose(guard: float, dt: float) -> void:
	_punch = move_toward(_punch, 0.0, dt * 5.0)
	_knock = move_toward(_knock, 0.0, dt * 6.0)
	var raised := Vector3(RAISED_X, -EYE_GAP - float(ShieldModel.ABOVE.get(model.shape, 0.37)), RAISED_Z)
	position = LOW_POS.lerp(raised, guard) + Vector3(0, 0, -0.14 * _punch + 0.07 * _knock)
	rotation = LOW_ROT.lerp(RAISED_ROT, guard) + Vector3(0.12 * _knock, 0, 0)


## A parry: the shield goes out to meet the blow.
func punch() -> void:
	_punch = 1.0


## A blow taken on it: knocked back toward you.
func knock(strength := 1.0) -> void:
	_knock = minf(1.5, strength)


## Where blows meet it, in the world.
func contact() -> Vector3:
	return model.to_global(model.face)
