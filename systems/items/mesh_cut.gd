class_name MeshCut
extends RefCounted
## Cuts a skinned mesh down to the part of it that some bones carry: the forearm and hand of a
## body, or of a sleeve, for arms seen from the eye of whoever wears them.


## The triangles to keep, as an index array: those with at least two corners carried mostly by a
## wanted bone. bones and weights hold the same number of entries for every vertex (four or
## eight); wanted is a set of bone numbers as the mesh numbers them.
static func kept(indices: PackedInt32Array, bones: PackedInt32Array, weights: PackedFloat32Array, vertices: int, wanted: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	if vertices <= 0 or bones.is_empty():
		return out
	var each := bones.size() / vertices
	var carried := PackedByteArray()
	carried.resize(vertices)
	for v in vertices:
		var most := 0
		for k in range(1, each):
			if weights[v * each + k] > weights[v * each + most]:
				most = k
		carried[v] = 1 if wanted.has(bones[v * each + most]) else 0
	for t in range(0, indices.size() - 2, 3):
		if carried[indices[t]] + carried[indices[t + 1]] + carried[indices[t + 2]] >= 2:
			out.append(indices[t])
			out.append(indices[t + 1])
			out.append(indices[t + 2])
	return out
