extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func _result(outcome: String) -> RaidResult:
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.outcome = outcome
	r.exit_id = "old_road"
	return r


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


func when_night_falls_with_enough_food_then_everyone_eats_one_portion() -> void:
	var c := _camp()
	c.larder = 20.0
	c.end_day(Dice.new(5))
	expect_eq(c.day, 2)
	# the night itself may cost or bring a little, so only the meal is certain
	expect(c.larder <= 20.0 - c.mouths() + 2.0 and c.larder >= 20.0 - c.mouths() - 3.0)
	expect_eq(c.hungry_days, 0)


func when_the_larder_runs_dry_for_days_then_a_survivor_leaves() -> void:
	var c := _camp()
	var before := c.survivors.size()
	for i in NightPasses.HUNGRY_DAYS_BEFORE_LOSS:
		c.larder = 0.0
		c.end_day(Dice.new(100 + i))
	expect_eq(c.survivors.size(), before - 1)


func when_you_die_in_a_raid_then_your_gear_is_gone_but_the_pouch_stays() -> void:
	var c := _camp()
	c.loadout.pouch.add(Item.make("silver_ring"))
	c.apply_raid_result(_result("died"))
	expect_eq(c.loadout.item_in("weapon"), null)
	expect_eq(c.loadout.pouch.count("silver_ring"), 1)
	expect_eq(c.stats.died, 1)


func when_you_extract_with_silver_then_it_is_banked() -> void:
	var c := _camp()
	c.loadout.add_carried(Item.found("coin", 40))
	c.apply_raid_result(_result("extracted"))
	expect_eq(c.coin, 190)
	expect_eq(c.loadout.coin_carried(), 0)


func when_you_leave_by_the_ferry_then_the_toll_is_paid_from_the_purse() -> void:
	var c := _camp()
	var r := _result("extracted")
	r.toll = 30
	c.apply_raid_result(r)
	expect_eq(c.coin, 120)


func when_a_trader_is_brought_out_then_no_mouth_is_added_to_the_cellar() -> void:
	var c := _camp()
	var r := _result("extracted")
	r.freed = [{"id": "osric", "name": "Osric the smith"}]
	var before := c.mouths()
	c.apply_raid_result(r)
	expect_eq(c.mouths(), before)


func when_osric_is_brought_out_then_he_is_marked_rescued_and_not_placed_again() -> void:
	var c := _camp()
	var r := _result("extracted")
	r.freed = [{"id": "osric", "name": "Osric the smith"}]
	c.apply_raid_result(r)
	expect(c.flags.rescued.has("osric"))
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 1, "rescued": c.flags.rescued})
	expect_false(raid.captives.has("osric"))


func when_a_reward_does_not_fit_then_it_waits_in_the_overflow() -> void:
	var c := _camp()
	c.stash = ItemGrid.new(1, 1)
	c.stash.add(Item.make("silver_ring"))
	c.receive(Item.make("goblet"))
	expect_eq(c.overflow.size(), 1)
	c.stash = ItemGrid.new(3, 3)
	expect_eq(c.clear_overflow(), 1)


func when_saved_and_loaded_then_the_campaign_comes_back() -> void:
	var c := _camp()
	c.day = 7
	c.coin = 333
	c.quests.done["m_teeth"] = true
	c.flags.route_known = true
	c.journey.cart_stage = 1
	var copy := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	expect_eq(copy.day, 7)
	expect_eq(copy.coin, 333)
	expect(copy.quests.is_done("m_teeth"))
	expect(copy.flags.get("route_known", false))
	expect_eq(copy.journey.cart_stage, 1)
	expect_eq(copy.loadout.item_in("weapon").id, "arming_sword")
	expect_eq(copy.survivors.size(), c.survivors.size())


func when_a_save_has_absurd_numbers_then_they_are_clamped() -> void:
	var c := Campaign.from_dict({"day": -5, "coin": -100, "cart_stage": 99})
	expect_eq(c.day, 1)
	expect_eq(c.coin, 0)
	expect_eq(c.journey.cart_stage, Journey.CART_STAGES.size())


func when_you_fall_in_a_raid_then_you_wake_whole_and_owe_no_tending() -> void:
	var c := _camp()
	c.take_wounds({"chest": 0.2, "left_leg": 0.0}, true)
	expect_false(c.is_hurt())
	expect_eq(c.tending_cost(), 0)


func when_you_get_out_alive_hurt_then_your_wounds_come_home_to_be_paid_for() -> void:
	var c := _camp()
	c.take_wounds({"chest": 0.5}, false)
	expect(c.is_hurt())
	expect(c.tending_cost() > 0)


func when_a_hurt_night_passes_fed_then_each_wound_mends_a_third() -> void:
	var c := _camp()
	c.take_wounds({"left_arm": 0.3}, false)
	c.larder = 100.0
	c.end_day(Dice.new(1))
	expect_near(float(c.wounds.left_arm), 0.3 + WoundCare.HEAL_PER_NIGHT, 0.001)


func when_a_wound_is_nearly_whole_then_a_night_closes_it() -> void:
	var c := _camp()
	c.take_wounds({"left_arm": 0.8}, false)
	c.larder = 100.0
	var lines := c.end_day(Dice.new(1))
	expect_false(c.is_hurt())
	expect_has(lines, "Your wounds have closed.")


func when_anselm_tends_you_then_it_costs_silver_by_the_health_mended() -> void:
	var c := _camp()
	c.take_wounds({"chest": 0.5}, false)
	expect_eq(c.hurt_points(), roundi(0.5 * 85.0))
	var cost := c.tending_cost()
	var before := c.coin
	expect(c.tend_all())
	expect_eq(c.coin, before - cost)
	expect_false(c.is_hurt())


func when_brother_anselm_is_not_home_then_maud_tends_you_and_he_charges_less_once_he_is() -> void:
	var c := Campaign.new_game(3)
	c.take_wounds({"chest": 0.5, "left_leg": 0.6}, false)
	expect_eq(c.tender(), "maud", "from the first day")
	var maud := c.tending_cost()
	expect(maud > 0 and maud <= ceili(c.hurt_points() * 0.6), "cheaper than before: %d silver for %d health" % [maud, c.hurt_points()])
	c.quests.done["m_ransom_anselm"] = true   # ransomed: he is home
	expect_eq(c.tender(), "anselm")
	expect(c.tending_cost() < maud, "Brother Anselm for less")


func when_wounds_are_saved_then_they_load_back() -> void:
	var c := _camp()
	c.take_wounds({"belly": 0.4}, false)
	var again := Campaign.from_dict(c.to_dict())
	expect_near(float(again.wounds.belly), 0.4, 0.001)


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


func when_you_leave_by_a_key_gate_then_you_come_home_without_the_key() -> void:
	var c := _camp()
	c.loadout.add_carried(Item.make("undercroft_key"))
	var r := _result("extracted")
	r.exit_id = "undercroft_tunnel"
	r.key_used = "undercroft_key"
	c.apply_raid_result(r)
	expect_false(c.loadout.keys_carried().has("undercroft_key"))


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


func when_a_save_from_before_the_gangs_had_black_tom_dead_then_his_lieutenant_leads_and_hates_you() -> void:
	var c := _camp()
	c.flags.bosses["black_tom"] = true
	var d := c.to_dict()
	(d.world as Dictionary).erase("gangs")
	var loaded := Campaign.from_dict(JSON.parse_string(JSON.stringify(d)))
	var hall := loaded.world.gangs.hall_holder()
	expect(hall.boss != Gangs.BLACK_TOM, hall.boss)
	expect(hall.has_grudge("player"))


func when_the_order_kills_you_then_you_keep_your_kit_but_lose_your_silver_and_a_third_of_the_purse() -> void:
	var c := _camp()
	c.coin = 300
	c.loadout.add_carried(Item.found("coin", 40))
	var sword := c.loadout.item_in("weapon")
	var r := _result("died")
	r.killed_by = "order"
	var lines := c.apply_raid_result(r)
	expect_eq(c.loadout.item_in("weapon"), sword, "your kit is left you")
	expect_eq(c.loadout.coin_carried(), 0, "the silver you carried is theirs")
	expect_eq(c.coin, 200, "and a third of the purse")
	expect(" ".join(lines).contains("ransom"), str(lines))


func when_anyone_else_kills_you_then_your_kit_is_lost_as_before() -> void:
	var c := _camp()
	var r := _result("died")
	r.killed_by = "gang:2"
	c.apply_raid_result(r)
	expect_eq(c.loadout.item_in("weapon"), null)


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


func when_every_weapon_was_given_then_a_reloaded_campaign_does_not_give_it_again() -> void:
	var c := Campaign.new_game(1)
	expect(c.give_every_weapon() > 0)
	var loaded := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	expect_eq(loaded.give_every_weapon(), 0, "a second set of every weapon after loading the save")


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


func when_you_cannot_afford_the_tending_then_it_is_refused_and_costs_nothing() -> void:
	var c := Campaign.new_game(3)
	c.take_wounds({"chest": 0.5}, false)
	c.coin = c.tending_cost() - 1
	var before := c.coin
	expect_false(c.tend_all(), "short of silver")
	expect_eq(c.coin, before, "nothing taken")
	expect(c.is_hurt(), "still hurt")
