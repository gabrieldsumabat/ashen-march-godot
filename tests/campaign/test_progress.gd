extends TestCase


func when_you_gain_enough_experience_then_you_go_up_a_level_with_a_point_to_spend() -> void:
	var p := Progress.new()
	expect_eq(p.points_free(), 0, "points to spend before any experience")
	var lines := p.add_xp(Progress.xp_need(1))
	expect_eq(p.level, 2, "level after one level's experience")
	expect_eq(p.points_free(), 1, "points to spend after the level")
	expect(lines.size() == 1 and lines[0].contains("level 2"), str(lines))


func when_experience_piles_up_then_it_carries_over_level_by_level() -> void:
	var p := Progress.new()
	p.add_xp(Progress.xp_need(1) + Progress.xp_need(2) + 10)
	expect_eq(p.level, 3, "level after two levels and a little over")
	expect_eq(p.xp, 10, "experience carried over past two levels")


func when_you_reach_the_last_level_then_you_go_no_further() -> void:
	var p := Progress.new()
	p.add_xp(10000000)
	expect_eq(p.level, Progress.MOST_LEVEL, "level after more experience than there are levels")


func when_a_raid_ends_then_your_kills_and_coming_home_give_experience() -> void:
	var p := Progress.new()
	var r := RaidResult.new()
	r.outcome = RaidOutcome.EXTRACTED
	r.kills = [{"unit": "levy", "faction": FactionDb.BANDITS, "boss": ""}, {"unit": "knight", "faction": FactionDb.HOST, "boss": ""}]
	r.chronicle.add(RaidDeath.new(FactionDb.BANDITS, FactionDb.BANDITS, "bandit_lieutenant", LeaderRank.LIEUTENANT, "", "player"))
	p.after_raid(r)
	expect_eq(p.xp, 10 + 50 + 80 + Progress.HOME_XP, "experience for a levy, a knight, a lieutenant and getting home")


func when_you_fall_then_you_keep_only_what_you_killed() -> void:
	var p := Progress.new()
	var r := RaidResult.new()
	r.outcome = RaidOutcome.DIED
	r.kills = [{"unit": "raider", "faction": FactionDb.HOST, "boss": ""}]
	p.after_raid(r)
	expect_eq(p.xp, 30, "experience for the one raider killed, none for getting home")


func when_you_use_a_skill_then_it_grows_and_says_so() -> void:
	var p := Progress.new()
	expect_eq(p.skill_level("guard"), 0)
	var line := p.add_skill("guard", float(Progress.skill_need(2)))
	expect_eq(p.skill_level("guard"), 2)
	expect(line.contains("Guard is now 2"), line)
	p.add_skill("guard", 1000000.0)
	expect_eq(p.skill_level("guard"), Progress.SKILL_MOST, "guard after far more use than its top level needs")


func when_a_path_has_too_few_points_then_its_higher_tiers_stay_shut() -> void:
	var p := Progress.new()
	p.level = 10
	expect_ne(p.why_not("heavy_hand"), "", "tier 2 needs 3 points in Soldier first")
	for i in 3:
		expect(p.take("drilled"), "point %d into drilled" % (i + 1))
	expect_eq(p.why_not("heavy_hand"), "")
	expect_false(p.take("drilled"), "Drilled has three ranks")


func when_you_have_no_points_then_you_can_take_nothing() -> void:
	var p := Progress.new()
	expect_false(p.take("deep_lungs"))


func when_brand_retrains_you_then_every_point_comes_back_for_his_price() -> void:
	var p := Progress.new()
	p.level = 4
	p.take("deep_lungs")
	p.take("soft_step")
	expect_eq(p.points_free(), 1, "points to spend after taking two talents at level 4")
	expect_eq(p.retrain_cost(), 4 * Progress.RETRAIN_PER_LEVEL, "Brand's price at level 4")
	p.retrain()
	expect_eq(p.points_free(), 3, "points to spend once retrained")


func when_skills_and_talents_are_had_then_their_figures_change() -> void:
	var p := Progress.new()
	var bare := p.mods()
	expect_eq(float(bare.breath), 0.0, "extra breath with no talents")
	expect_eq(float(bare.harm), 1.0, "harm taken with no talents")
	p.level = 10
	p.take("deep_lungs")
	p.take("deep_lungs")
	p.add_skill("might", float(Progress.skill_need(5)))
	p.add_skill("guard", float(Progress.skill_need(4)))
	p.add_skill("blades", float(Progress.skill_need(10)))
	var m := p.mods()
	expect_near(float(m.breath), 10.0, 0.01, "breath after two ranks of deep lungs")
	expect_near(float(m.harm), 1.06, 0.001, "harm dealt after might 5")
	expect(float(m.guard_cost) < 1.0)
	expect(float(m.parry) > 0.0)
	expect(float(m.swing.blades) < 1.0, "blades swing quicker")
	expect_eq(float(m.swing.hafted), 1.0, "but not axes")


func when_the_shadow_path_is_walked_then_you_are_harder_to_see_and_hear() -> void:
	var p := Progress.new()
	p.level = 10
	for id in ["soft_step", "soft_step", "soft_step", "light_fingers", "low_profile"]:
		expect(p.take(id), id)
	var m := p.mods()
	expect(float(m.heard) < 0.75)
	expect(float(m.seen_crouched) < 1.0)
	expect(float(m.find) > 0.0)


func when_progress_is_saved_then_it_loads_the_same() -> void:
	var p := Progress.new()
	p.add_xp(900)
	p.add_skill("vigor", 200.0)
	p.take("deep_lungs")
	var back := Progress.new()
	back.load_from(JSON.parse_string(JSON.stringify(p.to_dict())))
	expect_eq(back.level, p.level, "level after saving and loading")
	expect_eq(back.xp, p.xp, "experience after saving and loading")
	expect_eq(back.skill_level("vigor"), p.skill_level("vigor"), "vigor after saving and loading")
	expect_eq(back.rank("deep_lungs"), 1, "rank of deep lungs after saving and loading")


func when_an_old_save_has_no_progress_then_you_are_level_one_with_nothing() -> void:
	var back := Progress.new()
	back.load_from({})
	expect_eq(back.level, 1, "level of a save with no progress")
	expect(back.talents.is_empty())


func when_a_talent_is_described_then_its_ranks_show_in_numbers() -> void:
	expect(TalentDb.says(TalentDb.talent("deep_lungs"), 2).contains("10"))
	expect(TalentDb.says(TalentDb.talent("drilled"), 3).contains("12%"))


func when_a_quest_is_done_or_something_built_then_you_gain_experience() -> void:
	var c := Campaign.new_game(1)
	var before := c.progress.xp
	c.progress.add_xp(Progress.QUEST_XP)
	expect(c.progress.xp > before)


func when_a_progress_save_has_a_junk_value_then_the_rest_still_loads() -> void:
	var p := Progress.new()
	p.load_from({"xp": [1], "level": 3, "skills": 5, "talents": {"x": {}}})
	expect_eq(p.level, 3, "level after junk xp, skills and talents")
	expect_eq(p.xp, 0, "junk xp reads as none")
	p.load_from({"xp": 40, "skills": {Progress.SKILLS.keys()[0]: "much"}})
	expect_eq(p.xp, 40, "xp after a junk skill")
