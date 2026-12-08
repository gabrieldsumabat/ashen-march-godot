extends TestCase


func when_a_host_man_wears_the_kettle_helm_and_mail_then_he_shows_the_dukes_pieces() -> void:
	var look := WornLook.of({"head": "kettle_helm", "body": "mail_hauberk"}, FactionDb.HOST)
	expect_eq(look.pieces.head, "kettle_coif")
	expect_eq(look.pieces.body, "mail_tabard_duke")


func when_nothing_is_worn_in_a_slot_then_he_wears_his_sides_clothes_there() -> void:
	expect_eq(WornLook.of({}, FactionDb.HOST).pieces.legs, "hose_boots")
	expect_eq(WornLook.of({}, FactionDb.HOST).pieces.body, "tunic_host")
	expect_eq(WornLook.of({}, FactionDb.BANDITS).pieces.body, "tunic_plain")
	expect_eq(WornLook.of({}, FactionDb.THE_ORDER).pieces.legs, "trousers_shoes", "a side with no legs of its own wears the plain ones")
	expect_false(WornLook.of({}, FactionDb.HOST).pieces.has("head"))


func when_armour_is_worn_in_a_slot_then_it_shows_and_not_the_clothes() -> void:
	expect_eq(WornLook.of({"legs": "mail_chausses"}, FactionDb.HOST).pieces.legs, "mail_chausses")
	expect_eq(WornLook.of({"body": "gambeson"}, FactionDb.BANDITS).pieces.body, "gambeson")


func when_another_side_wears_mail_then_it_is_in_its_own_colours_or_none() -> void:
	expect_eq(WornLook.of({"body": "mail_hauberk"}, FactionDb.THE_ORDER).pieces.body, "mail_surcoat_order")
	expect_eq(WornLook.of({"body": "mail_hauberk"}, FactionDb.BANDITS).pieces.body, "mail_plain")


func when_a_gang_has_a_mark_then_its_men_wear_it_on_a_bare_head_only() -> void:
	expect_eq(WornLook.of({}, FactionDb.BANDITS, "hood").pieces.head, "mark_hood")
	expect_false(WornLook.of({}, FactionDb.BANDITS, "hood").hair, "a hood covers the hair")
	expect(WornLook.of({}, FactionDb.BANDITS, "band").hair, "a headband does not")
	expect_eq(WornLook.of({"head": "coif"}, FactionDb.BANDITS, "hood").pieces.head, "coif_padded")
	expect_false(WornLook.of({}, FactionDb.BANDITS).pieces.has("head"))


func when_a_mamluk_goes_bare_headed_then_he_wears_a_turban() -> void:
	expect_eq(WornLook.of({}, FactionDb.MAMLUKS).pieces.head, "turban")
	expect_eq(WornLook.of({"head": "turban_helm"}, FactionDb.MAMLUKS).pieces.head, "turban_helm")


func when_the_order_wears_any_coat_then_it_is_under_their_surcoat() -> void:
	for item: String in ["gambeson", "brigandine", "mail_hauberk"]:
		expect(WornDb.is_livery(str(WornLook.of({"body": item}, FactionDb.THE_ORDER).pieces.body)), item)


func when_a_man_is_sashed_then_he_wears_it_unless_his_coat_is_livery() -> void:
	expect_eq(WornLook.of({"body": "gambeson"}, FactionDb.BANDITS, "", true).pieces.sash, "sash")
	expect_false(WornLook.of({"body": "mail_hauberk"}, FactionDb.HOST, "", true).pieces.has("sash"))
	expect_false(WornLook.of({"body": "gambeson"}, FactionDb.BANDITS).pieces.has("sash"))


func when_a_helm_is_taken_off_a_man_then_his_look_has_his_hair_again() -> void:
	var worn := {"head": "kettle_helm", "body": "mail_hauberk"}
	expect_false(WornLook.of(worn, FactionDb.HOST).hair)
	worn.erase("head")
	var bare := WornLook.of(worn, FactionDb.HOST)
	expect(bare.hair)
	expect_false(bare.pieces.has("head"))
	worn.erase("body")
	expect_eq(WornLook.of(worn, FactionDb.HOST).pieces.body, "tunic_host", "under his mail he has his side's tunic")


func when_pieces_are_worn_then_the_skin_under_them_is_hidden_once() -> void:
	var look := WornLook.of({"head": "kettle_helm", "body": "mail_hauberk"}, FactionDb.HOST)
	for region: String in ["torso", "hands", "hips", "thighs", "feet"]:
		expect(look.hidden.has(region), region)
	expect_eq(look.hidden.count("hips"), 1)
	expect_false(look.hidden.has("head"))
	expect_false(look.hidden.has("neck"), "his neck shows between a hood and a coat's collar")


func when_a_piece_covers_the_hair_then_the_hair_is_not_shown() -> void:
	expect_false(WornLook.of({"head": "kettle_helm"}, FactionDb.HOST).hair)
	expect(WornLook.of({"body": "mail_hauberk"}, FactionDb.HOST).hair)


func when_a_coat_carries_its_sides_colours_then_it_is_livery() -> void:
	expect(WornDb.is_livery("mail_tabard_duke"))
	expect(WornDb.is_livery("tunic_order"))
	expect_false(WornDb.is_livery("gambeson"))


func when_any_armour_item_is_worn_then_it_has_a_forged_piece() -> void:
	for item: String in ItemDb.ITEMS:
		if ItemDb.category(item) in WornLook.SLOTS:
			expect(WornDb.piece_for(item, FactionDb.BANDITS) != "", item)


func when_a_piece_is_listed_then_it_names_a_slot_real_regions_and_a_file() -> void:
	for piece: String in WornDb.PIECES:
		var p: Dictionary = WornDb.PIECES[piece]
		expect(p.slot in WornLook.SLOTS + WornDb.OVER_SLOTS, piece)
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


func when_a_hood_or_a_scarf_covers_the_jaw_then_a_beard_is_not_shown() -> void:
	expect(WornLook.of({}, FactionDb.BANDITS, "band").beard)
	expect_false(WornLook.of({}, FactionDb.BANDITS, "scarf").beard, "a scarf is tied over it")
	expect_false(WornLook.of({"head": "kettle_helm"}, FactionDb.HOST).beard, "a mail hood closes round the jaw")


func when_a_boss_has_a_head_piece_of_his_own_then_he_wears_it_on_a_bare_head_in_place_of_the_mark() -> void:
	var look := WornLook.of({}, FactionDb.BANDITS, "cap", false, {"head": "circlet_crude"})
	expect_eq(look.pieces.head, "circlet_crude")
	expect(look.hair, "a circlet sits on his hair")


func when_a_boss_with_a_head_piece_of_his_own_wears_a_helm_then_the_helm_shows() -> void:
	expect_eq(WornLook.of({"head": "nasal_helm"}, FactionDb.BANDITS, "hood", false, {"head": "hood_crow"}).pieces.head, "nasal_helm")


func when_a_boss_has_a_coat_of_his_own_then_it_shows_only_while_he_wears_the_armour_under_it() -> void:
	var own := {"body": "mail_tabard_sergeant"}
	expect_eq(WornLook.of({"body": "mail_hauberk"}, FactionDb.BANDITS, "", false, own).pieces.body, "mail_tabard_sergeant")
	expect_eq(WornLook.of({}, FactionDb.BANDITS, "", false, own).pieces.body, "tunic_plain", "stripped of his mail he is in his shirt")


func when_a_boss_has_an_apron_or_a_cloak_then_it_goes_over_whatever_he_wears() -> void:
	var look := WornLook.of({"body": "brigandine"}, FactionDb.BANDITS, "band", false, {"apron": "apron_butcher"})
	expect_eq(look.pieces.body, "brigandine")
	expect_eq(look.pieces.apron, "apron_butcher")
	expect_eq(look.pieces.head, "mark_band")
	expect_eq(WornLook.of({}, FactionDb.BANDITS, "", false, {"cloak": "cloak_reeds"}).pieces.cloak, "cloak_reeds")
