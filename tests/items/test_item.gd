extends TestCase


func when_an_item_is_worn_then_it_is_worth_less() -> void:
	var fresh := Item.make("arming_sword")
	var worn := Item.make("arming_sword")
	worn.condition = 0.0
	expect_near(fresh.value(), 140.0, 0.01)
	expect_near(worn.value(), 140.0 * 0.3, 0.01)


func when_a_pot_is_half_used_then_it_is_worth_half() -> void:
	var pot := Item.make("poultice")
	pot.uses = 35
	expect_near(pot.value(), 45.0 / 2.0, 0.01)


func when_a_pack_holds_things_then_its_weight_includes_them() -> void:
	var sack := Item.make("sack")
	sack.contents.add(Item.make("timber", 2))
	expect_near(sack.weight(), 0.4 + 3.0, 0.001)


func when_a_stack_is_split_then_both_parts_add_up() -> void:
	var stack := Item.found("bandage", 3)
	var piece := stack.split(1)
	expect_eq(stack.count, 2)
	expect_eq(piece.count, 1)
	expect(piece.found_in_raid, "the split keeps the found-in-raid mark")


func when_made_with_more_than_a_stack_then_the_count_is_capped() -> void:
	expect_eq(Item.make("bandage", 99).count, 3)


func when_loaded_with_out_of_range_numbers_then_they_are_clamped() -> void:
	var it := Item.from_dict({"id": "poultice", "uses": 999})
	expect_eq(it.uses, 70)
	var sword := Item.from_dict({"id": "arming_sword", "cond": -4.0})
	expect_near(sword.condition, 0.0, 0.0001)


func when_every_item_is_made_then_each_has_a_size_value_and_category() -> void:
	for id in ItemDb.ITEMS:
		var d := ItemDb.def(id)
		expect(int(d.w) > 0 and int(d.h) > 0, id + " size")
		expect(d.has("value") and d.has("weight"), id + " value/weight")
		expect_has(ItemDb.CATEGORIES, d.cat, id + " category")


func when_a_weapon_is_listed_then_it_has_a_first_person_rig() -> void:
	for id in ItemDb.ITEMS:
		if ItemDb.category(id) == "weapon":
			expect_has(Weapons.ALL, ItemDb.def(id).get("rig", ""), id + " rig")
