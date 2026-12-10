class_name Chunks
extends RefCounted
## Many things drawn together by the square of ground they stand on, each square one MultiMesh
## shown only as far off as it needs to be.

const HALF_DIAGONAL := 0.71   # how far a square's corner is from its middle, in squares: a square is seen until its far corner is


## The things grouped by the square they stand in, each square's in the order they came: Vector2i ->
## Array. origin: a thing's place.
static func by_square(things: Array, chunk: float, origin: Callable) -> Dictionary:
	var by := {}
	for thing: Variant in things:
		var at: Vector3 = origin.call(thing)
		var square := Vector2i(floori(at.x / chunk), floori(at.z / chunk))
		if not by.has(square):
			by[square] = []
		by[square].append(thing)
	return by


## The middle of a square, on the flat.
static func middle(square: Vector2i, chunk: float) -> Vector3:
	return Vector3((square.x + 0.5) * chunk, 0, (square.y + 0.5) * chunk)


## A square's MultiMesh in the world at its middle, casting shadows or not, seen out to range_end
## (0: always), drawn with a material of its own if one is given.
static func draw(parent: Node3D, many: MultiMesh, square: Vector2i, chunk: float, shadows: bool, range_end: float, material: Material = null) -> void:
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = many
	drawn.position = middle(square, chunk)
	if material:
		drawn.material_override = material
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if range_end > 0.0:
		drawn.visibility_range_end = range_end + chunk * HALF_DIAGONAL
	parent.add_child(drawn)
