extends TestCase


func when_a_host_man_wears_the_kettle_helm_and_mail_then_he_shows_the_dukes_pieces() -> void:
	var look := WornLook.of({"head": "kettle_helm", "body": "mail_hauberk"}, "host")
	expect_eq(look.pieces.head, "kettle_coif")
	expect_eq(look.pieces.body, "mail_tabard_duke")
	expect(look.blocks.is_empty())


func when_nothing_is_worn_in_a_slot_then_he_wears_his_sides_clothes_there() -> void:
	expect_eq(WornLook.of({}, "host").pieces.legs, "hose_boots")
	expect_eq(WornLook.of({}, "host").pieces.body, "tunic_host")
	expect_eq(WornLook.of({}, "bandits").pieces.body, "tunic_plain")
	expect_eq(WornLook.of({}, "order").pieces.legs, "trousers_shoes", "a side with no legs of its own wears the plain ones")
	expect_false(WornLook.of({}, "host").pieces.has("head"))


func when_armour_is_worn_in_a_slot_then_it_shows_and_not_the_clothes() -> void:
	expect_eq(WornLook.of({"legs": "mail_chausses"}, "host").pieces.legs, "mail_chausses")
	expect_eq(WornLook.of({"body": "gambeson"}, "bandits").pieces.body, "gambeson")


func when_another_side_wears_mail_then_it_is_in_its_own_colours_or_none() -> void:
	expect_eq(WornLook.of({"body": "mail_hauberk"}, "order").pieces.body, "mail_surcoat_order")
	expect_eq(WornLook.of({"body": "mail_hauberk"}, "bandits").pieces.body, "mail_plain")


func when_an_item_has_no_forged_piece_then_it_is_left_to_the_blocks() -> void:
	var look := WornLook.of({"head": "no_such_helm"}, "host")
	expect(look.blocks.has("head"))
	expect_false(look.pieces.has("head"))


func when_pieces_are_worn_then_the_skin_under_them_is_hidden_once() -> void:
	var look := WornLook.of({"head": "kettle_helm", "body": "mail_hauberk"}, "host")
	for region: String in ["torso", "hands", "hips", "thighs", "feet"]:
		expect(look.hidden.has(region), region)
	expect_eq(look.hidden.count("hips"), 1)
	expect_false(look.hidden.has("head"))
	expect_false(look.hidden.has("neck"), "his neck shows between a hood and a coat's collar")


func when_a_piece_covers_the_hair_then_the_hair_is_not_shown() -> void:
	expect_false(WornLook.of({"head": "kettle_helm"}, "host").hair)
	expect(WornLook.of({"body": "mail_hauberk"}, "host").hair)


func when_a_coat_carries_its_sides_colours_then_it_is_livery() -> void:
	expect(WornDb.is_livery("mail_tabard_duke"))
	expect(WornDb.is_livery("tunic_order"))
	expect_false(WornDb.is_livery("gambeson"))


func when_any_armour_item_is_worn_then_it_has_a_forged_piece() -> void:
	for item: String in ItemDb.ITEMS:
		if ItemDb.category(item) in WornLook.SLOTS:
			expect(WornDb.piece_for(item, "bandits") != "", item)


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
			expect_eq(str(WornDb.PIECES[WornDb.WORN[item][side]].slot), ItemDb.category(item), item)
	for side: String in WornDb.CLOTHES:
		for slot: String in WornDb.CLOTHES[side]:
			expect_eq(str(WornDb.PIECES[WornDb.CLOTHES[side][slot]].slot), slot, side)
