class_name ForgedGear
extends RefCounted
## Gear made in the forge (forge/arms.py, assets/gear/): a weapon or a shield is a node of its own,
## and the forged scene's meshes are taken into it.


## Takes the meshes of a forged scene into a node, each where it stood in the piece, and returns them.
static func adopt_meshes(into: Node3D, path: String) -> Array[MeshInstance3D]:
	var forged: Node3D = ForgedPiece.scene(path).instantiate()
	var out: Array[MeshInstance3D] = []
	for part: Node in forged.find_children("*", "MeshInstance3D", true, false):
		var piece := part as MeshInstance3D
		var at := piece.transform
		piece.get_parent().remove_child(piece)
		piece.owner = null
		into.add_child(piece)
		piece.transform = at
		out.append(piece)
	forged.free()
	return out
