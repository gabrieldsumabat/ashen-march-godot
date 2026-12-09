extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func _result(outcome: String) -> RaidResult:
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.outcome = outcome
	r.exit_id = "old_road"
	return r


func when_you_die_in_a_raid_then_your_gear_is_gone_but_the_pouch_stays() -> void:
	var c := _camp()
	c.loadout.pouch.add(Item.make("silver_ring"))
	c.apply_raid_result(_result(RaidOutcome.DIED))
	expect_eq(c.loadout.item_in("weapon"), null)
	expect_eq(c.loadout.pouch.count("silver_ring"), 1)
	expect_eq(c.stats.died, 1)


func when_you_extract_with_silver_then_it_is_banked() -> void:
	var c := _camp()
	c.loadout.add_carried(Item.found("coin", 40))
	c.apply_raid_result(_result(RaidOutcome.EXTRACTED))
	expect_eq(c.coin, 190)
	expect_eq(c.loadout.coin_carried(), 0)


func when_you_leave_by_the_ferry_then_the_toll_is_paid_from_the_purse() -> void:
	var c := _camp()
	var r := _result(RaidOutcome.EXTRACTED)
	r.toll = 30
	c.apply_raid_result(r)
	expect_eq(c.coin, 120)


func when_a_trader_is_brought_out_then_no_mouth_is_added_to_the_cellar() -> void:
	var c := _camp()
	var r := _result(RaidOutcome.EXTRACTED)
	r.freed = [{"id": "osric", "name": "Osric the smith"}]
	var before := c.mouths()
	c.apply_raid_result(r)
	expect_eq(c.mouths(), before)


func when_osric_is_brought_out_then_he_is_marked_rescued_and_not_placed_again() -> void:
	var c := _camp()
	var r := _result(RaidOutcome.EXTRACTED)
	r.freed = [{"id": "osric", "name": "Osric the smith"}]
	c.apply_raid_result(r)
	expect(c.flags.rescued.has("osric"))
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 1, "rescued": c.flags.rescued})
	expect_false(raid.captives.has("osric"))


func when_you_leave_by_a_key_gate_then_you_come_home_without_the_key() -> void:
	var c := _camp()
	c.loadout.add_carried(Item.make("undercroft_key"))
	var r := _result(RaidOutcome.EXTRACTED)
	r.exit_id = "undercroft_tunnel"
	r.key_used = "undercroft_key"
	c.apply_raid_result(r)
	expect_false(c.loadout.keys_carried().has("undercroft_key"))


func when_the_order_kills_you_then_you_keep_your_kit_but_lose_your_silver_and_a_third_of_the_purse() -> void:
	var c := _camp()
	c.coin = 300
	c.loadout.add_carried(Item.found("coin", 40))
	var sword := c.loadout.item_in("weapon")
	var r := _result(RaidOutcome.DIED)
	r.killed_by = FactionDb.THE_ORDER
	var lines := c.apply_raid_result(r)
	expect_eq(c.loadout.item_in("weapon"), sword, "your kit is left you")
	expect_eq(c.loadout.coin_carried(), 0, "the silver you carried is theirs")
	expect_eq(c.coin, 200, "and a third of the purse")
	expect(" ".join(lines).contains("ransom"), str(lines))


func when_anyone_else_kills_you_then_your_kit_is_lost_as_before() -> void:
	var c := _camp()
	var r := _result(RaidOutcome.DIED)
	r.killed_by = "gang:2"
	c.apply_raid_result(r)
	expect_eq(c.loadout.item_in("weapon"), null)


func when_silver_is_carried_home_then_banking_it_moves_every_coin_to_the_purse() -> void:
	var c := _camp()
	c.loadout.add_carried(Item.make("coin", 12))
	var before := c.coin
	expect_eq(RaidAftermath.bank_coins(c), 12)
	expect_eq(c.coin, before + 12)
	expect_eq(RaidAftermath.bank_coins(c), 0, "nothing is left to bank")


func when_a_boss_is_killed_in_the_raid_then_he_is_marked_dead_and_counted() -> void:
	var c := _camp()
	var r := _result(RaidOutcome.EXTRACTED)
	r.kills = [{"unit": "raider", "faction": FactionDb.BANDITS, "boss": "black_tom"}]
	c.apply_raid_result(r)
	expect(c.flags.bosses.get("black_tom", false), "his death is a fact of the campaign")
	expect_eq(c.stats.kills, 1)
	expect_eq(c.stats.raids, 1)


func when_the_raid_of_the_casket_is_over_then_the_camp_hears_the_other_side_has_gone() -> void:
	var c := _camp()
	c.war.skip_to(FactionDb.THE_ORDER, WarQuests.CASKET_QUEST)
	c.war.hand_in(FactionDb.THE_ORDER)
	var lines := c.apply_raid_result(_result(RaidOutcome.DIED))
	expect(c.war.assault_fought, "fought once, even though you fell in it")
	expect_eq(c.war.stance(FactionDb.MAMLUKS), HolyWar.GONE)
	expect(lines.any(func(l: String) -> bool: return l.contains("gone from the March")), str(lines))


func when_the_order_ransoms_you_then_they_take_a_third_of_the_purse_rounded_up() -> void:
	var c := _camp()
	c.coin = 100
	expect_eq(RaidAftermath.ransomed(c), 34)
	expect_eq(c.coin, 66)


func when_a_raid_is_applied_then_you_are_no_longer_in_the_ruins_and_the_outcome_is_remembered() -> void:
	var c := _camp()
	c.in_raid = true
	c.apply_raid_result(_result(RaidOutcome.EXTRACTED))
	expect_false(c.in_raid)
	expect_eq(c.last_outcome, RaidOutcome.EXTRACTED)


func when_both_sides_have_left_then_the_abbey_is_opened_to_the_bandits() -> void:
	var c := _camp()
	c.war.skip_to(FactionDb.MAMLUKS, WarQuests.CASKET_QUEST)
	c.war.hand_in(FactionDb.MAMLUKS)
	c.apply_raid_result(_result(RaidOutcome.EXTRACTED))
	expect_false(Gangs.KINGS_HOLD in c.world.gangs.holds(), "your side is still here")
	c.war.give_gear()
	c.war.agree_to_castle()
	c.apply_raid_result(_result(RaidOutcome.EXTRACTED))
	expect(c.war.over())
	expect(Gangs.KINGS_HOLD in c.world.gangs.holds())
