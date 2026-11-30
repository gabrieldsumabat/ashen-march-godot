extends TestCase


func when_regions_are_named_then_the_mask_has_a_bit_for_each() -> void:
	expect_eq(BodyRegions.mask([]), 0)
	expect_eq(BodyRegions.mask(["head"]), 1)
	expect_eq(BodyRegions.mask(["head", "torso"]), 5)
	expect_eq(BodyRegions.mask(["feet", "feet"]), 1 << 9)


func when_a_region_is_unknown_then_it_hides_nothing() -> void:
	expect_eq(BodyRegions.mask(["tail"]), 0)


func when_a_bone_is_asked_for_then_its_region_is_the_same_on_both_sides() -> void:
	expect_eq(BodyRegions.of_bone("thigh_l"), "thighs")
	expect_eq(BodyRegions.of_bone("thigh_r"), "thighs")
	expect_eq(BodyRegions.of_bone("index_02_r"), "hands")
	expect_eq(BodyRegions.of_bone("thumb_04_leaf_l"), "hands")
	expect_eq(BodyRegions.of_bone("ball_leaf_l"), "feet")
	expect_eq(BodyRegions.of_bone("Head"), "head")
	expect_eq(BodyRegions.of_bone("root"), "")


func when_the_skeleton_is_walked_then_every_bone_but_the_root_has_a_region() -> void:
	var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://forge/data/rig.json"))
	for b: Dictionary in rig.bones:
		if b.name != "root":
			expect(BodyRegions.of_bone(b.name) != "", b.name)
