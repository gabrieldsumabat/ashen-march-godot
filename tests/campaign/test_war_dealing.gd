extends TestCase

const ORDER := FactionDb.THE_ORDER
const SULTAN := FactionDb.MAMLUKS


## A man with a rucksack and nothing in it.
func _kit() -> Loadout:
	var kit := Loadout.new()
	kit.equip(Item.make("rucksack"), "pack")
	kit.equip(Item.make("leather_belt"), "belt")
	return kit


func when_food_is_handed_over_then_as_many_portions_as_asked_leave_the_pack_and_no_more() -> void:
	var war := HolyWar.new()
	war.take(ORDER)
	var kit := _kit()
	kit.add_carried(Item.make("bread", 3))
	kit.add_carried(Item.make("salt_pork"))
	expect_eq(WarDealing.portions(kit), 5)
	expect_false(WarDealing.hand_in(war, ORDER, kit).done, "five portions are not six")
	expect_eq(WarDealing.portions(kit), 5, "and nothing was taken")
	kit.add_carried(Item.make("venison", 2))
	var got := WarDealing.hand_in(war, ORDER, kit)
	expect(got.done)
	expect(WarDealing.portions(kit) <= 5 and WarDealing.portions(kit) >= 3, "six portions gone, give or take a thing that held more than was owed: %d left" % WarDealing.portions(kit))
	expect_eq(int(WarDealing.carried(kit).get("poultice", 0)), 2, "and his pay is in your pack")
	expect_eq(war.quest(ORDER).id, WarQuests.at(ORDER, 1).id)


func when_a_thing_was_not_found_this_raid_then_it_cannot_be_handed_in() -> void:
	var war := HolyWar.new()
	war.skip_to(ORDER, 2)
	var kit := _kit()
	kit.add_carried(Item.make("emir_standard"))
	expect_false(WarDealing.ready(war, ORDER, kit), "brought up from the cellar")
	kit.add_carried(Item.found("emir_standard"))
	expect(WarDealing.ready(war, ORDER, kit))
	expect(WarDealing.hand_in(war, ORDER, kit).done)
	expect_eq(int(WarDealing.carried(kit).get("emir_standard", 0)), 1, "he took the one you found, and left the other")
	expect_eq(int(WarDealing.carried(kit, true).get("emir_standard", 0)), 0)


func when_the_casket_is_handed_in_then_it_says_so_and_the_casket_is_gone_from_the_pack() -> void:
	var war := HolyWar.new()
	war.skip_to(SULTAN, WarQuests.CASKET_QUEST)
	var kit := _kit()
	expect_false(WarDealing.ready(war, SULTAN, kit))
	kit.add_carried(Item.make(WarQuests.CASKET))
	var got := WarDealing.hand_in(war, SULTAN, kit)
	expect(got.done and got.casket, "one that lay in the cellar a while is as good")
	expect_eq(int(WarDealing.carried(kit).get(WarQuests.CASKET, 0)), 0)
	expect_eq(war.casket_with, SULTAN)


func when_progress_is_asked_then_each_objective_says_how_far_it_has_got() -> void:
	var war := HolyWar.new()
	war.take(SULTAN)
	var kit := _kit()
	kit.add_carried(Item.make("bandage", 3))
	for i in 5:
		kit.add_carried(Item.make("honey"))
	expect_eq(WarDealing.progress(war, SULTAN, kit), [[3, 4] as Array[int], [2, 2] as Array[int]])


func when_the_kit_is_given_then_it_is_worn_where_there_is_room_and_heaped_where_there_is_none() -> void:
	var war := HolyWar.new()
	war.skip_to(ORDER, WarQuests.CASKET_QUEST)
	war.hand_in(ORDER)
	war.assault_over()
	var bare := Loadout.new()
	var got := WarDealing.take_gear(war, bare)
	expect_eq(got.given.size(), WarQuests.GEAR[ORDER].size())
	expect_eq(bare.item_in("head").id, "great_helm")
	expect_eq(bare.item_in("body").id, "plate_harness")
	expect_eq(bare.item_in("weapon").id, "war_hammer")
	expect(got.heap.is_empty(), "a bare man can put all of it on")
	expect_false(war.owes_gear(), "it is given once")


func when_a_man_has_no_room_then_what_he_is_given_is_heaped_for_him() -> void:
	var kit := Loadout.new()
	kit.equip(Item.make("gambeson"), "body")
	var heap := WarDealing._give(kit, [["plate_harness", 1]])
	expect_eq(heap.size(), 1, "his body is covered and he carries nothing a harness goes into")
	if not heap.is_empty():
		expect_eq(heap[0].id, "plate_harness")


func when_quests_are_handed_in_then_more_of_his_goods_are_offered() -> void:
	var war := HolyWar.new()
	expect(WarDealing.offers(war, ORDER).is_empty(), "nothing for a stranger")
	war.skip_to(ORDER, 1)
	expect_eq(WarDealing.offers(war, ORDER).size(), 1)
	expect(WarDealing.offers(war, SULTAN).is_empty(), "the other side's man is closed to you")
	war.skip_to(ORDER, 4)
	expect_eq(WarDealing.offers(war, ORDER).size(), WarDealing.STOCK[ORDER].size())


func when_every_offer_is_read_then_its_goods_and_its_price_exist() -> void:
	for side: String in WarDealing.STOCK:
		for e: Dictionary in WarDealing.STOCK[side]:
			expect(ItemDb.has(str(e.item)), "%s sells %s" % [side, e.item])
			for id: String in e.for:
				expect(ItemDb.has(id), "%s asks for %s" % [side, id])


func when_you_barter_then_the_price_leaves_your_pack_and_the_goods_come_into_it() -> void:
	var offer: Dictionary = WarDealing.STOCK[SULTAN][1]
	var kit := _kit()
	kit.add_carried(Item.make("iron_ingot"))
	expect_ne(WarDealing.why_not(offer, kit), "")
	expect_false(WarDealing.buy(offer, kit).done)
	kit.add_carried(Item.make("iron_ingot"))
	expect_eq(WarDealing.why_not(offer, kit), "")
	expect(WarDealing.buy(offer, kit).done)
	expect_eq(int(WarDealing.carried(kit).get("iron_ingot", 0)), 0)
	expect(kit.item_in("weapon") != null and kit.item_in("weapon").id == "sabre", "an empty hand takes it")


func when_valuables_are_sold_then_silver_comes_for_them_and_quest_things_and_coin_stay() -> void:
	var kit := _kit()
	kit.add_carried(Item.make("silver_ring"))
	kit.add_carried(Item.make("goblet"))
	kit.add_carried(Item.make("coin", 12))
	kit.add_carried(Item.make("emir_standard"))
	var worth := WarDealing.valuables_worth(kit)
	expect(worth > 0)
	expect_eq(WarDealing.sell_valuables(kit), worth)
	var have := WarDealing.carried(kit)
	expect_eq(int(have.get("coin", 0)), 12 + worth)
	expect_eq(int(have.get("silver_ring", 0)), 0)
	expect_eq(int(have.get("emir_standard", 0)), 1)
