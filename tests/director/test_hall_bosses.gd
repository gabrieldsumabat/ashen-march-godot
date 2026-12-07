extends TestCase


func when_nobody_has_been_killed_then_black_tom_keeps_the_hall() -> void:
	expect_eq(HallBosses.holder({}), "black_tom")


func when_black_tom_is_dead_and_nobody_is_left_to_follow_him_then_the_hall_stands_empty() -> void:
	expect_eq(HallBosses.holder({"black_tom": true}), "")


func when_another_boss_is_dead_then_black_tom_still_keeps_the_hall() -> void:
	expect_eq(HallBosses.holder({"someone_else": true}), "black_tom")


func when_a_name_is_weighed_then_only_a_hall_bosss_own_is_his() -> void:
	expect(HallBosses.is_named("Black Tom"))
	expect_false(HallBosses.is_named("Hob Crowfoot"))


func when_the_hall_bosses_are_listed_then_each_is_a_boss_the_factions_know() -> void:
	for id: String in HallBosses.CANDIDATES:
		expect(FactionDb.BOSSES.has(id), id)


func when_a_raid_is_launched_after_black_tom_was_killed_then_nobody_is_in_the_hall() -> void:
	var camp := Campaign.new_game(3)
	camp.flags.bosses["black_tom"] = true
	var launch := RaidLaunch.begin(camp, "dunmere", "cellar", 7)
	expect(launch.director.bands.filter(func(b: Warband) -> bool: return b.in_hall).is_empty())


func when_a_raid_is_launched_in_a_new_campaign_then_black_tom_is_in_the_hall_and_no_band_is_his() -> void:
	var camp := Campaign.new_game(3)
	var launch := RaidLaunch.begin(camp, "dunmere", "cellar", 7)
	var hall := launch.director.bands.filter(func(b: Warband) -> bool: return b.in_hall)
	expect_eq(hall.size(), 1)
	expect_eq((hall[0] as Warband).title, "Black Tom")
	expect_eq((hall[0] as Warband).gang_id, -1)
	for g in camp.world.gangs.list:
		expect(g.boss != "Black Tom", g.name)
