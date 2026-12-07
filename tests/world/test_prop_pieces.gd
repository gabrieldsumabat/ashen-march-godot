extends TestCase


func when_a_prop_kind_is_forged_then_every_piece_it_may_be_is_on_disk() -> void:
	for kind: String in PropPieces.FORGED:
		for piece: String in PropPieces.FORGED[kind]:
			expect(FileAccess.file_exists("res://assets/world/%s.gltf" % piece), "%s: no forged %s" % [kind, piece])


func when_a_prop_kind_is_a_model_then_the_model_is_on_disk() -> void:
	for kind: String in PropPieces.MODELS:
		var model := str(PropPieces.MODELS[kind][0])
		expect(FileAccess.file_exists("res://assets/polyhaven/models/%s/%s.gltf" % [model, model]), "%s: no model %s" % [kind, model])


func when_dunmere_is_stood_up_then_every_container_and_prop_has_a_piece_or_a_model() -> void:
	var map := MapDb.get_map("dunmere")
	var layout := MapDb.layout("dunmere")
	var kinds := {}
	for c in map.containers:
		kinds[str(c.kind)] = true
	for p in layout.data.get("props", []):
		kinds[str(p.type)] = true
	for f in layout.data.get("fires", []):
		kinds[str(f.kind)] = true
	for kind: String in kinds:
		if kind == "body":
			continue
		expect(PropPieces.piece(kind, 0) != "" or PropPieces.is_model(kind), "nothing to stand up for a %s" % kind)


func when_a_kind_may_be_several_pieces_then_the_roll_picks_among_them() -> void:
	expect_eq(PropPieces.piece("grave", 0), "grave")
	expect_eq(PropPieces.piece("grave", 1), "headstone")
	expect_eq(PropPieces.piece("grave", 2), "grave")
	expect_eq(PropPieces.piece("nothing_of_the_kind", 3), "")


func when_a_kind_burns_then_it_says_where_its_flame_is() -> void:
	expect(PropPieces.has_flame("brazier"))
	expect(PropPieces.has_flame("fire"))
	expect_false(PropPieces.has_flame("chest"))


func when_the_edge_forest_is_grown_then_no_tree_stands_inside_the_map() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bounds := Rect2(-90.0, -90.0, 180.0, 150.0)
	var trees := EdgeForest.grow(bounds, 26.0, Vector3(0.45, 0.4, 0.15), rng)
	expect(trees.size() > 500, "a forest, not a hedge: %d" % trees.size())
	for tree in trees:
		var at: Vector2 = tree.at
		expect_false(bounds.has_point(at), "a tree at %s" % str(at))
		expect(bounds.grow(26.0).has_point(at), "a tree beyond the band at %s" % str(at))
		expect(FileAccess.file_exists("res://assets/world/%s.gltf" % tree.piece), "no forged %s" % tree.piece)


func when_the_edge_forest_is_grown_twice_from_the_same_dice_then_it_is_the_same_forest() -> void:
	var first := RandomNumberGenerator.new()
	first.seed = 11
	var second := RandomNumberGenerator.new()
	second.seed = 11
	var a := EdgeForest.grow(Rect2(-60.0, -60.0, 120.0, 120.0), 20.0, Vector3(1, 1, 1), first)
	var b := EdgeForest.grow(Rect2(-60.0, -60.0, 120.0, 120.0), 20.0, Vector3(1, 1, 1), second)
	expect_eq(a.size(), b.size())
	expect_eq(str(a[7]), str(b[7]))


func when_only_firs_are_asked_for_then_only_firs_grow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for tree in EdgeForest.grow(Rect2(-40.0, -40.0, 80.0, 80.0), 10.0, Vector3(1, 0, 0), rng):
		expect(EdgeForest.FIRS.has(tree.piece), str(tree.piece))
