extends TestCase


func when_a_rank_1_man_sees_a_held_heavy_then_he_guards_only_after_three_seconds() -> void:
	expect_false(CombatRank.reads_charge(1, 2.9))
	expect(CombatRank.reads_charge(1, 3.0))


func when_a_rank_5_man_sees_a_held_heavy_then_he_guards_after_one_second() -> void:
	expect_false(CombatRank.reads_charge(5, 0.9))
	expect(CombatRank.reads_charge(5, 1.0))


func when_the_rank_rises_then_he_reads_you_sooner_and_more_often() -> void:
	for n in range(1, CombatRank.MOST):
		var lo := CombatRank.numbers(n)
		var hi := CombatRank.numbers(n + 1)
		expect(float(hi.react) < float(lo.react), "react at %d" % n)
		expect(float(hi.skill) > float(lo.skill), "skill at %d" % n)
		expect(float(hi.charge_read) < float(lo.charge_read), "charge at %d" % n)


func when_a_man_is_rank_1_then_he_strikes_only_light_blows() -> void:
	expect_eq(float(CombatRank.numbers(1).heavy), 0.0)
	expect(float(CombatRank.numbers(2).heavy) > 0.0)


func when_a_man_is_rank_2_then_his_heavies_can_be_blocked_and_from_3_some_cannot() -> void:
	expect_near(float(CombatRank.numbers(2).red), 0.0, 0.001)
	expect(float(CombatRank.numbers(3).red) > 0.0)


func when_a_man_is_below_rank_4_then_he_never_parries_shoves_or_feints() -> void:
	for n in [1, 2, 3]:
		expect_false(CombatRank.is_cunning(n), str(n))
		expect_near(float(CombatRank.numbers(n).feint), 0.0, 0.001)
		expect_near(float(CombatRank.numbers(n).parry), 0.0, 0.001)
	expect(CombatRank.is_cunning(4))


func when_a_man_is_rank_5_then_his_wind_up_gives_less_warning_and_he_punishes_your_recovery() -> void:
	var top := CombatRank.numbers(5)
	expect(float(top.tell) > float(CombatRank.numbers(4).tell))
	expect(bool(top.punish))
	expect_false(bool(CombatRank.numbers(4).punish))


func when_a_man_leads_then_his_rank_rises_and_a_boss_is_the_most() -> void:
	expect_eq(CombatRank.of("levy"), 1)
	expect_eq(CombatRank.of("levy", LeaderRank.LIEUTENANT), 2)
	expect_eq(CombatRank.of("knight"), 5, "a knight is always the most")
	expect_eq(CombatRank.of("knight", LeaderRank.LIEUTENANT), 5)
	expect_eq(CombatRank.of("raider", LeaderRank.LIEUTENANT), 4)
	expect_eq(CombatRank.of("thrall", LeaderRank.BOSS), 5)
	expect_eq(CombatRank.of("marauder", LeaderRank.CAPTAIN), 5)
	expect_eq(CombatRank.of("somebody_new"), 3)


func when_an_enemy_takes_a_rank_then_his_fight_follows_it() -> void:
	var r := Raider.new()
	r.set_rank(1)
	expect_near(r.heavy_chance, 0.0, 0.001)
	expect_false(r.is_cunning())
	r.set_rank(5)
	expect(r.heavy_chance > 0.0)
	expect(r.unblockable_chance > 0.0)
	expect(r.is_cunning())
	r.free()


func when_a_man_strikes_a_light_blow_then_its_wind_up_is_never_quicker_than_a_plain_mans() -> void:
	for n in range(1, CombatRank.MOST + 1):
		expect(float(CombatRank.numbers(n).tell_light) <= 1.0, str(n))


func when_a_man_is_of_low_rank_then_his_blows_come_no_slower_than_a_plain_mans() -> void:
	for n in range(1, CombatRank.MOST + 1):
		expect(float(CombatRank.numbers(n).tell) >= 1.0, str(n))
		expect(float(CombatRank.numbers(n).tell_light) >= 1.0, str(n))


func when_the_rank_rises_then_he_swings_more_often() -> void:
	for n in range(1, CombatRank.MOST):
		expect(float(CombatRank.numbers(n + 1).tempo) < float(CombatRank.numbers(n).tempo), "tempo at %d" % n)


func when_a_man_is_rank_5_then_his_breath_is_yours_and_each_rank_down_has_15_percent_less() -> void:
	expect_near(CombatRank.breath(5), BreathRules.BREATH, 0.001)
	for n in range(1, CombatRank.MOST):
		expect_near(CombatRank.breath(n), BreathRules.BREATH * (1.0 - 0.15 * (CombatRank.MOST - n)), 0.001, "rank %d" % n)


func when_a_halqa_comes_out_then_he_has_a_little_more_breath_than_his_rank_gives() -> void:
	expect_near(CombatRank.breath(3, "halqa"), CombatRank.breath(3) * 1.15, 0.001)
	expect_near(CombatRank.breath(3, "order_man_at_arms"), CombatRank.breath(3), 0.001, "others by their rank alone")
