extends TestCase


func _kit() -> Loadout:
	var l := Loadout.new()
	l.equip(Item.make("hatchet"), "weapon")
	l.equip(Item.make("rope_belt"), "belt")
	l.equip(Item.make("sack"), "pack")
	return l


func when_an_item_goes_in_the_wrong_slot_then_it_is_refused_and_returned() -> void:
	var l := Loadout.new()
	var bread := Item.make("bread")
	expect_eq(l.equip(bread, "head"), bread)
	expect_eq(l.item_in("head"), null)


func when_equipping_over_an_item_then_the_old_one_is_handed_back() -> void:
	var l := _kit()
	var old := l.equip(Item.make("arming_sword"), "weapon")
	expect_eq(old.id, "hatchet")
	expect_eq(l.weapon_rig(), "sword")


func when_loot_is_carried_then_it_goes_in_the_belt_before_the_pack() -> void:
	var l := _kit()
	l.add_carried(Item.make("bandage"))
	expect_eq(l.item_in("belt").contents.count("bandage"), 1)


func when_a_key_is_on_a_key_ring_then_it_still_counts_as_carried() -> void:
	var l := _kit()
	var ring := Item.make("keyring")
	ring.contents.add(Item.make("reeve_key"))
	l.add_carried(ring)
	expect_has(l.keys_carried(), "reeve_key")


func when_wearing_mail_then_the_loadout_is_heavy() -> void:
	var l := _kit()
	l.equip(Item.make("mail_hauberk"), "body")
	expect(l.wears_heavy())


func when_the_wearer_dies_then_only_the_pouch_is_kept() -> void:
	var l := _kit()
	l.pouch.add(Item.make("silver_ring"))
	var lost := l.lose_all_but_pouch()
	expect_eq(lost.size(), 3)
	expect_eq(l.all_items().size(), 1)
	expect_eq(l.pouch.count("silver_ring"), 1)


func when_saved_and_loaded_then_the_kit_comes_back() -> void:
	var l := _kit()
	l.item_in("pack").contents.add(Item.found("bread", 2))
	var copy := Loadout.new()
	copy.load_from(l.to_dict())
	expect_eq(copy.item_in("weapon").id, "hatchet")
	expect_eq(copy.item_in("pack").contents.count("bread", true), 2)


func when_coin_is_carried_then_the_carrier_view_counts_it_with_the_purse() -> void:
	var l := _kit()
	l.add_carried(Item.make("coin", 20))
	expect_eq(l.carrier_view(15).coin, 35)


func when_you_carry_something_you_already_have_a_stack_of_then_it_goes_onto_that_stack() -> void:
	var l := Loadout.new()
	l.equip(Item.make("leather_belt"), "belt")
	l.equip(Item.make("rucksack"), "pack")
	l.item_in("pack").contents.add(Item.make("bandage"))
	expect(l.add_carried(Item.make("bandage")))
	expect_eq(l.item_in("belt").contents.items().size(), 0, "not a new stack in the belt")
	expect_eq(l.item_in("pack").contents.items()[0].count, 2, "onto the stack in the pack")


func when_a_key_on_a_key_ring_is_used_then_it_is_gone_and_the_ring_stays() -> void:
	var l := _kit()
	var ring := Item.make("keyring")
	ring.contents.add(Item.make("reeve_key"))
	ring.contents.add(Item.make("sacristy_key"))
	l.add_carried(ring)
	expect(l.use_key("reeve_key"))
	expect_lacks(l.keys_carried(), "reeve_key")
	expect_has(l.keys_carried(), "sacristy_key")
	expect_eq(l.count_carried("keyring"), 1)


func when_no_such_key_is_carried_then_none_is_used() -> void:
	expect_false(_kit().use_key("postern_key"))


func when_a_key_ring_is_carried_then_it_opens_as_storage_and_keys_go_on_it_first() -> void:
	var l := _kit()
	var ring := Item.make("keyring")
	l.pouch.add(ring)
	expect_eq(l.cases(), [ring] as Array[Item])
	expect(l.add_carried(Item.make("postern_key")))
	expect_eq(ring.contents.count("postern_key"), 1)
	expect(l.add_carried(Item.make("bread")))
	expect_eq(ring.contents.count("bread"), 0, "only keys go on the ring")


func when_no_case_is_carried_then_none_opens() -> void:
	expect(_kit().cases().is_empty())


func when_a_shield_is_on_with_a_one_handed_weapon_then_it_is_in_use() -> void:
	var l := Loadout.new()
	l.equip(Item.make("arming_sword"), "weapon")
	var s := Item.make("round_shield")
	expect_eq(l.equip(s, "shield"), null)
	expect_eq(l.shield_in_use(), s)


func when_a_shield_is_put_in_another_slot_then_it_is_refused() -> void:
	var l := Loadout.new()
	var s := Item.make("buckler")
	expect_eq(l.equip(s, "weapon"), s)
	expect_eq(Loadout.slot_for(s), "shield")


func when_an_old_save_has_no_shield_then_it_loads_with_the_slot_empty() -> void:
	var l := Loadout.new()
	l.equip(Item.make("hatchet"), "weapon")
	var d := l.to_dict()
	(d.slots as Dictionary).erase("shield")
	var back := Loadout.new()
	back.load_from(d)
	expect_eq(back.item_in("shield"), null)
	expect_eq(back.item_in("weapon").id, "hatchet")


func when_something_is_picked_up_then_it_goes_on_if_its_slot_is_free_or_else_into_the_pack() -> void:
	var l := Loadout.new()
	l.equip(Item.make("rope_belt"), "belt")
	l.equip(Item.make("sack"), "pack")
	expect(l.pick_up(Item.make("coif")))
	expect_eq(l.item_in("head").id, "coif", "worn: the head was bare")
	expect(l.pick_up(Item.make("kettle_helm")))
	expect_eq(l.item_in("head").id, "coif", "the head is taken, so the helm is carried")
	expect(l.all_items().any(func(it: Item) -> bool: return it.id == "kettle_helm"))


func when_you_hold_a_two_handed_weapon_then_no_shield_goes_on() -> void:
	var l := Loadout.new()
	l.equip(Item.make("greatsword"), "weapon")
	var shield := Item.make("round_shield")
	expect_false(l.can_equip(shield, "shield"))
	expect(l.why_not_equip(shield, "shield").contains("both hands"))
	expect(l.equip(shield, "shield") == shield, "refused and handed back")
	expect(l.item_in("shield") == null)


func when_a_shield_is_on_then_a_two_handed_weapon_waits_until_it_comes_off() -> void:
	var l := Loadout.new()
	l.equip(Item.make("round_shield"), "shield")
	var great := Item.make("greatsword")
	expect_false(l.can_equip(great, "weapon"))
	expect(l.can_equip(Item.make("arming_sword"), "weapon"), "a one-handed weapon is fine")
	l.unequip("shield")
	expect(l.can_equip(great, "weapon"))


func when_an_old_kit_has_a_two_hander_and_a_shield_then_the_shield_goes_to_the_stash() -> void:
	var c := Campaign.new_game(2)
	var d := c.to_dict()
	var kit: Dictionary = d.loadout
	var l := Loadout.new()
	l.load_from(kit)
	l.slots.weapon = Item.make("greatsword")
	l.slots.shield = Item.make("round_shield")
	d.loadout = l.to_dict()
	var back := Campaign.from_dict(d)
	expect(back.loadout.item_in("shield") == null, "the shield came off")
	expect(back.stash.count("round_shield") + back.overflow.filter(func(it: Item) -> bool: return it.id == "round_shield").size() == 1, "and is kept")


func when_a_saved_loadout_has_junk_slots_then_the_pouch_still_loads() -> void:
	var l := Loadout.new()
	l.load_from({"slots": 5, "pouch": Loadout.new().pouch.to_dict()})
	expect(l.item_in("weapon") == null, "junk slots are empty slots")
