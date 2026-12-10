extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func when_a_new_game_starts_then_you_are_armed_and_maud_is_with_you() -> void:
	var c := _camp()
	expect_eq(c.loadout.item_in("weapon").id, "arming_sword")
	expect_eq(c.survivors[0].name, "Maud")
	expect_eq(c.mouths(), Campaign.STARTING_SURVIVORS + 2)


func when_food_is_stored_then_it_leaves_the_stash_and_fills_the_larder() -> void:
	var c := _camp()
	var pork := Item.make("salt_pork")
	c.stash.add(pork)
	var before := c.larder
	expect_near(c.store_food(pork, c.stash), 2.0, 0.001)
	expect_near(c.larder, before + 2.0, 0.001)
	expect_false(c.stash.has_item(pork))


func when_something_that_is_not_food_is_stored_then_nothing_happens() -> void:
	var c := _camp()
	var ring := Item.make("silver_ring")
	c.stash.add(ring)
	expect_near(c.store_food(ring, c.stash), 0.0, 0.0001)
	expect(c.stash.has_item(ring))


func when_a_reward_does_not_fit_then_it_waits_in_the_overflow() -> void:
	var c := _camp()
	c.stash = ItemGrid.new(1, 1)
	c.stash.add(Item.make("silver_ring"))
	c.receive(Item.make("goblet"))
	expect_eq(c.overflow.size(), 1)
	c.stash = ItemGrid.new(3, 3)
	expect_eq(c.clear_overflow(), 1)


func when_you_unload_then_what_the_cellar_can_use_goes_to_the_stash_and_the_rest_stays_on_you() -> void:
	var c := Campaign.new_game(3)
	c.stash = ItemGrid.new(Campaign.STASH_W, Campaign.STASH_H)
	c.loadout = Loadout.new()
	c.loadout.equip(Item.make("leather_belt"), "belt")
	c.loadout.equip(Item.make("rucksack"), "pack")
	c.loadout.item_in("belt").contents.add(Item.make("bandage"))
	c.loadout.item_in("belt").contents.add(Item.make("ale"))
	c.loadout.item_in("pack").contents.add(Item.make("bread"))
	c.loadout.item_in("pack").contents.add(Item.make("timber"))
	c.loadout.pouch.add(Item.make("goblet"))
	c.loadout.pouch.add(Item.make("keyring"))
	c.loadout.pouch.add(Item.make("reeve_key"))
	expect_eq(c.carried_count(), 3)
	expect_eq(c.unload_carried(), 3)
	expect_eq(c.carried_count(), 0)
	for id in ["bread", "timber", "goblet"]:
		expect_eq(c.stash.count(id), 1, id + " goes to the stash")
	for id in ["bandage", "ale", "keyring", "reeve_key"]:
		expect_eq(c.loadout.count_carried(id), 1, id + " stays on you")
	expect(c.loadout.item_in("pack") != null, "you still wear the pack")


func when_a_whetstone_is_used_at_home_then_the_dullest_edge_you_own_is_sharpened() -> void:
	var c := Campaign.new_game(3)
	var worn := Item.make("arming_sword")
	worn.condition = 0.8
	c.loadout.equip(worn, "weapon")
	var dull := Item.make("bearded_axe")
	dull.condition = 0.4
	c.stash.add(dull)
	var stone := Item.make("whetstone")
	c.stash.add(stone)
	expect_eq(c.dullest_edge(), dull)
	var res := c.sharpen(stone, c.stash)
	expect(res.ok, str(res.text))
	expect_near(dull.condition, 0.7, 0.001)
	expect_near(worn.condition, 0.8, 0.001, "the other edge waits its turn")


func when_every_edge_is_good_then_the_whetstone_is_not_spent() -> void:
	var c := Campaign.new_game(3)
	for it in c.stash.items():
		if it.def().get("cond", false):
			it.condition = 1.0
	var w := c.loadout.item_in("weapon")
	if w:
		w.condition = 1.0
	var stone := Item.make("whetstone")
	expect_false(c.sharpen(stone, c.stash).ok)
	expect_eq(stone.uses, 4)


func when_the_stash_holds_only_drink_then_nothing_would_go_in_the_larder() -> void:
	var c := _camp()
	c.stash = ItemGrid.new(Campaign.STASH_W, Campaign.STASH_H)
	c.stash.add(Item.make("ale", 2))
	c.stash.add(Item.make("waterskin"))
	expect_near(c.stash_portions(), 0.0, 0.001)
	c.stash.add(Item.make("bread"))
	expect(c.stash_portions() > 0.0)
	var before := c.larder
	c.store_all_food()
	expect_near(c.larder, before + Campaign.portions_in(Item.make("bread")) * c.works.food_mult(), 0.001)
	expect_eq(c.stash.count("ale"), 2, "drink stays in the stash")


func when_armour_is_worn_then_the_whetstone_leaves_it_to_osric() -> void:
	var c := Campaign.new_game(3)
	c.stash = ItemGrid.new(Campaign.STASH_W, Campaign.STASH_H)
	c.loadout.item_in("weapon").condition = 1.0
	var mail := Item.make("mail_hauberk")
	mail.condition = 0.2
	c.stash.add(mail)
	expect_eq(c.dullest_edge(), null)
	expect_false(c.sharpen(Item.make("whetstone"), c.stash).ok)
	expect_near(mail.condition, 0.2, 0.001)


func when_brand_is_paid_to_retrain_you_then_the_silver_goes_and_the_points_come_back() -> void:
	var c := Campaign.new_game(2)
	c.progress.level = 3
	c.progress.take("deep_lungs")
	c.coin = c.progress.retrain_cost() - 1
	expect_false(c.retrain(), "not enough silver")
	c.coin += 1
	expect(c.retrain())
	expect_eq(c.coin, 0)
	expect_eq(c.progress.spent(), 0)
	expect_false(c.retrain(), "nothing left to unlearn")


func when_the_journey_is_not_ready_then_you_cannot_set_out() -> void:
	var c := Campaign.new_game(2)
	expect_false(c.journey.can_depart(c))
	expect_false(c.set_out())
	expect_false(c.departed)


func when_a_new_game_begins_then_you_carry_enough_physic_for_a_bad_first_fight() -> void:
	var c := Campaign.new_game(4)
	expect(c.loadout.count_carried("salve") >= 2, "two salves")
	expect(c.loadout.count_carried("bandage") >= 3, "three bandages")
	expect(c.loadout.count_carried("ligature") >= 1, "a ligature")


func when_every_weapon_is_given_then_the_stash_holds_one_of_each_and_only_once() -> void:
	var c := Campaign.new_game(6)
	var given := c.give_every_weapon()
	expect(given >= 20, "every weapon: %d" % given)
	expect_eq(c.stash.count("greatsword") + c.overflow.filter(func(it: Item) -> bool: return it.id == "greatsword").size(), 1)
	expect_eq(c.stash.count("rough_hatchet"), 0, "not the cellar's hatchet")
	expect_eq(c.give_every_weapon(), 0, "once a campaign")
func when_the_silver_is_short_then_a_cost_says_how_much_it_needs() -> void:
	var c := Campaign.new_game(2)
	c.coin = 29
	expect_eq(c.can_afford({"silver": 30}), "Needs 30 silver")
	c.coin = 30
	expect_eq(c.can_afford({"silver": 30}), "", "exactly enough")


func when_the_stash_lacks_the_stuff_then_a_cost_names_what_is_missing() -> void:
	var c := Campaign.new_game(2)
	c.stash = ItemGrid.new(Campaign.STASH_W, Campaign.STASH_H)
	c.stash.add(Item.make("nails", 2))
	expect_eq(c.can_afford({"stuff": {"nails": 3}}), "Needs 3 %s" % ItemDb.display_name("nails"))
	expect_eq(c.can_afford({"stuff": {"nails": 2}}), "", "exactly enough")


func when_a_cost_asks_for_nothing_then_it_is_affordable() -> void:
	var c := Campaign.new_game(2)
	c.coin = 0
	expect_eq(c.can_afford({}), "")


func when_both_silver_and_stuff_are_short_then_the_silver_is_named_first() -> void:
	var c := Campaign.new_game(2)
	c.coin = 0
	expect_eq(c.can_afford({"silver": 5, "stuff": {"nails": 99}}), "Needs 5 silver")


func when_a_cost_is_paid_then_its_silver_leaves_the_purse_and_its_stuff_the_stash() -> void:
	var c := Campaign.new_game(2)
	c.stash = ItemGrid.new(Campaign.STASH_W, Campaign.STASH_H)
	c.stash.add(Item.make("nails", 5))
	c.coin = 40
	c.pay({"silver": 15, "stuff": {"nails": 3}})
	expect_eq(c.coin, 25)
	expect_eq(c.stash.count("nails"), 2)


func when_the_stash_is_short_of_some_things_then_it_says_how_many_of_each_it_lacks() -> void:
	var c := Campaign.new_game(2)
	c.stash = ItemGrid.new(Campaign.STASH_W, Campaign.STASH_H)
	c.stash.add(Item.make("nails", 2))
	expect_eq(c.short_of({"nails": 5, "timber": 2}), {"nails": 3, "timber": 2})
	expect_eq(c.short_of({"nails": 2}), {}, "it has all of that")

func when_a_new_game_begins_then_only_maud_is_met_and_the_intro_is_still_to_see() -> void:
	var c := Campaign.new_game(1)
	expect(c.has_met("maud"), "Maud is the one who took you in")
	expect_false(c.has_seen_intro(), "the intro not yet shown")
	c.see_intro()
	expect(c.has_seen_intro(), "seen once, never again")


func when_a_trader_is_here_and_unmet_then_they_are_next_to_introduce_themself_once() -> void:
	var c := Campaign.new_game(1)
	var next := c.next_to_meet()
	if next == "":
		for tid: String in TraderDb.ORDER:
			expect(c.has_met(tid) or not c.trade.is_unlocked(tid, c), "%s is here, unmet, yet nobody comes forward" % tid)
		return
	expect(c.trade.is_unlocked(next, c), "%s is here" % next)
	c.meet(next)
	expect(c.has_met(next), "met once")
	expect_ne(c.next_to_meet(), next, "and not introduced twice")
