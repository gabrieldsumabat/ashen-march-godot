extends TestCase

# two triangles sharing an edge: vertex 0 on bone 5, vertices 1 and 2 on bone 7, vertex 3 on bone 9
const INDICES := [0, 1, 2, 1, 2, 3]
const BONES := [5, 0, 0, 0, 7, 0, 0, 0, 7, 0, 0, 0, 9, 0, 0, 0]
const WEIGHTS := [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0]


func _kept(wanted: Dictionary) -> PackedInt32Array:
	return MeshCut.kept(PackedInt32Array(INDICES), PackedInt32Array(BONES), PackedFloat32Array(WEIGHTS), 4, wanted)


func when_two_corners_of_a_triangle_are_on_a_wanted_bone_then_it_is_kept() -> void:
	expect_eq(_kept({7: true}), PackedInt32Array(INDICES), "both triangles have two corners on bone 7")


func when_only_one_corner_is_on_a_wanted_bone_then_the_triangle_is_cut_away() -> void:
	expect_eq(_kept({5: true}), PackedInt32Array(), "bone 5 carries one corner of one triangle")
	expect_eq(_kept({9: true, 5: true}), PackedInt32Array(), "one corner of each")


func when_a_corner_is_shared_between_bones_then_the_bone_that_carries_most_of_it_counts() -> void:
	var bones := PackedInt32Array([5, 7, 0, 0, 7, 0, 0, 0, 9, 0, 0, 0])
	var weights := PackedFloat32Array([0.3, 0.7, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0])
	expect_eq(MeshCut.kept(PackedInt32Array([0, 1, 2]), bones, weights, 3, {7: true}), PackedInt32Array([0, 1, 2]))
	expect_eq(MeshCut.kept(PackedInt32Array([0, 1, 2]), bones, weights, 3, {5: true}), PackedInt32Array())


func when_a_mesh_has_no_bones_then_nothing_is_kept() -> void:
	expect_eq(MeshCut.kept(PackedInt32Array([0, 1, 2]), PackedInt32Array(), PackedFloat32Array(), 3, {1: true}), PackedInt32Array())
