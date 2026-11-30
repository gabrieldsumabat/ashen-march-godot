extends TestCase


func when_a_host_man_wears_the_kettle_helm_and_mail_then_he_shows_the_forged_pieces() -> void:
	var look := WornLook.of({"head": "kettle_helm", "body": "mail_hauberk"}, "host")
	expect_eq(look.pieces.head, "kettle_coif")
	expect_eq(look.pieces.body, "mail_tabard_duke")
	expect(look.blocks.is_empty())


func when_a_side_has_clothes_for_a_slot_then_its_men_wear_them_where_nothing_else_is_forged() -> void:
	expect_eq(WornLook.of({}, "host").pieces.get("legs", ""), "hose_boots")
	expect_eq(WornLook.of({"legs": "mail_chausses"}, "host").pieces.get("legs", ""), "hose_boots")
	expect_false(WornLook.of({}, "bandits").pieces.has("legs"))


func when_an_item_has_no_forged_piece_then_it_is_still_drawn_in_blocks() -> void:
	var look := WornLook.of({"head": "nasal_helm", "body": "mail_hauberk", "legs": "mail_chausses"}, "host")
	expect(look.blocks.has("head"))
	expect(look.blocks.has("legs"))
	expect_false(look.blocks.has("body"))


func when_another_side_wears_the_same_item_then_it_does_not_get_the_dukes_livery() -> void:
	var look := WornLook.of({"body": "mail_hauberk"}, "order")
	expect_false(look.pieces.has("body"))
	expect(look.blocks.has("body"))


func when_pieces_are_worn_then_the_skin_under_them_is_hidden_once() -> void:
	var look := WornLook.of({"head": "kettle_helm", "body": "mail_hauberk"}, "host")
	for region: String in ["neck", "torso", "hands", "hips", "thighs", "feet"]:
		expect(look.hidden.has(region), region)
	expect_eq(look.hidden.count("hips"), 1)
	expect_false(look.hidden.has("head"))


func when_a_piece_covers_the_hair_then_the_hair_is_not_shown() -> void:
	expect_false(WornLook.of({"head": "kettle_helm"}, "host").hair)
	expect(WornLook.of({"body": "mail_hauberk"}, "host").hair)


func when_a_piece_is_listed_then_it_names_a_slot_real_regions_and_a_file() -> void:
	for piece: String in WornDb.PIECES:
		var p: Dictionary = WornDb.PIECES[piece]
		expect(p.slot in WornLook.SLOTS, piece)
		for region: String in p.hides:
			expect(BodyRegions.ORDER.has(region), "%s hides %s" % [piece, region])
		expect(FileAccess.file_exists("res://assets/people/%s.glb" % piece), piece)
	for item: String in WornDb.WORN:
		expect(ItemDb.has(item), item)
		for side: String in WornDb.WORN[item]:
			expect(WornDb.PIECES.has(WornDb.WORN[item][side]), item)
