extends TestCase

const MEN := 600


func when_the_same_man_is_looked_at_twice_then_he_looks_the_same() -> void:
	expect_eq(ManLook.of(41), ManLook.of(41))


func when_many_men_are_looked_at_then_every_face_haircut_beard_and_colour_is_seen() -> void:
	var seen := {"face": {}, "cut": {}, "beard": {}, "brows": {}, "hair": {}, "skin": {}, "eyes": {}}
	for who in MEN:
		var look := ManLook.of(who)
		for part: String in seen:
			seen[part][look[part]] = true
	expect_eq(seen.face.size(), ManLook.FACES.size() + 1, "every face and the plain one")
	expect_eq(seen.cut.size(), ManLook.CUTS.size() + 2, "every haircut, the balding one and the bald head")
	expect_eq(seen.beard.size(), ManLook.BEARDS.size() + 1, "every beard and the shaven chin")
	expect_eq(seen.brows.size(), ManLook.BROWS.size())
	expect_eq(seen.hair.size(), ManLook.HAIR.size())
	expect_eq(seen.skin.size(), 4)
	expect_eq(seen.eyes.size(), ManLook.EYES.size())


func when_many_men_are_looked_at_then_few_of_them_look_alike() -> void:
	var looks := {}
	for who in MEN:
		var look := ManLook.of(who)
		looks[[look.face, look.skin, look.cut, look.beard, look.hair]] = true
	expect(looks.size() > MEN * 0.8, "%d looks among %d men" % [looks.size(), MEN])


func when_a_man_is_old_then_he_is_mostly_grey_and_never_has_the_young_face() -> void:
	var old := 0
	var grey := 0
	for who in MEN:
		var look := ManLook.of(who)
		if look.age != "old":
			continue
		old += 1
		grey += 1 if look.hair in [ManLook.HAIR.grey, ManLook.HAIR.white] else 0
		expect(look.face != "young" and look.second != "young", "man %d" % who)
		expect_eq(look.skin, "old")
	expect(old > MEN * 0.12 and old < MEN * 0.28, "about one in five is old, got %d of %d" % [old, MEN])
	expect(grey > old * 0.7, "%d of %d old men are grey" % [grey, old])


func when_a_man_is_young_then_he_is_never_grey_nor_worn() -> void:
	for who in MEN:
		var look := ManLook.of(who)
		if look.age == "young":
			expect(not look.hair in [ManLook.HAIR.grey, ManLook.HAIR.white], "man %d" % who)
			expect(look.face != "worn" and look.second != "worn", "man %d" % who)


func when_his_jaw_is_bare_then_his_whole_face_takes_its_shape() -> void:
	var own := ManLook.made({"face": "hawk", "second": "broad", "second_share": 0.25})
	expect_eq(ManLook.shapes(own, true), {"face_hawk": 1.0, "jaw_hawk": 1.0, "face_broad": 0.25, "jaw_broad": 0.25})


func when_a_hood_closes_round_his_jaw_then_only_what_it_shows_takes_its_shape() -> void:
	var own := ManLook.made({"face": "hawk", "second": "broad", "second_share": 0.25})
	expect_eq(ManLook.shapes(own, false), {"face_hawk": 1.0, "face_broad": 0.25})


func when_a_man_has_the_plain_face_then_nothing_is_shaped() -> void:
	expect_eq(ManLook.shapes(ManLook.PLAIN, true), {})


func when_the_looks_are_read_then_every_piece_and_picture_they_name_was_forged() -> void:
	for piece: String in ManLook.CUTS + ManLook.THINNING + ManLook.BEARDS + ManLook.BROWS:
		expect(piece == "" or FileAccess.file_exists("res://assets/people/%s.glb" % piece), piece)
	for eyes: String in ManLook.EYES:
		expect(eyes == "" or FileAccess.file_exists("res://assets/people/eyes/eye_%s.png" % eyes), eyes)
	for age: String in ManLook.AGES:
		for skin: String in ManLook.AGES[age].skins:
			expect(skin == "" or FileAccess.file_exists("res://assets/people/skins/skin_%s.png" % skin), skin)


func when_the_body_is_read_then_it_has_both_shapes_of_every_face() -> void:
	var built := CharacterModel.build()
	var body := WornMesh.on(built.skeleton, "body")
	for face: String in ManLook.FACES:
		expect(body.find_blend_shape_by_name("face_" + face) >= 0, "face_" + face)
		expect(body.find_blend_shape_by_name("jaw_" + face) >= 0, "jaw_" + face)
	(built.root as Node).free()


func when_a_man_is_dressed_in_a_hood_then_his_jaw_keeps_its_plain_shape() -> void:
	var built := CharacterModel.build()
	var dresser := Dresser.new(built.skeleton)
	dresser.be(ManLook.made({"face": "broad"}))
	dresser.wear(WornLook.seen_in({}))
	var jaw := dresser.body.find_blend_shape_by_name("jaw_broad")
	var face := dresser.body.find_blend_shape_by_name("face_broad")
	expect_near(dresser.body.get_blend_shape_value(jaw), 1.0, 0.001)
	dresser.wear(WornLook.seen_in({"head": "kettle_coif"}))
	expect_near(dresser.body.get_blend_shape_value(jaw), 0.0, 0.001)
	expect_near(dresser.body.get_blend_shape_value(face), 1.0, 0.001)
	(built.root as Node).free()


func when_a_man_is_dressed_then_he_has_his_brows_whatever_is_on_his_head() -> void:
	var built := CharacterModel.build()
	var dresser := Dresser.new(built.skeleton)
	dresser.be(ManLook.made({"brows": "brows_c"}))
	dresser.wear(WornLook.seen_in({"head": "kettle_coif"}))
	expect(dresser.worn.has("brows_c"))
	expect_false(dresser.worn.has("hair_short"), "his hair is under the hood")
	(built.root as Node).free()
