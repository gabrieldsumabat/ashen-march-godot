extends TestCase

const ORDER := FactionDb.THE_ORDER
const SULTAN := FactionDb.MAMLUKS
const FAR_AWAY: Array[Vector2] = [Vector2(500, 500)]


## A raid on Dunmere with both sides of the holy war come to it, as the war stands. duke: how
## strong the Duke's men are there (0: none, so the war's own parties can be counted).
func _director(war: HolyWar, duke := 0.0, seed_value := 3) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "day": 9, "start_id": "cellar", "minutes": 30.0})
	var d := RaidDirector.new(raid, {FactionDb.HOST: duke, FactionDb.BANDITS: 0.0, ORDER: 0.3, SULTAN: 0.3}, Dice.new(seed_value))
	d.war.war = war
	d.populate()
	return d


func _of(d: RaidDirector, side: String) -> Array[Warband]:
	var out: Array[Warband] = []
	for b in d.live_bands():
		if b.faction == side:
			out.append(b)
	return out


func _keepers(d: RaidDirector, side: String) -> Array[Warband]:
	return _of(d, side).filter(func(b: Warband) -> bool: return b.keeps_ground())


func _abroad(d: RaidDirector, side: String) -> Array[Warband]:
	return _of(d, side).filter(func(b: Warband) -> bool: return not b.keeps_ground())


func _run(d: RaidDirector, seconds: int) -> void:
	for i in seconds:
		d.tick(1.0, FAR_AWAY)
		d.raid.advance(1.0)


func _wipe_out(d: RaidDirector, b: Warband, by_player := false) -> void:
	for i in range(b.units.size() - 1, -1, -1):
		if b.alive[i]:
			d.report_death(b.id, i, by_player, b.pos)


func when_both_sides_are_here_then_each_keeps_its_base_and_sends_one_party_out() -> void:
	var d := _director(HolyWar.new())
	for side: String in HolyWar.SIDES:
		var zone := MapDb.zone_in(d.raid.map, str(d.war.base(side).zone))
		var keepers := _keepers(d, side)
		expect_eq(keepers.size(), 2, "%s: its gate's guard and its commander" % side)
		for b in keepers:
			expect_eq(b.objective_kind(), GuardObjective.KIND)
			expect(b.post.distance_to(zone.pos) <= float(zone.radius), "%s keeps a post in its base" % side)
			expect_same_ground(d.ground_kept(b), d.war.ground(side), "and fights nobody off its ground")
			expect_eq(b.morale, 0.0, "they never run")
		var led := keepers.filter(func(b: Warband) -> bool: return b.boss_id == RaidWar.COMMANDERS[side])
		expect_eq(led.size(), 1, "%s's commander is at home" % side)
		expect_eq(led[0].leader_rank, LeaderRank.BOSS)
		expect_eq(led[0].title, FactionDb.BOSSES[RaidWar.COMMANDERS[side]].name)
		var abroad := _abroad(d, side)
		expect_eq(abroad.size(), 1, "%s: one party out on its errand" % side)
		expect_eq(abroad[0].objective_kind(), LootObjective.KIND)
		expect_eq(abroad[0].want, RaidWar.ERRANDS[side])
		expect_eq(abroad[0].home, d.war.base(side).way_pos, "it carries what it takes home")


func when_nobody_has_brought_the_war_then_neither_side_is_on_the_map() -> void:
	var d := _director(null)
	expect(_of(d, ORDER).is_empty() and _of(d, SULTAN).is_empty())


func when_a_side_has_gone_then_none_of_its_men_are_on_the_map() -> void:
	var war := HolyWar.new()
	war.gone = [SULTAN]
	var d := _director(war)
	expect(_of(d, SULTAN).is_empty())
	expect_false(_of(d, ORDER).is_empty(), "the other stays")
	expect_false(d.war.here(SULTAN))


func when_a_commander_has_fallen_then_a_lesser_man_keeps_his_post() -> void:
	var war := HolyWar.new()
	war.fell("emir")
	var d := _director(war)
	var keepers := _keepers(d, SULTAN)
	expect_eq(keepers.size(), 2)
	expect(keepers.all(func(b: Warband) -> bool: return b.boss_id == ""), "no Emir")


func when_you_have_not_chosen_then_both_sides_let_you_be() -> void:
	var d := _director(HolyWar.new())
	expect_eq(d.lets_be, HolyWar.SIDES)
	expect(d.sworn.is_empty() and d.hostile.is_empty())


func when_you_have_chosen_then_your_side_stands_with_you_and_the_other_sets_on_you() -> void:
	var war := HolyWar.new()
	war.skip_to(ORDER, WarQuests.KILL_QUEST)
	var d := _director(war)
	expect_eq(d.lets_be, [ORDER])
	expect_eq(d.sworn, [ORDER])
	expect_eq(d.hostile, [SULTAN])


func when_a_quest_is_taken_in_the_raid_then_the_sides_stand_to_you_as_the_war_now_has_it() -> void:
	var war := HolyWar.new()
	war.skip_to(SULTAN, 0)
	war.hand_in(SULTAN)
	var d := _director(war)
	expect(d.hostile.is_empty())
	war.take(SULTAN)
	d.war.quest_taken(SULTAN)
	expect_eq(d.hostile, [ORDER], "the kill quest, taken at the camp: the Order is your enemy from that moment")
	expect_eq(d.sworn, [SULTAN])


func when_a_man_of_a_side_falls_to_you_before_you_chose_then_it_turns_on_you() -> void:
	var war := HolyWar.new()
	var d := _director(war)
	var b: Warband = _abroad(d, ORDER)[0]
	d.report_death(b.id, b.units.size() - 1, true, b.pos)
	expect_eq(war.stance(ORDER), HolyWar.ENEMY)
	expect_eq(d.hostile, [ORDER])
	expect_eq(war.stance(SULTAN), HolyWar.OPEN)


func when_men_fall_to_someone_else_then_no_quest_counts_them_and_nobody_turns() -> void:
	var war := HolyWar.new()
	var d := _director(war)
	var b: Warband = _abroad(d, SULTAN)[0]
	d.report_death(b.id, b.units.size() - 1, false, b.pos)
	expect_eq(war.stance(SULTAN), HolyWar.OPEN)


func when_the_kill_quest_is_in_hand_then_the_men_you_kill_count_as_they_fall() -> void:
	var war := HolyWar.new()
	war.skip_to(ORDER, WarQuests.KILL_QUEST)
	var d := _director(war)
	_wipe_out(d, _abroad(d, SULTAN)[0], true)
	expect(war.ready(ORDER, {}, {}, 0), "five of the Sultan's men, in the raid")


func when_you_kill_one_of_the_order_then_the_brothers_close_ranks() -> void:
	var war := HolyWar.new()
	war.skip_to(SULTAN, WarQuests.KILL_QUEST)
	var d := _director(war)
	var order := _of(d, ORDER)
	expect(order[0].aggression < Aggression.BOLD, "wary at first")
	d.report_death(order[0].id, order[0].units.size() - 1, true, order[0].pos)
	for b in order:
		expect(b.aggression >= Aggression.BOLD, "party %d still at aggression %d" % [b.id, b.aggression])


func when_a_quest_wants_a_named_man_dead_then_he_leads_his_sides_errand() -> void:
	var war := HolyWar.new()
	war.skip_to(SULTAN, 4)
	var d := _director(war)
	var foragers: Warband = _abroad(d, ORDER)[0]
	expect_eq(foragers.boss_id, "order_marshal")
	expect_eq(foragers.title, "The Marshal")
	d.report_death(foragers.id, 1, true, foragers.pos)
	expect_false(war.ready(SULTAN, {}, {}, 0), "one of his men is not the marshal")
	d.report_death(foragers.id, 0, true, foragers.pos)
	expect(war.ready(SULTAN, {}, {}, 0))


func when_no_quest_wants_him_then_the_named_man_is_not_out() -> void:
	var d := _director(HolyWar.new())
	expect_eq(_abroad(d, ORDER)[0].boss_id, "")


func when_his_quest_is_taken_in_the_raid_then_the_named_man_sets_out_from_his_base() -> void:
	var war := HolyWar.new()
	war.skip_to(ORDER, 3)
	war.hand_in(ORDER)
	var d := _director(war)
	d.drain_new_bands()
	war.take(ORDER)
	d.war.quest_taken(ORDER)
	var come := d.drain_new_bands()
	expect_eq(come.size(), 1)
	expect_eq(come[0].boss_id, "emir_captain")
	expect_eq(come[0].pos, d.war.base(SULTAN).way_pos)


func when_the_sides_meet_then_they_fight_and_nobody_else_fights_them() -> void:
	var d := _director(HolyWar.new(), 0.5)
	var order: Warband = _of(d, ORDER)[0]
	var sultan: Warband = _of(d, SULTAN)[0]
	var duke: Warband = _of(d, FactionDb.HOST)[0]
	expect(d.war.may_fall_out(order, sultan))
	expect_false(d.war.may_fall_out(duke, order), "the Duke only cares about the bandits")
	expect_false(d.war.may_fall_out(sultan, duke))
	expect(d.war.may_fall_out(duke, duke), "what is not the war's is not the war's to forbid")


func when_you_carry_the_casket_then_one_side_hunts_you_and_the_other_walks_with_you() -> void:
	var war := HolyWar.new()
	war.skip_to(ORDER, WarQuests.CASKET_QUEST)
	var d := _director(war)
	d.drain_new_bands()
	var you := Vector2(-40, -100)
	d.war.casket_carried(you)
	_run(d, 1)
	var come := d.drain_new_bands()
	expect_eq(come.size(), 2)
	for b in come:
		expect_eq(b.objective_kind(), ShadowObjective.KIND)
		expect_eq(b.hunt_point, you)
		expect_eq(b.pos.distance_to(d.war.base(b.faction).way_pos) < 5.0, true, "each sets out from its own base")
	expect_eq(come.map(func(b: Warband) -> String: return b.faction), [SULTAN, ORDER])
	d.war.casket_carried(you + Vector2(10, 0))
	_run(d, 1)
	expect_eq(come[0].hunt_point, you + Vector2(10, 0), "they keep after you")
	expect(d.drain_new_bands().is_empty(), "one party a side, and no more")


func when_the_casket_is_carried_no_longer_then_those_sent_after_it_go_home() -> void:
	var war := HolyWar.new()
	war.skip_to(SULTAN, WarQuests.CASKET_QUEST)
	var d := _director(war)
	d.war.casket_carried(Vector2(0, 0))
	_run(d, 1)
	var after := d.drain_new_bands().filter(func(b: Warband) -> bool: return b.objective_kind() == ShadowObjective.KIND)
	expect_eq(after.size(), 2)
	_run(d, int(RaidWar.CASKET_FRESH) + 2)
	for b: Warband in after:
		expect_eq(b.objective_kind(), LeaveObjective.KIND)


func when_you_have_not_chosen_then_nobody_comes_for_the_casket() -> void:
	var d := _director(HolyWar.new())
	d.drain_new_bands()
	d.war.casket_carried(Vector2(0, 0))
	_run(d, 2)
	expect(d.drain_new_bands().is_empty())


func when_the_casket_is_handed_in_then_the_other_side_comes_in_two_waves_with_its_commander_last() -> void:
	var war := HolyWar.new()
	war.skip_to(ORDER, WarQuests.CASKET_QUEST)
	war.hand_in(ORDER)
	var d := _director(war)
	var emir: Warband = _keepers(d, SULTAN).filter(func(b: Warband) -> bool: return b.boss_id == "emir")[0]
	d.war.casket_handed(ORDER)
	expect(d.raid.duration - d.raid.elapsed >= RaidWar.ASSAULT_ROOM, "the raid does not end under the assault")
	_run(d, int(RaidWar.ASSAULT_AFTER) - 5)
	expect(_of(d, SULTAN).all(func(b: Warband) -> bool: return b.objective_kind() != AssaultObjective.KIND), "time to make ready")
	_run(d, 10)
	var first := _of(d, SULTAN).filter(func(b: Warband) -> bool: return b.objective_kind() == AssaultObjective.KIND)
	expect_eq(first.size(), RaidWar.FIRST_WAVE + 1, "two fresh parties, and the one that was abroad")
	expect_eq(emir.objective_kind(), GuardObjective.KIND, "their commander is not yet in it")
	expect_eq(d.war.aim(first[0]), d.war.base(ORDER).post_pos, "they make for the Preceptor")
	_run(d, int(RaidWar.SECOND_WAVE))
	expect_eq(emir.objective_kind(), AssaultObjective.KIND)
	expect_false(emir.keeps_ground(), "he has left his own ground")
	expect_eq(_of(d, SULTAN).filter(func(b: Warband) -> bool: return b.objective_kind() == AssaultObjective.KIND).size(), RaidWar.FIRST_WAVE + 3)
	expect_false(d.war.assault_done)


func when_the_attackers_are_beaten_then_the_assault_is_over_for_good() -> void:
	var war := HolyWar.new()
	war.skip_to(SULTAN, WarQuests.CASKET_QUEST)
	war.hand_in(SULTAN)
	var d := _director(war)
	d.war.casket_handed(SULTAN)
	_run(d, int(RaidWar.ASSAULT_AFTER + RaidWar.SECOND_WAVE) + 2)
	for b in _of(d, ORDER):
		_wipe_out(d, b)
	_run(d, 2)
	expect(d.war.assault_done)
	expect(war.assault_fought)
	expect(war.owes_gear(), "the Emir pays what he owes")
	d.war.casket_handed(SULTAN)
	_run(d, int(RaidWar.ASSAULT_AFTER) + 5)
	expect(_of(d, ORDER).is_empty(), "it does not come again")


func when_the_commander_falls_in_the_assault_then_his_men_break() -> void:
	var war := HolyWar.new()
	war.skip_to(ORDER, WarQuests.CASKET_QUEST)
	war.hand_in(ORDER)
	var d := _director(war)
	var emir: Warband = _keepers(d, SULTAN).filter(func(b: Warband) -> bool: return b.boss_id == "emir")[0]
	d.war.casket_handed(ORDER)
	_run(d, int(RaidWar.ASSAULT_AFTER + RaidWar.SECOND_WAVE) + 2)
	d.report_death(emir.id, 0, true, emir.pos)
	expect(war.fallen.has("emir"))
	expect(_of(d, SULTAN).all(func(b: Warband) -> bool: return b.breaking), "every one of them")
	_run(d, 2)
	expect(d.war.assault_done)


func when_the_defenders_are_all_dead_then_the_assault_is_over_and_the_attackers_go() -> void:
	var war := HolyWar.new()
	war.skip_to(ORDER, WarQuests.CASKET_QUEST)
	war.hand_in(ORDER)
	var d := _director(war)
	d.war.casket_handed(ORDER)
	_run(d, int(RaidWar.ASSAULT_AFTER + RaidWar.SECOND_WAVE) + 2)
	for b in _of(d, ORDER):
		_wipe_out(d, b)
	_run(d, 2)
	expect(d.war.assault_done)
	expect(_of(d, SULTAN).all(func(b: Warband) -> bool: return b.objective_kind() == LeaveObjective.KIND))
	expect(war.assault_fought, "fought once, however it went")


func when_a_side_has_agreed_to_the_castle_then_its_whole_strength_sets_out_and_the_duke_is_its_enemy() -> void:
	var war := HolyWar.new()
	war.skip_to(ORDER, WarQuests.CASKET_QUEST)
	war.hand_in(ORDER)
	war.assault_over()
	war.give_gear()
	war.after_raid()
	war.agree_to_castle()
	var d := _director(war, 0.5)
	var order := _of(d, ORDER)
	expect_eq(order.size(), 2 + RaidWar.WITH_YOU, "the gate's guard, the Preceptor, and three parties more")
	var castle := MapDb.zone_in(d.raid.map, "castle")
	for b in order:
		expect_eq(b.objective_kind(), AssaultObjective.KIND)
		expect_eq(d.war.aim(b), castle.pos)
		expect_false(b.keeps_ground())
	var duke: Warband = _of(d, FactionDb.HOST)[0]
	expect(d.war.may_fall_out(duke, order[0]))
	expect(d.war.may_fall_out(order[0], duke))
	expect(_of(d, SULTAN).is_empty(), "the other side went after the assault")
	expect(d.war.defender(order[0]) != null, "the garrison stands in their way")


func when_the_named_man_has_fallen_for_his_quest_then_he_does_not_lead_again_before_it_is_handed_in() -> void:
	var war := HolyWar.new()
	war.skip_to(SULTAN, 4)
	war.killed(ORDER, "order_marshal")
	var d := _director(war)
	expect_eq(_abroad(d, ORDER)[0].boss_id, "", "the quest is done but for the handing in")


## The men of the two sides as the raid's scene keeps them, one body a party.
func _bodies(d: RaidDirector, bridge: WarbandBridge) -> Dictionary:
	var by_side := {}
	bridge.director = d
	for b in d.live_bands():
		if b.faction in HolyWar.SIDES:
			var r := Raider.new()
			r.friendly = b.faction in d.lets_be   # as he is stood up (WarbandBridge)
			r.side = b.faction
			r.team = "%s%d" % [b.faction, b.id]
			bridge.bodies[b.id] = [r]
			if not by_side.has(b.faction):
				by_side[b.faction] = []
			(by_side[b.faction] as Array).append(r)
	return by_side


func when_the_kill_quest_is_taken_in_the_raid_then_your_blows_land_on_the_other_sides_men_and_still_pass_your_own() -> void:
	var war := HolyWar.new()
	war.skip_to(ORDER, 0)
	war.hand_in(ORDER)
	var d := _director(war)
	var bridge := WarbandBridge.new()
	var men := _bodies(d, bridge)
	var you := Player.new()
	you.team = "player"
	for r: Raider in men[SULTAN] + men[ORDER]:
		expect(you.spares(r), "before you choose, a swing passes through either side's men")
	d.war.stances_changed.connect(bridge.take_stances)   # as the bridge does when it is set up
	war.take(ORDER)
	d.war.quest_taken(ORDER)
	for r: Raider in men[SULTAN]:
		expect_false(you.spares(r), "the Sultan's men can be struck from the moment the quest is taken")
	for r: Raider in men[ORDER]:
		expect(you.spares(r), "your own side's still cannot")
	for r: Raider in men[SULTAN] + men[ORDER]:
		r.free()
	you.free()
	bridge.free()
