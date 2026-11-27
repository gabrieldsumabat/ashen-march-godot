extends TestCase


func when_a_kind_is_asked_for_then_its_goal_answers_with_its_own_icon() -> void:
	var icons := {}
	for kind in ["kill", "kill_boss", "hand", "visit", "extract", "rescue", "ransom", "larder", "day", "cart"]:
		var g := QuestGoal.of(kind)
		expect(g != null, kind)
		expect_eq(g.kind(), kind)
		expect_false(icons.has(g.icon()), "%s shares an icon" % kind)
		icons[g.icon()] = true
	expect(QuestGoal.of("juggle") == null, "an unknown kind has no goal")


func when_only_raid_events_count_then_those_kinds_are_counted() -> void:
	for kind in ["kill", "kill_boss", "visit", "extract", "rescue"]:
		expect(QuestGoal.of(kind).counted(), kind)
	for kind in ["hand", "ransom", "larder", "day", "cart"]:
		expect_false(QuestGoal.of(kind).counted(), kind)


func when_a_kill_is_matched_then_faction_units_and_map_must_all_agree() -> void:
	var g := QuestGoal.of("kill")
	var o := {"kind": "kill", "faction": "bandits", "map": "dunmere", "n": 3}
	expect(g.matches(o, {"unit": "levy", "faction": "bandits", "map": "dunmere"}))
	expect_false(g.matches(o, {"unit": "levy", "faction": "host", "map": "dunmere"}), "wrong side")
	expect_false(g.matches(o, {"unit": "levy", "faction": "bandits", "map": "abbey"}), "wrong map")
	var elites := {"kind": "kill", "units": ["knight"], "n": 1}
	expect(g.matches(elites, {"unit": "knight", "faction": "host", "map": "hold"}), "any map")
	expect_false(g.matches(elites, {"unit": "levy", "faction": "host", "map": "hold"}))
	expect(g.text(o).contains("Kill 3") and g.text(o).contains("Dunmere"), g.text(o))


func when_a_boss_falls_then_his_own_quest_or_his_gangs_bounty_counts() -> void:
	var g := QuestGoal.of("kill_boss")
	expect(g.matches({"boss": "black_tom"}, {"boss": "black_tom", "gang": ""}))
	expect(g.matches({"boss": "gang:2"}, {"boss": "", "gang": "gang:2"}), "a bounty on whoever leads the gang")
	expect_false(g.matches({"boss": "gang:2"}, {"boss": "", "gang": "gang:3"}))
	expect_eq(g.text({"boss": "gang:2", "label": "whoever leads the Crows"}), "Kill whoever leads the Crows")


func when_a_place_or_a_way_out_is_matched_then_the_map_must_agree() -> void:
	var visit := QuestGoal.of("visit")
	expect(visit.matches({"map": "dunmere", "zone": "smithy"}, {"map": "dunmere", "zone": "smithy"}))
	expect_false(visit.matches({"map": "dunmere", "zone": "smithy"}, {"map": "dunmere", "zone": "church"}))
	expect(visit.text({"map": "dunmere", "zone": "smithy"}).begins_with("Stand in"))
	var out := QuestGoal.of("extract")
	expect(out.matches({}, {"map": "abbey"}), "anywhere")
	expect_false(out.matches({"map": "dunmere"}, {"map": "abbey"}))
	expect(out.text({"n": 2}).contains("×2"))


func when_a_captive_is_freed_then_a_named_one_counts_only_for_their_own_quest() -> void:
	var g := QuestGoal.of("rescue")
	expect(g.matches({"captive": "osric"}, {"captive": "osric"}))
	expect_false(g.matches({"captive": "osric"}, {"captive": ""}))
	expect(g.matches({"captive": "", "n": 3}, {"captive": ""}), "anyone counts toward the many")
	expect(g.text({"captive": "osric"}).contains("Osric"))


func when_the_camp_is_read_then_each_live_kind_finds_its_own_figure() -> void:
	var c := Campaign.new_game(1)
	c.coin = 120
	c.larder = 9.6
	c.day = 6
	expect_eq(QuestGoal.of("ransom").have({"coin": 200}, c, 0), 120)
	expect_eq(QuestGoal.of("ransom").need({"coin": 200}), 200, "a ransom needs its silver, not a count")
	expect_eq(QuestGoal.of("larder").have({"n": 15}, c, 0), 9)
	expect_eq(QuestGoal.of("day").have({"n": 10}, c, 0), 6)
	expect_eq(QuestGoal.of("cart").have({"n": 1}, c, 0), c.journey.cart_stage)
	c.stash.add(Item.found("tongs"))
	expect_eq(QuestGoal.of("hand").have({"item": "tongs", "n": 1, "found": true}, c, 0), 1)


func when_a_quest_is_claimed_then_hand_overs_and_ransoms_take_what_they_ask() -> void:
	var c := Campaign.new_game(1)
	c.coin = 250
	QuestGoal.of("ransom").pay({"coin": 200}, c)
	expect_eq(c.coin, 50)
	for i in 5:
		c.stash.add(Item.make("iron_ingot"))
	var before := c.stash.count("iron_ingot")
	QuestGoal.of("hand").pay({"item": "iron_ingot", "n": 4}, c)
	expect_eq(c.stash.count("iron_ingot"), before - 4)
	expect_eq(QuestGoal.of("hand").wants({"item": "iron_ingot"}), "iron_ingot")
	expect_eq(QuestGoal.of("kill").wants({"faction": "host"}), "", "a kill wants no item")


func when_saved_quests_are_loaded_then_only_real_ids_are_kept_done() -> void:
	var log := QuestLog.new()
	log.load_from({"done": {"m_mouths": true, "b_colours": true, "d4_hunt": true, "b2_7": true, "bogus": true, "d_x": true}})
	for id in ["m_mouths", "b_colours", "d4_hunt", "b2_7"]:
		expect(log.is_done(id), id)
	expect_false(log.is_done("bogus"))
	expect_false(log.is_done("d_x"), "not a day's contract")
